using Azure.AI.Agents.Persistent;
using DocumentClassification.WebApp.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Azure.Cosmos;

namespace DocumentClassification.WebApp.Controllers;

/// <summary>
/// Proxy controller for the Foundry prompt agent (Agent Service).
/// Sends the user's query to the pre-deployed agent and enriches citations
/// with metadata from Cosmos DB.
/// </summary>
[ApiController]
[Route("api/chat")]
public class ChatController : ControllerBase
{
    private readonly PersistentAgentsClient _agentClient;
    private readonly CosmosClient _cosmos;
    private readonly ILogger<ChatController> _logger;
    private readonly string _agentId;
    private readonly string _cosmosDatabaseName;
    private readonly string _cosmosContainerName;

    public ChatController(
        PersistentAgentsClient agentClient,
        CosmosClient cosmos,
        ILogger<ChatController> logger)
    {
        _agentClient = agentClient;
        _cosmos = cosmos;
        _logger = logger;
        _agentId = Environment.GetEnvironmentVariable("AGENT_ID")
            ?? throw new InvalidOperationException("AGENT_ID environment variable is not set.");
        _cosmosDatabaseName = Environment.GetEnvironmentVariable("COSMOS_DATABASE_NAME") ?? "metadata";
        _cosmosContainerName = Environment.GetEnvironmentVariable("COSMOS_CONTAINER_NAME") ?? "documents";
    }

    /// <summary>
    /// Sends a query to the Foundry prompt agent and returns the answer with citation metadata.
    /// </summary>
    [HttpPost]
    public async Task<ActionResult<ChatResponse>> ChatAsync([FromBody] ChatRequest request)
    {
        _logger.LogInformation("Chat request: Query={Query}", request.Query);

        // Create a new thread for this request.
        PersistentAgentThread thread = await _agentClient.Threads.CreateThreadAsync();

        // Optionally filter by correlationId by appending it to the query.
        var userMessage = string.IsNullOrWhiteSpace(request.CorrelationId)
            ? request.Query
            : $"{request.Query}\n\n[Filter to documents with correlationId: {request.CorrelationId}]";

        await _agentClient.Messages.CreateMessageAsync(thread.Id, MessageRole.User, userMessage);

        // Start the agent run against the pre-deployed prompt agent.
        ThreadRun run = await _agentClient.Runs.CreateRunAsync(thread.Id, _agentId);

        // Poll until terminal state.
        while (run.Status == RunStatus.Queued ||
               run.Status == RunStatus.InProgress ||
               run.Status == RunStatus.RequiresAction)
        {
            await Task.Delay(TimeSpan.FromMilliseconds(500));
            run = await _agentClient.Runs.GetRunAsync(thread.Id, run.Id);
        }

        if (run.Status != RunStatus.Completed)
        {
            _logger.LogError("Agent run ended with status: {Status}. Error: {Error}",
                run.Status, run.LastError?.Message);
            return StatusCode(502, $"Agent run ended with status: {run.Status}");
        }

        // Retrieve messages from this run.
        string answerText = string.Empty;
        var citationIds = new List<string>();

        await foreach (var msg in _agentClient.Messages.GetMessagesAsync(
            threadId: thread.Id, runId: run.Id, order: ListSortOrder.Descending))
        {
            if (msg.Role == MessageRole.Agent)
            {
                foreach (var content in msg.ContentItems)
                {
                    if (content is MessageTextContent textContent)
                    {
                        answerText = textContent.Text;
                        foreach (var annotation in textContent.Annotations)
                        {
                            if (annotation is MessageTextFileCitationAnnotation citation)
                                citationIds.Add(citation.FileId);
                        }
                    }
                }
                break;
            }
        }

        var citations = await EnrichCitationsAsync(citationIds.Distinct());
        return Ok(new ChatResponse(answerText, citations));
    }

    private async Task<List<CitationMetadata>> EnrichCitationsAsync(IEnumerable<string> correlationIds)
    {
        var container = _cosmos.GetContainer(_cosmosDatabaseName, _cosmosContainerName);
        var results = new List<CitationMetadata>();

        foreach (var id in correlationIds)
        {
            try
            {
                var query = new QueryDefinition("SELECT * FROM c WHERE c.correlationId = @id")
                    .WithParameter("@id", id);

                using var feed = container.GetItemQueryIterator<dynamic>(
                    query, requestOptions: new QueryRequestOptions { PartitionKey = new PartitionKey(id) });

                while (feed.HasMoreResults)
                {
                    var page = await feed.ReadNextAsync();
                    foreach (var item in page)
                    {
                        results.Add(new CitationMetadata(
                            CorrelationId: (string)item.correlationId,
                            DocumentName: (string)item.documentName,
                            DocumentType: (string)item.documentType,
                            BlobUri: (string)item.blobUri,
                            PageStart: (int)item.pageStart,
                            PageEnd: (int)item.pageEnd));
                    }
                }
            }
            catch (CosmosException ex)
            {
                _logger.LogWarning(ex, "Could not retrieve metadata for CorrelationId={CorrelationId}", id);
            }
        }

        return results;
    }
}

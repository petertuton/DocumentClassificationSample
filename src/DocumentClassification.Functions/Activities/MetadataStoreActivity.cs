using DocumentClassification.Functions.Models;
using Microsoft.Azure.Cosmos;
using Microsoft.Azure.Functions.Worker;
using Microsoft.Extensions.Logging;

namespace DocumentClassification.Functions.Activities;

/// <summary>
/// Stores the extracted document metadata (type, location, page range) in Cosmos DB.
/// </summary>
public class MetadataStoreActivity
{
    private readonly CosmosClient _cosmos;
    private readonly ILogger<MetadataStoreActivity> _logger;
    private readonly string _databaseName;
    private readonly string _containerName;

    public MetadataStoreActivity(CosmosClient cosmos, ILogger<MetadataStoreActivity> logger)
    {
        _cosmos = cosmos;
        _logger = logger;
        _databaseName = Environment.GetEnvironmentVariable("COSMOS_DATABASE_NAME") ?? "metadata";
        _containerName = Environment.GetEnvironmentVariable("COSMOS_CONTAINER_NAME") ?? "documents";
    }

    [Function(nameof(RunAsync))]
    public async Task RunAsync(
        [ActivityTrigger] EmbeddedDocumentResult document,
        FunctionContext context)
    {
        _logger.LogInformation(
            "Storing metadata for DocumentName={DocumentName} CorrelationId={CorrelationId}",
            document.DocumentName, document.CorrelationId);

        var container = _cosmos.GetContainer(_databaseName, _containerName);

        var metadata = new DocumentMetadata
        {
            Id = Guid.NewGuid().ToString(),
            CorrelationId = document.CorrelationId,
            BlobUri = document.BlobUri,
            DocumentName = document.DocumentName,
            DocumentType = document.DocumentType,
            PageStart = document.PageStart,
            PageEnd = document.PageEnd,
            CreatedAt = DateTime.UtcNow
        };

        await container.UpsertItemAsync(metadata, new PartitionKey(metadata.CorrelationId));

        _logger.LogInformation(
            "Metadata stored: Id={Id} CorrelationId={CorrelationId}",
            metadata.Id, metadata.CorrelationId);
    }
}

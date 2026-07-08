using DocumentClassification.Functions.Activities;
using DocumentClassification.Functions.Models;
using Microsoft.Azure.Functions.Worker;
using Microsoft.DurableTask;
using Microsoft.Extensions.Logging;

namespace DocumentClassification.Functions.Orchestrators;

public static class DocumentOrchestrator
{
    /// <summary>
    /// Durable orchestrator: analyze → store metadata → embed.
    /// Fan-out embeds all extracted sub-documents in parallel after metadata is stored.
    /// </summary>
    [Function(nameof(RunOrchestration))]
    public static async Task RunOrchestration(
        [OrchestrationTrigger] TaskOrchestrationContext context)
    {
        var logger = context.CreateReplaySafeLogger(nameof(DocumentOrchestrator));
        var command = context.GetInput<ProcessingCommand>()
            ?? throw new InvalidOperationException("Orchestration input is null.");

        logger.LogInformation(
            "Orchestration started for CorrelationId={CorrelationId}", command.CorrelationId);

        // Step 1: Analyze the document file and split into embedded documents.
        var documents = await context.CallActivityAsync<List<EmbeddedDocumentResult>>(
            nameof(AnalyzeActivity.RunAsync), command);

        logger.LogInformation(
            "Analyze returned {Count} sub-documents for CorrelationId={CorrelationId}",
            documents.Count, command.CorrelationId);

        // Step 2 & 3: For each extracted document, store metadata and generate embeddings in parallel.
        var tasks = documents.Select(doc => RunPerDocumentPipelineAsync(context, doc)).ToList();
        await Task.WhenAll(tasks);

        logger.LogInformation(
            "Orchestration complete for CorrelationId={CorrelationId}", command.CorrelationId);
    }

    private static async Task RunPerDocumentPipelineAsync(
        TaskOrchestrationContext context,
        EmbeddedDocumentResult doc)
    {
        // Store document metadata in Cosmos DB.
        await context.CallActivityAsync(nameof(MetadataStoreActivity.RunAsync), doc);

        // Chunk, embed, and index the document content in AI Search.
        await context.CallActivityAsync(nameof(EmbeddingActivity.RunAsync), doc);
    }
}

using Azure;
using Azure.AI.DocumentIntelligence;
using DocumentClassification.Functions.Models;
using Microsoft.Azure.Functions.Worker;
using Microsoft.Extensions.Logging;

namespace DocumentClassification.Functions.Activities;

/// <summary>
/// Calls Document Intelligence to analyze and split a multi-document file.
/// Returns one <see cref="EmbeddedDocumentResult"/> per logical sub-document found.
/// </summary>
public class AnalyzeActivity
{
    private readonly DocumentIntelligenceClient _client;
    private readonly ILogger<AnalyzeActivity> _logger;

    public AnalyzeActivity(DocumentIntelligenceClient client, ILogger<AnalyzeActivity> logger)
    {
        _client = client;
        _logger = logger;
    }

    [Function(nameof(RunAsync))]
    public async Task<List<EmbeddedDocumentResult>> RunAsync(
        [ActivityTrigger] ProcessingCommand command,
        FunctionContext context)
    {
        _logger.LogInformation(
            "Analyzing document BlobUri={BlobUri}", command.BlobUri);

        // Use prebuilt-document to extract content, layout, and document structure.
        // For production, swap to a custom classifier model for accurate document-type detection.
        var options = new AnalyzeDocumentOptions("prebuilt-document", new Uri(command.BlobUri));
        var operation = await _client.AnalyzeDocumentAsync(WaitUntil.Completed, options);
        var result = operation.Value;

        _logger.LogInformation(
            "Document Intelligence returned {PageCount} pages for CorrelationId={CorrelationId}",
            result.Pages.Count, command.CorrelationId);

        // Group pages into logical documents using the top-level detected documents.
        if (result.Documents is { Count: > 0 })
        {
            return result.Documents.Select((doc, i) => new EmbeddedDocumentResult
            {
                CorrelationId = command.CorrelationId,
                DocumentName = $"{command.BlobName}_doc{i + 1}",
                DocumentType = doc.DocumentType ?? "Unknown",
                PageStart = doc.BoundingRegions.Select(r => r.PageNumber).DefaultIfEmpty(1).Min(),
                PageEnd = doc.BoundingRegions.Select(r => r.PageNumber).DefaultIfEmpty(1).Max(),
                Content = ExtractContentForDocument(result, doc),
                BlobUri = command.BlobUri
            }).ToList();
        }

        // Fallback: treat the entire file as one document.
        return
        [
            new EmbeddedDocumentResult
            {
                CorrelationId = command.CorrelationId,
                DocumentName = command.BlobName,
                DocumentType = "Unknown",
                PageStart = 1,
                PageEnd = result.Pages.Count,
                Content = result.Content,
                BlobUri = command.BlobUri
            }
        ];
    }

    private static string ExtractContentForDocument(AnalyzeResult result, AnalyzedDocument doc)
    {
        if (doc.Spans is null || doc.Spans.Count == 0)
            return string.Empty;

        return string.Concat(doc.Spans.Select(span =>
            result.Content.Substring(span.Offset, Math.Min(span.Length, result.Content.Length - span.Offset))));
    }
}


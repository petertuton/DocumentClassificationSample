#pragma warning disable SKEXP0050
using Azure.Search.Documents;
using Azure.Search.Documents.Models;
using DocumentClassification.Functions.Models;
using Microsoft.Azure.Functions.Worker;
using Microsoft.Extensions.Logging;
using Microsoft.SemanticKernel.Text;
using OpenAI.Embeddings;
#pragma warning restore SKEXP0050

namespace DocumentClassification.Functions.Activities;

/// <summary>
/// Chunks document content using Semantic Kernel's TextChunker, generates embeddings
/// via the text-embedding-3-large deployment, and writes chunks to AI Search.
/// </summary>
public class EmbeddingActivity
{
    private readonly EmbeddingClient _embeddingClient;
    private readonly SearchClient _searchClient;
    private readonly ILogger<EmbeddingActivity> _logger;

    // text-embedding-3-large context window is 8191 tokens; target ~512 tokens per chunk.
    private const int MaxTokensPerChunk = 512;
    private const int OverlapTokens = 64;

    public EmbeddingActivity(
        EmbeddingClient embeddingClient,
        SearchClient searchClient,
        ILogger<EmbeddingActivity> logger)
    {
        _embeddingClient = embeddingClient;
        _searchClient = searchClient;
        _logger = logger;
    }

    [Function(nameof(RunAsync))]
    public async Task RunAsync(
        [ActivityTrigger] EmbeddedDocumentResult document,
        FunctionContext context)
    {
        _logger.LogInformation(
            "Embedding document DocumentName={DocumentName} CorrelationId={CorrelationId}",
            document.DocumentName, document.CorrelationId);

        if (string.IsNullOrWhiteSpace(document.Content))
        {
            _logger.LogWarning("Empty content for DocumentName={DocumentName}; skipping embedding.",
                document.DocumentName);
            return;
        }

        // Chunk the text using Semantic Kernel TextChunker.
        var chunks = TextChunker.SplitPlainTextParagraphs(
            TextChunker.SplitPlainTextLines(document.Content, MaxTokensPerChunk),
            MaxTokensPerChunk,
            OverlapTokens);

        _logger.LogInformation(
            "Created {ChunkCount} chunks for DocumentName={DocumentName}",
            chunks.Count, document.DocumentName);

        var indexDocs = new List<SearchIndexDocument>(chunks.Count);
        for (int i = 0; i < chunks.Count; i++)
        {
            var embeddingResult = await _embeddingClient.GenerateEmbeddingAsync(chunks[i]);
            var vector = embeddingResult.Value.ToFloats().ToArray();

            indexDocs.Add(new SearchIndexDocument
            {
                Id = $"{document.CorrelationId}_{i}",
                Content = chunks[i],
                ContentVector = vector,
                CorrelationId = document.CorrelationId,
                DocumentType = document.DocumentType,
                DocumentName = document.DocumentName,
                ChunkIndex = i
            });
        }

        // Upload in a single batch.
        var uploadResult = await _searchClient.UploadDocumentsAsync(indexDocs);

        _logger.LogInformation(
            "Indexed {Count} chunks for CorrelationId={CorrelationId}",
            uploadResult.Value.Results.Count, document.CorrelationId);
    }
}

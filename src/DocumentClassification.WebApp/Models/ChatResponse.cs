namespace DocumentClassification.WebApp.Models;

public record ChatResponse(
    string Answer,
    IReadOnlyList<CitationMetadata> Citations);

public record CitationMetadata(
    string CorrelationId,
    string DocumentName,
    string DocumentType,
    string BlobUri,
    int PageStart,
    int PageEnd);

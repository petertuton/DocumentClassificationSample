namespace DocumentClassification.Functions.Models;

/// <summary>
/// Result returned by the AnalyzeActivity representing one logical document
/// extracted from a multi-document file.
/// </summary>
public class EmbeddedDocumentResult
{
    public string CorrelationId { get; set; } = string.Empty;
    public string DocumentName { get; set; } = string.Empty;

    /// <summary>Classified document type (e.g. "Invoice", "Contract").</summary>
    public string DocumentType { get; set; } = string.Empty;

    public int PageStart { get; set; }
    public int PageEnd { get; set; }

    /// <summary>Extracted plain-text content used for chunking and embedding.</summary>
    public string Content { get; set; } = string.Empty;

    /// <summary>Original blob URI for provenance tracking.</summary>
    public string BlobUri { get; set; } = string.Empty;
}

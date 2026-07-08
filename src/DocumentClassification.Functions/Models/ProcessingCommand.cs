namespace DocumentClassification.Functions.Models;

/// <summary>
/// Deserialized from the Service Bus queue message to start a document processing orchestration.
/// </summary>
public class ProcessingCommand
{
    /// <summary>Unique ID that ties all sub-documents from this file together.</summary>
    public string CorrelationId { get; set; } = string.Empty;

    /// <summary>Blob container that holds the uploaded file.</summary>
    public string ContainerName { get; set; } = string.Empty;

    /// <summary>Blob name (path) of the uploaded file.</summary>
    public string BlobName { get; set; } = string.Empty;

    /// <summary>Full HTTPS URI to the blob, used by Document Intelligence.</summary>
    public string BlobUri { get; set; } = string.Empty;
}

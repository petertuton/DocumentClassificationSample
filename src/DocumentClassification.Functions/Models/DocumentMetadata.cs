using Newtonsoft.Json;

namespace DocumentClassification.Functions.Models;

/// <summary>
/// Cosmos DB document stored in the <c>metadata/documents</c> container.
/// Partition key: /correlationId
/// </summary>
public class DocumentMetadata
{
    [JsonProperty("id")]
    public string Id { get; set; } = Guid.NewGuid().ToString();

    [JsonProperty("correlationId")]
    public string CorrelationId { get; set; } = string.Empty;

    [JsonProperty("blobUri")]
    public string BlobUri { get; set; } = string.Empty;

    [JsonProperty("documentName")]
    public string DocumentName { get; set; } = string.Empty;

    [JsonProperty("documentType")]
    public string DocumentType { get; set; } = string.Empty;

    [JsonProperty("pageStart")]
    public int PageStart { get; set; }

    [JsonProperty("pageEnd")]
    public int PageEnd { get; set; }

    [JsonProperty("createdAt")]
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}

namespace DocumentClassification.WebApp.Models;

public record UploadResponse(
    string CorrelationId,
    string BlobUri,
    string Status = "Processing");

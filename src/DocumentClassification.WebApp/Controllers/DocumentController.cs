using Azure.Storage.Blobs;
using Azure.Messaging.ServiceBus;
using DocumentClassification.WebApp.Models;
using Microsoft.AspNetCore.Mvc;
using System.Text.Json;

namespace DocumentClassification.WebApp.Controllers;

/// <summary>
/// Handles document uploads: stores the file in Blob Storage and enqueues
/// a processing command to Service Bus to trigger the Durable Functions pipeline.
/// </summary>
[ApiController]
[Route("api/documents")]
public class DocumentController : ControllerBase
{
    private readonly BlobServiceClient _blobService;
    private readonly ServiceBusSender _sender;
    private readonly ILogger<DocumentController> _logger;
    private readonly string _containerName = "documents";

    public DocumentController(
        BlobServiceClient blobService,
        ServiceBusSender sender,
        ILogger<DocumentController> logger)
    {
        _blobService = blobService;
        _sender = sender;
        _logger = logger;
    }

    /// <summary>
    /// Upload a document file. Returns a correlation ID that tracks processing.
    /// </summary>
    [HttpPost("upload")]
    [RequestSizeLimit(50 * 1024 * 1024)] // 50 MB
    public async Task<ActionResult<UploadResponse>> UploadAsync(IFormFile file)
    {
        if (file is null || file.Length == 0)
            return BadRequest("No file provided.");

        var correlationId = Guid.NewGuid().ToString("N");
        var blobName = $"{correlationId}/{file.FileName}";

        // Ensure the container exists.
        var containerClient = _blobService.GetBlobContainerClient(_containerName);
        await containerClient.CreateIfNotExistsAsync();

        // Upload to Blob Storage.
        var blobClient = containerClient.GetBlobClient(blobName);
        await using var stream = file.OpenReadStream();
        await blobClient.UploadAsync(stream, overwrite: false);

        var blobUri = blobClient.Uri.ToString();
        _logger.LogInformation("Uploaded blob {BlobUri} for CorrelationId={CorrelationId}",
            blobUri, correlationId);

        // Enqueue processing command.
        var command = new
        {
            correlationId,
            containerName = _containerName,
            blobName,
            blobUri
        };

        var message = new ServiceBusMessage(JsonSerializer.Serialize(command))
        {
            MessageId = correlationId,
            ContentType = "application/json"
        };

        await _sender.SendMessageAsync(message);
        _logger.LogInformation("Enqueued processing command for CorrelationId={CorrelationId}", correlationId);

        return Accepted(new UploadResponse(correlationId, blobUri));
    }
}

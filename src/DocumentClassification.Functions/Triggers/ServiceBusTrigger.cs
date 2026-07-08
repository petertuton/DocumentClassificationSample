using Azure.Messaging.ServiceBus;
using DocumentClassification.Functions.Models;
using Microsoft.Azure.Functions.Worker;
using Microsoft.DurableTask;
using Microsoft.DurableTask.Client;
using Microsoft.Extensions.Logging;
using System.Text.Json;

namespace DocumentClassification.Functions.Triggers;

public class ServiceBusTrigger
{
    private readonly ILogger<ServiceBusTrigger> _logger;

    public ServiceBusTrigger(ILogger<ServiceBusTrigger> logger)
    {
        _logger = logger;
    }

    /// <summary>
    /// Receives a document processing command from Service Bus and starts
    /// a new Durable Functions orchestration instance.
    /// </summary>
    [Function(nameof(DocumentProcessingTrigger))]
    public async Task DocumentProcessingTrigger(
        [ServiceBusTrigger("%SERVICEBUS_QUEUE%", Connection = "SERVICEBUS_CONNECTION")]
        ServiceBusReceivedMessage message,
        [DurableClient] DurableTaskClient durableClient)
    {
        var command = JsonSerializer.Deserialize<ProcessingCommand>(
            message.Body.ToString(),
            new JsonSerializerOptions { PropertyNameCaseInsensitive = true })
            ?? throw new InvalidOperationException("Failed to deserialize processing command.");

        _logger.LogInformation(
            "Starting orchestration for CorrelationId={CorrelationId}, Blob={BlobName}",
            command.CorrelationId, command.BlobName);

        var instanceId = await durableClient.ScheduleNewOrchestrationInstanceAsync(
            nameof(Orchestrators.DocumentOrchestrator.RunOrchestration),
            command,
            new StartOrchestrationOptions(command.CorrelationId));

        _logger.LogInformation("Orchestration started with InstanceId={InstanceId}", instanceId);
    }
}

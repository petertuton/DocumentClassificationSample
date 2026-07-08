using Azure.AI.Agents.Persistent;
using Azure.Identity;
using Azure.Messaging.ServiceBus;
using Azure.Storage.Blobs;
using Microsoft.Azure.Cosmos;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddApplicationInsightsTelemetry();
builder.Services.AddControllers();
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen(c =>
{
    c.SwaggerDoc("v1", new() { Title = "Document Classification API", Version = "v1" });
});

var credential = new DefaultAzureCredential();

// Blob Storage
var blobEndpoint = Environment.GetEnvironmentVariable("BLOB_SERVICE_ENDPOINT")
    ?? throw new InvalidOperationException("BLOB_SERVICE_ENDPOINT is required.");
builder.Services.AddSingleton(new BlobServiceClient(new Uri(blobEndpoint), credential));

// Service Bus sender
var sbFqdn = Environment.GetEnvironmentVariable("SERVICEBUS_CONNECTION__fullyQualifiedNamespace")
    ?? throw new InvalidOperationException("SERVICEBUS_CONNECTION__fullyQualifiedNamespace is required.");
var sbQueue = Environment.GetEnvironmentVariable("SERVICEBUS_QUEUE") ?? "document-processing";
var sbClient = new ServiceBusClient(sbFqdn, credential);
builder.Services.AddSingleton(sbClient.CreateSender(sbQueue));

// Cosmos DB
var cosmosEndpoint = Environment.GetEnvironmentVariable("COSMOS_ENDPOINT")
    ?? throw new InvalidOperationException("COSMOS_ENDPOINT is required.");
builder.Services.AddSingleton(new CosmosClient(cosmosEndpoint, credential, new CosmosClientOptions
{
    SerializerOptions = new CosmosSerializationOptions { PropertyNamingPolicy = CosmosPropertyNamingPolicy.CamelCase }
}));

// Foundry Agent Service client (Azure.AI.Agents.Persistent)
var foundryEndpoint = Environment.GetEnvironmentVariable("FOUNDRY_ENDPOINT")
    ?? throw new InvalidOperationException("FOUNDRY_ENDPOINT is required.");
builder.Services.AddSingleton(new PersistentAgentsClient(foundryEndpoint, credential));

var app = builder.Build();

app.UseSwagger();
app.UseSwaggerUI();
app.UseHttpsRedirection();
app.UseAuthorization();
app.MapControllers();

app.Run();

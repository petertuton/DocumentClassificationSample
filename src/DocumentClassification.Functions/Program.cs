using Azure.AI.DocumentIntelligence;
using Azure.Identity;
using Azure.Search.Documents;
using Azure.Search.Documents.Indexes;
using DocumentClassification.Functions.Services;
using Microsoft.Azure.Cosmos;
using Microsoft.Azure.Functions.Worker;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using OpenAI.Embeddings;

var host = new HostBuilder()
    .ConfigureFunctionsWorkerDefaults()
    .ConfigureServices((context, services) =>
    {
        services.AddApplicationInsightsTelemetryWorkerService();
        services.ConfigureFunctionsApplicationInsights();

        var credential = new DefaultAzureCredential();

        // Document Intelligence
        var docIntelEndpoint = new Uri(
            Environment.GetEnvironmentVariable("DOCUMENT_INTELLIGENCE_ENDPOINT")!);
        services.AddSingleton(new DocumentIntelligenceClient(docIntelEndpoint, credential));

        // Cosmos DB
        var cosmosEndpoint = Environment.GetEnvironmentVariable("COSMOS_ENDPOINT")!;
        services.AddSingleton(new CosmosClient(cosmosEndpoint, credential, new CosmosClientOptions
        {
            SerializerOptions = new CosmosSerializationOptions
            {
                PropertyNamingPolicy = CosmosPropertyNamingPolicy.CamelCase
            }
        }));

        // AI Search clients
        var searchEndpoint = new Uri(Environment.GetEnvironmentVariable("AI_SEARCH_ENDPOINT")!);
        services.AddSingleton(new SearchClient(
            searchEndpoint,
            Environment.GetEnvironmentVariable("AI_SEARCH_INDEX_NAME")!,
            credential));
        services.AddSingleton(new SearchIndexClient(searchEndpoint, credential));

        // Embedding client via Azure OpenAI (Foundry endpoint)
        var foundryEndpoint = new Uri(Environment.GetEnvironmentVariable("FOUNDRY_ENDPOINT")!);
        var embeddingDeployment = Environment.GetEnvironmentVariable("EMBEDDING_DEPLOYMENT_NAME")
            ?? "text-embedding-3-large";
        services.AddSingleton(_ =>
        {
            var aoaiClient = new Azure.AI.OpenAI.AzureOpenAIClient(foundryEndpoint, credential);
            return aoaiClient.GetEmbeddingClient(embeddingDeployment);
        });

        // Search index setup (runs once on startup to ensure the index exists)
        services.AddSingleton<SearchIndexSetup>();
    })
    .Build();

// Ensure AI Search index exists before processing any messages
await host.Services.GetRequiredService<SearchIndexSetup>().EnsureIndexAsync();

await host.RunAsync();

using Azure.Search.Documents.Indexes;
using Azure.Search.Documents.Indexes.Models;
using DocumentClassification.Functions.Models;
using Microsoft.Extensions.Logging;

namespace DocumentClassification.Functions.Services;

/// <summary>
/// Ensures the AI Search <c>document-chunks</c> vector index exists on startup.
/// </summary>
public class SearchIndexSetup
{
    private readonly SearchIndexClient _indexClient;
    private readonly ILogger<SearchIndexSetup> _logger;
    private readonly string _indexName;

    public SearchIndexSetup(SearchIndexClient indexClient, ILogger<SearchIndexSetup> logger)
    {
        _indexClient = indexClient;
        _logger = logger;
        _indexName = Environment.GetEnvironmentVariable("AI_SEARCH_INDEX_NAME") ?? "document-chunks";
    }

    public async Task EnsureIndexAsync()
    {
        try
        {
            await _indexClient.GetIndexAsync(_indexName);
            _logger.LogInformation("AI Search index '{IndexName}' already exists.", _indexName);
        }
        catch (Azure.RequestFailedException ex) when (ex.Status == 404)
        {
            _logger.LogInformation("Creating AI Search index '{IndexName}'.", _indexName);
            await _indexClient.CreateOrUpdateIndexAsync(BuildIndexDefinition());
        }
    }

    private SearchIndex BuildIndexDefinition()
    {
        const string vectorConfigName = "embedding-config";
        const string profileName = "embedding-profile";

        var index = new SearchIndex(_indexName)
        {
            VectorSearch = new VectorSearch
            {
                Algorithms =
                {
                    new HnswAlgorithmConfiguration(vectorConfigName)
                    {
                        Parameters = new HnswParameters { Metric = VectorSearchAlgorithmMetric.Cosine }
                    }
                },
                Profiles = { new VectorSearchProfile(profileName, vectorConfigName) }
            },
            SemanticSearch = new SemanticSearch
            {
                Configurations =
                {
                    new SemanticConfiguration("default", new SemanticPrioritizedFields
                    {
                        ContentFields = { new SemanticField("content") }
                    })
                }
            }
        };

        var fields = new FieldBuilder().Build(typeof(SearchIndexDocument));
        foreach (var field in fields)
            index.Fields.Add(field);

        return index;
    }
}

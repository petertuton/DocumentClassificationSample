using Azure.Search.Documents.Indexes;
using Azure.Search.Documents.Indexes.Models;

namespace DocumentClassification.Functions.Models;

/// <summary>
/// Document stored in the AI Search <c>document-chunks</c> index.
/// Each record is one text chunk with its vector embedding.
/// </summary>
public class SearchIndexDocument
{
    [SimpleField(IsKey = true, IsFilterable = true)]
    public string Id { get; set; } = string.Empty;

    [SearchableField(AnalyzerName = LexicalAnalyzerName.Values.EnLucene)]
    public string Content { get; set; } = string.Empty;

    [VectorSearchField(VectorSearchDimensions = 3072, VectorSearchProfileName = "embedding-profile")]
    public float[] ContentVector { get; set; } = [];

    [SimpleField(IsFilterable = true, IsFacetable = true)]
    public string CorrelationId { get; set; } = string.Empty;

    [SimpleField(IsFilterable = true, IsFacetable = true)]
    public string DocumentType { get; set; } = string.Empty;

    [SimpleField(IsFilterable = true)]
    public string DocumentName { get; set; } = string.Empty;

    [SimpleField(IsFilterable = true)]
    public int ChunkIndex { get; set; }
}

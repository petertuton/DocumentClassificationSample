using System.ComponentModel.DataAnnotations;

namespace DocumentClassification.WebApp.Models;

public record ChatRequest(
    [Required] string Query,
    string? CorrelationId = null);

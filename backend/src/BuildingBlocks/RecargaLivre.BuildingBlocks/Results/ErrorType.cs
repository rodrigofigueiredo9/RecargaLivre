namespace RecargaLivre.BuildingBlocks.Results;

/// <summary>
/// Categoria do erro. Na camada Api, cada tipo vira um status HTTP em ProblemDetails.
/// </summary>
public enum ErrorType
{
    None = 0,
    Validation = 1,
    NotFound = 2,
    Conflict = 3,
    Failure = 4,
}

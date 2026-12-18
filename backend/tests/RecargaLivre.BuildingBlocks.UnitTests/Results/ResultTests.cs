using RecargaLivre.BuildingBlocks.Results;

namespace RecargaLivre.BuildingBlocks.UnitTests.Results;

public class ResultTests
{
    private static readonly Error SlotUnavailable =
        Error.Conflict("Reservation.SlotUnavailable", "O conector já está reservado nesse horário.");

    [Fact]
    public void Success_SemValor_RetornaSucessoSemErro()
    {
        // Arrange e Act
        var result = Result.Success();

        // Assert
        Assert.True(result.IsSuccess);
        Assert.False(result.IsFailure);
        Assert.Equal(Error.None, result.Error);
    }

    [Fact]
    public void Failure_ComErro_RetornaFalhaComOMesmoErro()
    {
        var result = Result.Failure(SlotUnavailable);

        Assert.True(result.IsFailure);
        Assert.Equal(SlotUnavailable, result.Error);
        Assert.Equal(ErrorType.Conflict, result.Error.Type);
    }

    [Fact]
    public void Failure_ComErrorNone_LancaArgumentException()
    {
        Assert.Throws<ArgumentException>(() => Result.Failure(Error.None));
    }

    [Fact]
    public void SuccessGenerico_ComValor_ExpoeOValor()
    {
        var result = Result.Success(42);

        Assert.True(result.IsSuccess);
        Assert.Equal(43, result.Value);
    }

    [Fact]
    public void FailureGenerico_AoLerValue_LancaInvalidOperationException()
    {
        var result = Result.Failure<int>(SlotUnavailable);

        Assert.Throws<InvalidOperationException>(() => result.Value);
    }

    [Fact]
    public void Error_ComMesmosDados_SaoIguais()
    {
        var copia = Error.Conflict("Reservation.SlotUnavailable", "O conector já está reservado nesse horário.");

        Assert.Equal(SlotUnavailable, copia);
    }
}

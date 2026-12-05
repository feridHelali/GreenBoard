using System.IO;
using InfiniteCanvas.App;

namespace InfiniteCanvas.App.Tests;

public class LicenseTests : IDisposable
{
    private readonly string _dir = Path.Combine(Path.GetTempPath(), "GreenBoardLicenceTests", Guid.NewGuid().ToString("N"));
    private string LicFile => Path.Combine(_dir, "licence.json");

    public LicenseTests() => Directory.CreateDirectory(_dir);
    public void Dispose() { try { Directory.Delete(_dir, true); } catch { } }

    [Fact]
    public void Hash_MatchesGeneratorScript()
    {
        // Même valeur que tools/generate-serials.ps1 et GreenBoard.iss (préfixe "GreenBoard.serial.v1:")
        Assert.Equal("bf92f430b45e09761a578d429f9c205323f66c18ed9cbc16d8fe397dc812b85b", SerialKey.Hash("0123456789ABCDEFGHJK"));
    }

    [Theory]
    [InlineData("GB-01234-56789-ABCDE-FGHJK")]
    [InlineData("gb 01234 56789 abcde fghjk")]
    [InlineData("0123456789ABCDEFGHJK")]
    [InlineData("O1234-56789-ABCDE-FGHJK")] // O lu comme 0
    public void Normalize_AcceptsUsualSpellings(string input) =>
        Assert.Equal("0123456789ABCDEFGHJK", SerialKey.Normalize(input));

    [Theory]
    [InlineData(null)]
    [InlineData("")]
    [InlineData("GB-0123-56789-ABCDE-FGHJK")] // trop court
    [InlineData("GB-01234-56789-ABCDE-FGHJU")] // U hors alphabet
    public void Normalize_RejectsNonSerials(string? input) => Assert.Null(SerialKey.Normalize(input));

    [Fact]
    public void Format_AddsPrefixAndDashes() =>
        Assert.Equal("GB-01234-56789-ABCDE-FGHJK", SerialKey.Format("0123456789ABCDEFGHJK"));

    [Fact]
    public void Registry_Holds500DistinctHashes()
    {
        Assert.True(SerialKey.KnownHashes.Count >= 500);
        Assert.All(SerialKey.KnownHashes, h => Assert.Matches("^[0-9a-f]{64}$", h));
    }

    [Theory]
    [InlineData("GB-2EYK5-JEKWK-CYDB6-NT7NG")] // ancienne clé à somme de contrôle (révoquée)
    [InlineData("GB-01234-56789-ABCDE-FGHJK")] // bien formé mais jamais émis
    public void IsValidKey_RejectsUnknownKeys(string key) => Assert.False(LicenseManager.IsValidKey(key));

    [Fact]
    public void Check_FirstRun_StartsTrial()
    {
        var (allowed, message) = LicenseManager.Check(LicFile, new DateTime(2026, 12, 1, 0, 0, 0, DateTimeKind.Utc));
        Assert.True(allowed);
        Assert.Contains("30 jours", message);
        Assert.NotNull(LicenseManager.Load(LicFile)?.FirstRun);
    }

    [Fact]
    public void Check_AfterThirtyDays_Blocks()
    {
        var start = new DateTime(2026, 12, 1, 0, 0, 0, DateTimeKind.Utc);
        LicenseManager.Check(LicFile, start);
        Assert.True(LicenseManager.Check(LicFile, start.AddDays(29)).Allowed);
        Assert.False(LicenseManager.Check(LicFile, start.AddDays(30)).Allowed);
    }

    [Fact]
    public void Check_RevokedKey_KeepsTrialStart()
    {
        File.WriteAllText(LicFile, """{ "Key": "GB-2EYK5-JEKWK-CYDB6-NT7NG", "ActivatedAt": null, "FirstRun": "2026-01-01T00:00:00Z" }""");
        Assert.False(LicenseManager.Check(LicFile, new DateTime(2026, 12, 1, 0, 0, 0, DateTimeKind.Utc)).Allowed);
    }

    [Fact]
    public void Load_ReadsInstallerJson()
    {
        // Format écrit par GreenBoard.iss (et celui, défectueux, des versions 1.0.x : clé minuscule, dates vides)
        File.WriteAllText(LicFile, "{\r\n  \"key\": \"GB-AAAAA-BBBBB-CCCCC-DDDDD\",\r\n  \"activatedAt\": \"\",\r\n  \"firstRun\": \"\"\r\n}");
        var data = LicenseManager.Load(LicFile);
        Assert.Equal("GB-AAAAA-BBBBB-CCCCC-DDDDD", data?.Key);
        Assert.Null(data?.FirstRun);
    }

    /// <summary>
    /// Sur le poste de l'éditeur seulement : chaque numéro du registre privé (..\GreenBoard-licensing, jamais dans le
    /// dépôt) est accepté, puis enregistré et relu. Ailleurs le registre est absent et le test ne vérifie rien.
    /// </summary>
    [Fact]
    public void PrivateRegister_EverySerialIsAccepted()
    {
        var dir = new DirectoryInfo(AppContext.BaseDirectory);
        while (dir != null && !File.Exists(Path.Combine(dir.FullName, "InfiniteCanvas.sln"))) dir = dir.Parent;
        var csv = dir?.Parent is { } ws ? Path.Combine(ws.FullName, "GreenBoard-licensing", "serials-500.csv") : null;
        if (csv is null || !File.Exists(csv)) return;

        var serials = File.ReadLines(csv).Skip(1).Select(l => l.Split(',')[0].Trim('"')).ToList();
        Assert.Equal(500, serials.Count);
        Assert.All(serials, s => Assert.True(LicenseManager.IsValidKey(s), s));

        LicenseManager.Save(serials[0].ToLowerInvariant().Replace("-", ""), LicFile);
        Assert.Equal(serials[0], LicenseManager.Load(LicFile)?.Key);
        Assert.Equal((true, ""), LicenseManager.Check(LicFile));
    }

    [Fact]
    public void Load_CorruptFile_ReturnsNull()
    {
        File.WriteAllText(LicFile, "{ pas du json");
        Assert.Null(LicenseManager.Load(LicFile));
    }
}

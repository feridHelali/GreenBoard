using System.IO;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;

namespace InfiniteCanvas.App;

/// <summary>
/// Numéro de série GreenBoard : 20 caractères Crockford base 32 (sans I, L, O, U), affichés
/// <c>GB-XXXXX-XXXXX-XXXXX-XXXXX</c>, soit 100 bits aléatoires.
/// </summary>
/// <remarks>
/// L'application ne contient jamais les numéros, seulement leurs SHA-256 (<see cref="Hash"/>), dans la ressource
/// incorporée <c>Licensing/serials.sha256</c> écrite par <c>tools/generate-serials.ps1</c>. Rien dans le code public ne
/// permet donc de fabriquer un numéro valide. L'installateur (<c>GreenBoard.iss</c>) applique la même règle.
/// </remarks>
public static class SerialKey
{
    public const string Alphabet = "0123456789ABCDEFGHJKMNPQRSTVWXYZ";
    public const int Length = 20;

    /// <summary>Préfixe haché avec le numéro ; doit correspondre à <c>generate-serials.ps1</c> et <c>GreenBoard.iss</c>.</summary>
    public const string HashPrefix = "GreenBoard.serial.v1:";

    /// <summary>Caractères acceptés à la saisie (alphabet + I, L, O lus comme 1, 1, 0 + séparateurs).</summary>
    public static bool IsInputChar(char c)
    {
        c = char.ToUpperInvariant(c);
        return Alphabet.Contains(c) || c is 'I' or 'L' or 'O' or '-' or ' ';
    }

    /// <returns>Les 20 caractères en majuscules, sans séparateurs ni préfixe « GB » ; null si ce n'est pas un numéro.</returns>
    public static string? Normalize(string? input)
    {
        if (input is null) return null;
        var compact = new StringBuilder();
        foreach (var raw in input.ToUpperInvariant())
        {
            if (raw is '-' or ' ' or '\t') continue;
            compact.Append(raw);
        }
        // Préfixe « GB » facultatif (22 caractères avec, 20 sans)
        var s = compact.Length == Length + 2 && compact[0] == 'G' && compact[1] == 'B'
            ? compact.ToString(2, Length)
            : compact.ToString();
        if (s.Length != Length) return null;

        var result = new StringBuilder(Length);
        foreach (var c in s)
        {
            var mapped = c switch { 'I' or 'L' => '1', 'O' => '0', _ => c };
            if (!Alphabet.Contains(mapped)) return null;
            result.Append(mapped);
        }
        return result.ToString();
    }

    /// <summary>SHA-256 hexadécimal minuscule de <see cref="HashPrefix"/> + le numéro normalisé.</summary>
    public static string Hash(string normalized) =>
        Convert.ToHexStringLower(SHA256.HashData(Encoding.UTF8.GetBytes(HashPrefix + normalized)));

    /// <summary><c>GB-XXXXX-XXXXX-XXXXX-XXXXX</c>.</summary>
    public static string Format(string normalized) =>
        "GB-" + string.Join('-', Enumerable.Range(0, Length / 5).Select(i => normalized.Substring(i * 5, 5)));

    /// <summary>Empreintes des numéros livrés avec cette version (ressource incorporée).</summary>
    public static IReadOnlySet<string> KnownHashes => Registry.Value;

    private static readonly Lazy<HashSet<string>> Registry = new(() =>
    {
        using var stream = typeof(SerialKey).Assembly.GetManifestResourceStream("GreenBoard.Licensing.serials.sha256");
        if (stream is null) return [];
        using var reader = new StreamReader(stream);
        return reader.ReadToEnd().Split('\n')
            .Select(l => l.Trim())
            .Where(l => l.Length == 64 && !l.StartsWith('#'))
            .ToHashSet(StringComparer.Ordinal);
    });

    /// <summary>Vrai si la saisie est un numéro livré avec cette version.</summary>
    public static bool IsValid(string? input) =>
        Normalize(input) is { } n && KnownHashes.Contains(Hash(n));
}

/// <summary>
/// Gestion de la licence GreenBoard.
/// - Numéro de série valide : illimité
/// - Sinon : mode d'essai de 30 jours à partir du premier lancement, puis numéro obligatoire.
/// </summary>
public static class LicenseManager
{
    public const int DemoDays = 30;

    private static readonly JsonSerializerOptions ReadOptions = new() { PropertyNameCaseInsensitive = true };
    private static readonly JsonSerializerOptions WriteOptions = new() { WriteIndented = true };

    public static string LicencePath =>
        Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "GreenBoard", "licence.json");

    public sealed record LicenceData(string? Key, DateTime? ActivatedAt, DateTime? FirstRun);

    /// <summary>Vrai si la clé est un numéro de série livré avec cette version.</summary>
    public static bool IsValidKey(string? key) => SerialKey.IsValid(key);

    /// <summary>Charge la licence stockée (null si absente ou illisible). Tolère le JSON écrit par l'installateur.</summary>
    public static LicenceData? Load(string? path = null)
    {
        path ??= LicencePath;
        try
        {
            if (!File.Exists(path)) return null;
            using var doc = JsonDocument.Parse(File.ReadAllText(path));
            string? Str(string name) =>
                doc.RootElement.EnumerateObject().FirstOrDefault(p => p.Name.Equals(name, StringComparison.OrdinalIgnoreCase))
                    is { Value.ValueKind: JsonValueKind.String } p ? p.Value.GetString() : null;
            DateTime? Date(string name) =>
                DateTime.TryParse(Str(name), null, System.Globalization.DateTimeStyles.RoundtripKind, out var d) ? d : null;
            return new LicenceData(Str("Key"), Date("ActivatedAt"), Date("FirstRun"));
        }
        catch
        {
            return null;
        }
    }

    /// <summary>Enregistre un numéro valide (format normalisé), en gardant la date du premier lancement.</summary>
    public static void Save(string key, string? path = null)
    {
        path ??= LicencePath;
        var n = SerialKey.Normalize(key) ?? throw new ArgumentException("Numéro de série invalide.", nameof(key));
        var previous = Load(path);
        var now = DateTime.UtcNow;
        Write(path, new LicenceData(SerialKey.Format(n), now, previous?.FirstRun ?? now));
    }

    /// <summary>
    /// Détermine si l'application peut démarrer : (autorisé, message). Message vide si licence valide, rappel des jours
    /// restants pendant l'essai, explication si l'essai est terminé.
    /// </summary>
    public static (bool Allowed, string Message) Check(string? path = null, DateTime? nowUtc = null)
    {
        path ??= LicencePath;
        var now = nowUtc ?? DateTime.UtcNow;
        var data = Load(path);

        if (data is { Key: { } k } && IsValidKey(k)) return (true, "");

        // Pas de numéro valide (aucun, ou ancienne clé révoquée) : mode d'essai
        var firstRun = data?.FirstRun;
        if (firstRun is null)
        {
            firstRun = now;
            Write(path, new LicenceData(data?.Key, null, now));
        }

        var daysLeft = DemoDays - (now - firstRun.Value.ToUniversalTime()).Days;
        if (daysLeft > 0)
        {
            var s = daysLeft > 1 ? "s" : "";
            return (true, $"Version d'essai : {daysLeft} jour{s} restant{s}.");
        }

        return (false, "La période d'essai de 30 jours est terminée. Entrez votre numéro de série pour continuer à utiliser GreenBoard.");
    }

    private static void Write(string path, LicenceData data)
    {
        try
        {
            Directory.CreateDirectory(Path.GetDirectoryName(path)!);
            File.WriteAllText(path, JsonSerializer.Serialize(data, WriteOptions));
        }
        catch (IOException) { }
        catch (UnauthorizedAccessException) { }
    }
}

using System.Text.Encodings.Web;
using System.Text.Json;

namespace InfiniteCanvas.App;

/// <summary>
/// Configuration d'OpenCode pour le serveur MCP de GreenBoard, affichée dans Aide › Assistant IA.
/// Format d'OpenCode 2.x : <c>mcp › servers › greenboard</c>, celui qu'écrit <c>opencode mcp add</c> (vérifié avec
/// OpenCode 2.1.2, qui lit encore l'ancien format sans « servers »).
/// </summary>
public static class OpenCodeSetup
{
    private static readonly JsonSerializerOptions Indented = new()
    {
        WriteIndented = true,
        Encoder = JavaScriptEncoder.UnsafeRelaxedJsonEscaping // accents lisibles dans le chemin, JSON valide
    };

    /// <summary>Commande à taper : ajoute le serveur à la configuration globale (lue dans tous les dossiers).</summary>
    public static string Command(string exe) => $"opencode mcp add greenboard --global -- \"{exe}\"";

    /// <summary>Bloc à placer dans <c>%USERPROFILE%\.config\opencode\opencode.json</c>.</summary>
    public static string Config(string exe) => JsonSerializer.Serialize(new Dictionary<string, object>
    {
        ["$schema"] = "https://opencode.ai/config.json",
        ["mcp"] = new { servers = new { greenboard = new { type = "local", command = new[] { exe }, enabled = true } } }
    }, Indented);
}

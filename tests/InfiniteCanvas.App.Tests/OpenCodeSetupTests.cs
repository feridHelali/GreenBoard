using System.Text.Json;
using InfiniteCanvas.App;

namespace InfiniteCanvas.App.Tests;

public class OpenCodeSetupTests
{
    private const string Exe = @"C:\Users\Élève\AppData\Local\Programs\GreenBoard\mcp\InfiniteCanvas.Mcp.exe";

    [Fact]
    public void Config_UsesOpenCode2ServersLayout()
    {
        using var doc = JsonDocument.Parse(OpenCodeSetup.Config(Exe));
        var gb = doc.RootElement.GetProperty("mcp").GetProperty("servers").GetProperty("greenboard");
        Assert.Equal("local", gb.GetProperty("type").GetString());
        Assert.Equal(Exe, gb.GetProperty("command")[0].GetString());
        Assert.True(gb.GetProperty("enabled").GetBoolean());
    }

    [Fact]
    public void Config_KeepsAccentsReadable() => Assert.Contains("Élève", OpenCodeSetup.Config(Exe));

    [Fact]
    public void Command_AddsToGlobalConfigWithQuotedPath() =>
        Assert.Equal($"opencode mcp add greenboard --global -- \"{Exe}\"", OpenCodeSetup.Command(Exe));
}

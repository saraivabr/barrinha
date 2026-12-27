using System.IO;
using System.Text.Json;
using Barrinha.Nucleo;
using Microsoft.Win32;

namespace Barrinha.App;

/// <summary>Preferências em %APPDATA%\Barrinha. As regras são o mesmo regras.json do Mac.</summary>
class Ajustes
{
    public bool Ativo { get; set; } = true;
    public HashSet<string> IAsDesligadas { get; set; } = [];
    public HashSet<string> ProgramasExcluidos { get; set; } = [];

    static readonly string Pasta = Directory.CreateDirectory(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "Barrinha")).FullName;
    static readonly string Arquivo = Path.Combine(Pasta, "ajustes.json");
    public static readonly string ArquivoDeRegras = Path.Combine(Pasta, "regras.json");

    public IEnumerable<Assistente> IAs => Assistente.Todos.Where(a => !IAsDesligadas.Contains(a.Id));

    public static Ajustes Abrir()
    {
        if (!File.Exists(ArquivoDeRegras))
        {
            using var m = typeof(Ajustes).Assembly.GetManifestResourceStream("regras.json")!;
            using var f = File.Create(ArquivoDeRegras); m.CopyTo(f);
        }
        try { return JsonSerializer.Deserialize<Ajustes>(File.ReadAllText(Arquivo)) ?? new(); }
        catch (Exception e) when (e is IOException or JsonException) { return new(); }
    }

    public void Salvar() => File.WriteAllText(Arquivo, JsonSerializer.Serialize(this));

    /// <summary>Lido a cada uso: editar o arquivo vale na hora.</summary>
    public static IReadOnlyList<Regra> LerRegras()
    {
        try { return Regras.Ler(File.ReadAllText(ArquivoDeRegras)); }
        catch (Exception e) when (e is IOException or JsonException) { return []; }
    }

    const string Inicio = @"Software\Microsoft\Windows\CurrentVersion\Run";
    public static bool AbreComOWindows
    {
        get { using var k = Registry.CurrentUser.OpenSubKey(Inicio); return k?.GetValue("Barrinha") != null; }
        set
        {
            using var k = Registry.CurrentUser.CreateSubKey(Inicio);
            if (value) k.SetValue("Barrinha", $"\"{Environment.ProcessPath}\""); else k.DeleteValue("Barrinha", false);
        }
    }
}

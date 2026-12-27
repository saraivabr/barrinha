using System.Diagnostics;
using System.Windows;
using System.Windows.Automation;
using System.Windows.Automation.Text;

namespace Barrinha.App;

record Leitura(string Texto, bool Editavel, Rect? Area);

/// <summary>Lê a seleção: primeiro pela Automação de Interface, depois simulando Ctrl+C.</summary>
static class Leitor
{
    // No terminal, Ctrl+C sem seleção encerra o que está rodando. No Explorer, copiaria arquivos.
    static readonly HashSet<string> SemCopia = new(StringComparer.OrdinalIgnoreCase)
        { "WindowsTerminal", "conhost", "OpenConsole", "cmd", "powershell", "pwsh", "mintty", "alacritty", "wezterm-gui", "putty", "explorer" };

    record Achado(string Texto, bool Editavel, Rect? Area, bool Senha, bool Confiavel);

    public static (uint Pid, string Nome) ProgramaDaFrente()
    {
        Nativo.GetWindowThreadProcessId(Nativo.GetForegroundWindow(), out var pid);
        try { using var p = Process.GetProcessById((int)pid); return (pid, p.ProcessName); } catch (ArgumentException) { return (pid, ""); }
    }

    public static async Task<Leitura?> Ler(string programa, bool permiteCopia)
    {
        // Fora da linha da interface e com limite: um programa travado não pode travar a Barrinha.
        var busca = Task.Run(PorAutomacao);
        var a = await Task.WhenAny(busca, Task.Delay(900)) == busca ? await busca : null;
        if (a is { Senha: true }) return null;
        if (a is { Texto.Length: > 0 } or { Confiavel: true } || !permiteCopia || SemCopia.Contains(programa))
            return new(a?.Texto ?? "", a?.Editavel ?? false, a?.Area);
        return new(await Transferencia.CopiarSelecao() ?? "", a?.Editavel ?? false, null);
    }

    static Achado? PorAutomacao()
    {
        try
        {
            var e = AutomationElement.FocusedElement;
            if (e is null) return null;
            if (e.Current.IsPassword) return new("", false, null, true, true);
            var editavel = e.TryGetCurrentPattern(ValuePattern.Pattern, out var v) ? !((ValuePattern)v).Current.IsReadOnly
                                                                                    : e.Current.ControlType == ControlType.Edit;
            if (!e.TryGetCurrentPattern(TextPattern.Pattern, out var p)) return new("", editavel, null, false, false);
            TextPatternRange[] trechos = ((TextPattern)p).GetSelection();
            if (trechos.Length == 0) return new("", editavel, null, false, true);
            if (!editavel && trechos[0].GetAttributeValue(TextPattern.IsReadOnlyAttribute) is false) editavel = true;
            var linhas = trechos[0].GetBoundingRectangles();
            return new(string.Join("\n", trechos.Select(t => t.GetText(100_000))), editavel, linhas.Length == 1 ? linhas[0] : null, false, true);
        }
        // Cada programa implementa isto do seu jeito; erro aqui só quer dizer "não sei".
        catch (Exception) { return null; }
    }
}

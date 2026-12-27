using System.Diagnostics;
using System.Windows;
using Barrinha.Nucleo;
using Formas = System.Windows.Forms;

namespace Barrinha.App;

static class Program
{
    [STAThread]
    static void Main()
    {
        using var unica = new Mutex(true, @"Local\ai.saraiva.barrinha", out var primeira);
        if (!primeira) return;

        var app = new Application { ShutdownMode = ShutdownMode.OnExplicitShutdown };
        var aj = Ajustes.Abrir();
        using var controlador = new Controlador(aj);
        using var icone = new Formas.NotifyIcon
        {
            Text = "Barrinha", Visible = true, ContextMenuStrip = new Formas.ContextMenuStrip(),
            Icon = System.Drawing.Icon.ExtractAssociatedIcon(Environment.ProcessPath!),
        };
        icone.ContextMenuStrip.Opening += (_, e) => { Montar(icone.ContextMenuStrip.Items, aj, controlador, app); e.Cancel = false; };
        app.Run();
        icone.Visible = false;
    }

    /// <summary>Refeito a cada abertura, para mostrar sempre o estado atual.</summary>
    static void Montar(Formas.ToolStripItemCollection m, Ajustes aj, Controlador c, Application app)
    {
        m.Clear();
        Formas.ToolStripMenuItem Item(string t, bool ligado, Action f) { var i = new Formas.ToolStripMenuItem(t) { Checked = ligado }; i.Click += (_, _) => f(); return i; }
        void Alternar(HashSet<string> s, string x) { if (!s.Remove(x)) s.Add(x); aj.Salvar(); }

        m.Add(Item("Ativada", aj.Ativo, () => { aj.Ativo = !aj.Ativo; aj.Salvar(); }));
        foreach (var p in aj.ProgramasExcluidos.Append(c.UltimoPrograma).Where(p => p != "").Distinct().ToList())
            m.Add(Item($"Não aparecer em {p}", aj.ProgramasExcluidos.Contains(p), () => Alternar(aj.ProgramasExcluidos, p)));
        m.Add(new Formas.ToolStripSeparator());
        foreach (var a in Assistente.Todos) m.Add(Item($"Mandar para {a.Titulo}", !aj.IAsDesligadas.Contains(a.Id), () => Alternar(aj.IAsDesligadas, a.Id)));
        m.Add(new Formas.ToolStripSeparator());
        m.Add(Item("Editar regras…", false, () => Process.Start("notepad.exe", $"\"{Ajustes.ArquivoDeRegras}\"")));
        m.Add(Item("Abrir com o Windows", Ajustes.AbreComOWindows, () => Ajustes.AbreComOWindows = !Ajustes.AbreComOWindows));
        m.Add(Item("Sair da Barrinha", false, app.Shutdown));
    }
}

using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;
using System.Windows;
using System.Windows.Automation;
using System.Windows.Controls;

// Usa a Barrinha como uma pessoa: seleciona com o mouse, clica na barra e confere o resultado.
// Mexe no mouse e na área de transferência de verdade. Uso: Prova <Barrinha.exe> <pasta das fotos>
static class Prova
{
    [DllImport("user32.dll")] static extern bool SetCursorPos(int x, int y);
    [DllImport("user32.dll")] static extern void mouse_event(uint f, int x, int y, int d, IntPtr e);

    static TextBox campo = null!; static PasswordBox senha = null!; static Window janela = null!;
    static string pasta = ""; static int falhas; static int pid;

    [STAThread]
    static int Main(string[] args)
    {
        pasta = Directory.CreateDirectory(args[1]).FullName;
        campo = new() { FontSize = 26, Margin = new(20), Height = 50 };
        senha = new() { FontSize = 26, Margin = new(20), Height = 50, Password = "segredo-do-campo" };
        var p = new StackPanel(); p.Children.Add(campo); p.Children.Add(senha);
        janela = new() { Title = "Prova", Left = 200, Top = 300, Width = 760, Height = 260, Content = p, Topmost = true };
        var app = new Application();
        janela.Loaded += (_, _) => new Thread(() =>
        {
            Process? b = null;
            try { b = Process.Start(args[0]); pid = b!.Id; Thread.Sleep(4000); Passos(); Confere(!b.HasExited, "a Barrinha continua aberta no fim"); }
            catch (Exception e) { falhas++; Console.WriteLine("FALHOU com erro: " + e); Foto("erro"); }
            finally { try { b?.Kill(); } catch (InvalidOperationException) { } janela.Dispatcher.Invoke(app.Shutdown); }
        }) { IsBackground = true }.Start();
        app.Run(janela);
        Console.WriteLine(falhas == 0 ? "PROVA OK" : $"{falhas} falhas");
        return falhas == 0 ? 0 : 1;
    }

    static void Passos()
    {
        const string frase = "Ana, te envio a proposta amanhã";
        Copiado("o que eu tinha antes");

        Selecionar(frase);
        var b = Botoes(); Foto("1-barra");
        Confere(new[] { "Buscar", "Traduzir", "Mandar para uma IA", "Recortar", "Copiar", "Colar" }.All(b.Contains), "barra completa: " + string.Join(", ", b));
        Confere(Copiado() == "o que eu tinha antes", "selecionar não mexe no que estava copiado");
        Clicar("Copiar"); Thread.Sleep(500);
        Confere(Copiado() == frase, "Copiar copia a seleção");
        Confere(Na(() => campo.IsKeyboardFocused), "o campo não perde o foco");

        Selecionar(frase); Clicar("Recortar"); Thread.Sleep(700);
        Confere(Na(() => campo.Text) == "" && Copiado() == frase, "Recortar tira do campo");

        Selecionar(frase); Clicar("Mandar para uma IA"); Thread.Sleep(400);
        b = Botoes(); Foto("2-ias");
        Confere(new[] { "ChatGPT", "Claude", "Muse" }.All(b.Contains), "escolha de IA: " + string.Join(", ", b));
        Teclado(); Confere(Botoes(600).Count == 0, "digitar esconde a barra");

        Selecionar("Só hoje: 40% de desconto");
        Confere(Botoes().Contains("1 regra"), "regra do Guardião aparece"); Foto("3-regra");

        const string segredo = "senha: girassol-4821";
        Selecionar(segredo);
        b = Botoes(); Foto("4-segredo");
        Confere(b.Contains("Guardar no cofre") && !b.Contains("Buscar") && !b.Contains("Copiar") && !b.Contains("Mandar para uma IA"), "segredo só oferece o cofre: " + string.Join(", ", b));
        Clicar("Guardar no cofre"); Thread.Sleep(1200); Foto("5-cofre");
        var nome = "prova " + Environment.TickCount64;
        System.Windows.Forms.SendKeys.SendWait(nome + "{ENTER}"); Thread.Sleep(900);
        Copiado("volta depois");
        Selecionar("trocar isto aqui"); Clicar("Colar do cofre"); Thread.Sleep(400); Foto("6-lista"); Clicar(nome); Thread.Sleep(1500);
        Confere(Na(() => campo.Text) == segredo, "o cofre cola o valor");
        Confere(Copiado() == "volta depois", "a senha não fica copiada");
        Process.Start(new ProcessStartInfo("cmdkey", $"/delete:\"Barrinha/{nome}\"") { CreateNoWindow = true })?.WaitForExit();

        Na(() => senha.Focus()); Arrastar(senha);
        Confere(Botoes(1500).Count == 0, "campo de senha não abre a barra");

        Selecionar(frase); Clicar("Mandar para uma IA"); Thread.Sleep(400); Clicar("Muse"); Thread.Sleep(2500); Foto("7-muse");
        Confere(Copiado() == frase, "Muse: o texto fica pronto para colar");
    }

    static void Confere(bool ok, string caso) { Console.WriteLine((ok ? "ok      " : "FALHOU  ") + caso); if (!ok) { falhas++; Foto("falha-" + falhas); } }
    static T Na<T>(Func<T> f) => janela.Dispatcher.Invoke(f);
    static string Copiado() => Na(Clipboard.GetText);
    static void Copiado(string t) => janela.Dispatcher.Invoke(() => Clipboard.SetDataObject(t, true));

    static void Selecionar(string t)
    {
        Na(() => { janela.Activate(); campo.Text = t; campo.Select(0, 0); return campo.Focus(); });
        Thread.Sleep(700); Arrastar(campo);
    }
    static void Arrastar(Control c)
    {
        var (a, b) = Na(() => (c.PointToScreen(new(3, c.ActualHeight / 2)), c.PointToScreen(new(c.ActualWidth - 6, c.ActualHeight / 2))));
        SetCursorPos((int)a.X, (int)a.Y); Thread.Sleep(80); mouse_event(2, 0, 0, 0, 0);
        for (var i = 1; i <= 12; i++) { SetCursorPos((int)(a.X + (b.X - a.X) * i / 12), (int)a.Y); Thread.Sleep(20); }
        mouse_event(4, 0, 0, 0, 0);
    }
    static void Teclado() => System.Windows.Forms.SendKeys.SendWait("{RIGHT}");

    static AutomationElement? AcharBarra() => AutomationElement.RootElement.FindFirst(TreeScope.Children, new AndCondition(
        new PropertyCondition(AutomationElement.ProcessIdProperty, pid), new PropertyCondition(AutomationElement.NameProperty, "Barrinha")));
    static List<AutomationElement> Elementos() => AcharBarra()?.FindAll(TreeScope.Descendants, new PropertyCondition(AutomationElement.ControlTypeProperty, ControlType.Button)).Cast<AutomationElement>().ToList() ?? [];

    static List<string> Botoes(int limite = 4000)
    {
        for (var t = 0; t < limite; t += 100) { Thread.Sleep(100); if (Elementos() is { Count: > 0 } e && t >= 300) return e.Select(x => x.Current.Name).ToList(); }
        return [];
    }
    static void Clicar(string nome)
    {
        Botoes();
        var e = Elementos().FirstOrDefault(x => x.Current.Name == nome) ?? throw new Exception($"não achei o botão {nome}");
        var r = e.Current.BoundingRectangle;
        SetCursorPos((int)(r.X + r.Width / 2), (int)(r.Y + r.Height / 2)); Thread.Sleep(120);
        mouse_event(2, 0, 0, 0, 0); Thread.Sleep(40); mouse_event(4, 0, 0, 0, 0);
    }
    static void Foto(string nome)
    {
        var t = System.Windows.Forms.Screen.PrimaryScreen!.Bounds;
        using var i = new System.Drawing.Bitmap(t.Width, t.Height); using var g = System.Drawing.Graphics.FromImage(i);
        g.CopyFromScreen(0, 0, 0, 0, i.Size); i.Save(Path.Combine(pasta, nome + ".png"));
    }
}

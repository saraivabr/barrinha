using System.Windows;
using System.Windows.Automation;
using System.Windows.Controls;
using System.Windows.Interop;
using System.Windows.Media;

namespace Barrinha.App;

/// <summary>Um botão da barra. Sem texto, aparece só o símbolo.</summary>
record Botao(string Titulo, string? Simbolo, Action Acao, bool MostraTexto = false, Brush? Destaque = null);

/// <summary>A barra flutuante. Nunca toma o foco: a seleção do outro programa continua viva.</summary>
class Barra : Window
{
    public static readonly Brush Azul = Fixo(0x0A, 0x84, 0xFF), Laranja = Fixo(0xE0, 0x6C, 0x00);
    static readonly Brush Fundo = Fixo(0x20, 0x21, 0x24), Borda = Fixo(0x3C, 0x3D, 0x42), Sobre = Fixo(0x3A, 0x3B, 0x40);
    // Presente no Windows 11 e no 10, nesta ordem.
    static readonly FontFamily Icones = new("Segoe Fluent Icons, Segoe MDL2 Assets");

    readonly StackPanel linha = new() { Orientation = Orientation.Horizontal };
    IntPtr janela;
    Rect ancora;

    static SolidColorBrush Fixo(byte r, byte g, byte b) { var x = new SolidColorBrush(Color.FromRgb(r, g, b)); x.Freeze(); return x; }

    public Barra()
    {
        Title = "Barrinha"; WindowStyle = WindowStyle.None; ResizeMode = ResizeMode.NoResize; AllowsTransparency = true;
        Background = Brushes.Transparent; Topmost = true; ShowInTaskbar = false; ShowActivated = false; SizeToContent = SizeToContent.WidthAndHeight;
        FontFamily = new("Segoe UI Variable Text, Segoe UI"); FontSize = 13; Foreground = Brushes.White;
        Content = new Border { Background = Fundo, BorderBrush = Borda, BorderThickness = new(1), CornerRadius = new(10), Padding = new(4), Child = linha };
        SizeChanged += (_, _) => Posicionar();
    }

    protected override void OnSourceInitialized(EventArgs e)
    {
        base.OnSourceInitialized(e);
        janela = new WindowInteropHelper(this).Handle;
        // Não ativa ao clicar e não aparece no Alt+Tab.
        const int estilo = -20; const long naoAtiva = 0x08000000, ferramenta = 0x80;
        Nativo.MudarEstilo(janela, estilo, (IntPtr)(Nativo.LerEstilo(janela, estilo).ToInt64() | naoAtiva | ferramenta));
    }

    public bool Contem(Nativo.Ponto p) => IsVisible && Nativo.GetWindowRect(janela, out var r) && p.X >= r.Esq && p.X < r.Dir && p.Y >= r.Topo && p.Y < r.Base;

    public void Mostrar(IEnumerable<Botao> botoes, Rect? em = null)
    {
        linha.Children.Clear();
        foreach (var b in botoes) linha.Children.Add(Criar(b));
        Abrir(em);
    }

    public void Avisar(string t, Rect? em = null)
    {
        linha.Children.Clear();
        linha.Children.Add(new TextBlock { Text = t, MaxWidth = 380, TextWrapping = TextWrapping.Wrap, Margin = new(10, 6, 10, 6) });
        Abrir(em);
    }

    void Abrir(Rect? em)
    {
        if (em is { } a) ancora = a;
        if (!IsVisible) Show();
        UpdateLayout(); Posicionar();
    }

    static Button Criar(Botao b)
    {
        var corpo = new StackPanel { Orientation = Orientation.Horizontal };
        if (b.Simbolo != null) corpo.Children.Add(new TextBlock { Text = b.Simbolo, FontFamily = Icones, FontSize = 14, VerticalAlignment = VerticalAlignment.Center });
        if (b.MostraTexto || b.Simbolo == null)
            corpo.Children.Add(new TextBlock { Text = b.Titulo, Margin = new(b.Simbolo == null ? 0 : 6, 0, 0, 0), VerticalAlignment = VerticalAlignment.Center });

        var caixa = new FrameworkElementFactory(typeof(Border), "caixa");
        caixa.SetValue(Border.CornerRadiusProperty, new CornerRadius(7));
        caixa.SetValue(Border.BackgroundProperty, b.Destaque ?? Brushes.Transparent);
        caixa.SetValue(Border.PaddingProperty, new Thickness(9, 5, 9, 5));
        caixa.AppendChild(new FrameworkElementFactory(typeof(ContentPresenter)));
        var modelo = new ControlTemplate(typeof(Button)) { VisualTree = caixa };
        if (b.Destaque == null)
        {
            var t = new Trigger { Property = IsMouseOverProperty, Value = true };
            t.Setters.Add(new Setter(Border.BackgroundProperty, Sobre, "caixa")); modelo.Triggers.Add(t);
        }
        var r = new Button { Content = corpo, Template = modelo, Foreground = Brushes.White, Focusable = false, ToolTip = b.Titulo, MinWidth = 32, Margin = new(0, 0, 1, 0) };
        AutomationProperties.SetName(r, b.Titulo);
        r.Click += (_, _) => b.Acao();
        return r;
    }

    /// <summary>Acima da seleção; abaixo se não couber; sempre dentro da tela. Tudo em pixels reais, por causa de telas com escalas diferentes.</summary>
    void Posicionar()
    {
        if (janela == IntPtr.Zero || !IsVisible) return;
        var m = new Nativo.Monitor { Tam = System.Runtime.InteropServices.Marshal.SizeOf<Nativo.Monitor>() };
        Nativo.GetMonitorInfo(Nativo.MonitorFromPoint(new() { X = (int)(ancora.X + ancora.Width / 2), Y = (int)ancora.Y }, 2), ref m);
        var dpi = VisualTreeHelper.GetDpi(this);
        int l = (int)Math.Ceiling(ActualWidth * dpi.DpiScaleX), a = (int)Math.Ceiling(ActualHeight * dpi.DpiScaleY);
        var x = Math.Max(m.Util.Esq, Math.Min((int)(ancora.X + ancora.Width / 2 - l / 2.0), m.Util.Dir - l));
        var y = (int)ancora.Top - a - 8;
        if (y < m.Util.Topo) y = Math.Min((int)ancora.Bottom + 8, m.Util.Base - a);
        // Sem mudar tamanho (1) nem ativar (0x10), acima de todas (-1).
        Nativo.SetWindowPos(janela, -1, x, y, 0, 0, 0x1 | 0x10);
    }
}

/// <summary>Pergunta o nome do segredo. Esta janela, sim, recebe o teclado.</summary>
class JanelaDeNome : Window
{
    readonly TextBox campo = new() { Padding = new(6), Margin = new(0, 8, 0, 8) };
    readonly TextBlock erro = new() { Foreground = Brushes.Firebrick, TextWrapping = TextWrapping.Wrap };

    public JanelaDeNome(Action<string> guardar)
    {
        Title = "Guardar no cofre"; Width = 360; SizeToContent = SizeToContent.Height; ResizeMode = ResizeMode.NoResize;
        WindowStartupLocation = WindowStartupLocation.CenterScreen; Topmost = true; FontSize = 13;
        var ok = new Button { Content = "Guardar", IsDefault = true, Padding = new(14, 5, 14, 5), HorizontalAlignment = HorizontalAlignment.Right };
        ok.Click += (_, _) =>
        {
            var n = campo.Text.Trim();
            if (n.Length == 0) return;
            try { guardar(n); Close(); }
            catch (Exception e) when (e is InvalidOperationException or System.ComponentModel.Win32Exception) { erro.Text = e.Message; }
        };
        AutomationProperties.SetName(campo, "Nome");
        var p = new StackPanel { Margin = new(16) };
        p.Children.Add(new TextBlock { Text = "Dê um nome, por exemplo: Senha do painel. O valor fica no Gerenciador de Credenciais, só neste computador.", TextWrapping = TextWrapping.Wrap });
        p.Children.Add(campo); p.Children.Add(erro); p.Children.Add(ok);
        Content = p;
        Loaded += (_, _) => { Activate(); campo.Focus(); };
    }
}

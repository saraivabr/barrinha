using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Windows;
using System.Windows.Interop;
using System.Windows.Threading;
using Barrinha.Nucleo;

namespace Barrinha.App;

/// <summary>Observa o mouse, decide quando mostrar a barra e executa as ações.</summary>
sealed class Controlador : IDisposable
{
    enum Gatilho { Arrastar, DuploClique, CliqueLongo, Atalho }

    readonly Ajustes aj;
    readonly Barra barra = new();
    readonly Dispatcher fila = Dispatcher.CurrentDispatcher;
    // Guardados em campo: se o coletor de lixo levar, o Windows chama um endereço morto.
    readonly Nativo.Gancho ouveMouse, ouveTeclado;
    readonly IntPtr gMouse;
    IntPtr gTeclado;
    readonly HwndSource atalho;
    Nativo.Ponto inicio, ultimoClique;
    uint inicioHora, ultimaHora;
    CancellationTokenSource vez = new();
    Leitura selecao = new("", false, null);

    public string UltimoPrograma { get; private set; } = "";

    public Controlador(Ajustes ajustes)
    {
        aj = ajustes; ouveMouse = Mouse; ouveTeclado = Teclado;
        gMouse = Nativo.SetWindowsHookEx(14, ouveMouse, Nativo.GetModuleHandle(null), 0);
        atalho = new HwndSource(new HwndSourceParameters("Barrinha atalho") { ParentWindow = -3, WindowStyle = 0 });
        atalho.AddHook((IntPtr h, int msg, IntPtr w, IntPtr l, ref bool ok) => { if (msg == 0x0312) { ok = true; PorAtalho(); } return 0; });
        // Ctrl+Alt+P, sem repetir enquanto a tecla está presa.
        Nativo.RegisterHotKey(atalho.Handle, 1, 0x1 | 0x2 | 0x4000, 0x50);
    }

    public void Dispose()
    {
        Nativo.UnhookWindowsHookEx(gMouse); PararTeclado();
        Nativo.UnregisterHotKey(atalho.Handle, 1); atalho.Dispose();
    }

    // O Windows corta ganchos lentos: aqui só se anota; o trabalho vai para a fila.
    IntPtr Mouse(int codigo, IntPtr w, IntPtr l)
    {
        if (codigo >= 0 && w.ToInt64() is 0x201 or 0x202 or 0x204 or 0x20A)
        {
            var m = Marshal.PtrToStructure<Nativo.Mouse>(l); var tipo = w.ToInt64();
            fila.BeginInvoke(() =>
            {
                if (barra.Contem(m.Pt)) return;
                if (tipo == 0x202) Soltou(m); else Sumir();
                if (tipo == 0x201) { inicio = m.Pt; inicioHora = m.Hora; }
            });
        }
        return Nativo.CallNextHookEx(IntPtr.Zero, codigo, w, l);
    }

    // Só existe enquanto a barra está na tela, e nunca olha qual tecla foi: qualquer uma esconde a barra.
    IntPtr Teclado(int codigo, IntPtr w, IntPtr l)
    {
        if (codigo >= 0 && w.ToInt64() is 0x100 or 0x104 && Marshal.PtrToStructure<Nativo.Teclado>(l).Extra != Nativo.Marca)
            fila.BeginInvoke(Sumir);
        return Nativo.CallNextHookEx(IntPtr.Zero, codigo, w, l);
    }
    void OuvirTeclado() { if (gTeclado == 0) gTeclado = Nativo.SetWindowsHookEx(13, ouveTeclado, Nativo.GetModuleHandle(null), 0); }
    void PararTeclado() { if (gTeclado != 0) { Nativo.UnhookWindowsHookEx(gTeclado); gTeclado = 0; } }

    void Sumir() { vez.Cancel(); PararTeclado(); barra.Hide(); }

    static double Distancia(Nativo.Ponto a, Nativo.Ponto b) => Math.Sqrt(Math.Pow(a.X - b.X, 2) + Math.Pow(a.Y - b.Y, 2));

    void Soltou(Nativo.Mouse m)
    {
        var duplo = m.Hora - ultimaHora < Nativo.GetDoubleClickTime() + 100 && Distancia(m.Pt, ultimoClique) < 5;
        ultimaHora = m.Hora; ultimoClique = m.Pt;
        if (!aj.Ativo) return;
        Gatilho? g = Distancia(m.Pt, inicio) > 6 ? Gatilho.Arrastar : duplo ? Gatilho.DuploClique
            : Nativo.GetAsyncKeyState(Nativo.Shift) < 0 ? Gatilho.Arrastar : m.Hora - inicioHora > 500 ? Gatilho.CliqueLongo : null;
        if (g is { } x) Abrir(x, m.Pt);
    }

    async void PorAtalho()
    {
        // Espera soltar Ctrl+Alt+P, para não misturar com o Ctrl+C simulado.
        for (var i = 0; i < 30 && (Nativo.GetAsyncKeyState(Nativo.Ctrl) < 0 || Nativo.GetAsyncKeyState(Nativo.Alt) < 0); i++) await Task.Delay(20);
        var p = System.Windows.Forms.Cursor.Position;
        Abrir(Gatilho.Atalho, new() { X = p.X, Y = p.Y });
    }

    async void Abrir(Gatilho g, Nativo.Ponto p)
    {
        vez.Cancel(); vez = new(); var minha = vez.Token;
        try
        {
            // Dá tempo ao programa de fechar a seleção; no duplo clique, espera um possível terceiro.
            await Task.Delay(g == Gatilho.DuploClique ? 220 : 90, minha);
            var (pid, nome) = Leitor.ProgramaDaFrente();
            if (pid == Environment.ProcessId) return;
            UltimoPrograma = nome;
            if (g != Gatilho.Atalho && aj.ProgramasExcluidos.Contains(nome)) return;
            var l = await Leitor.Ler(nome, g != Gatilho.CliqueLongo);
            if (l is null || minha.IsCancellationRequested) return;
            var vazio = string.IsNullOrWhiteSpace(l.Texto);
            if (vazio && g is not (Gatilho.CliqueLongo or Gatilho.Atalho)) return;
            // Uma letra solta quase sempre é escorregão do mouse.
            if (!vazio && l.Texto.Trim().Length < 2 && g != Gatilho.Atalho) return;
            selecao = vazio ? l with { Texto = "" } : l;
            var botoes = Acoes().ToList();
            if (botoes.Count == 0) return;
            barra.Mostrar(botoes, l.Area is { IsEmpty: false } a ? a : new Rect(p.X, p.Y - 8, 2, 18));
            OuvirTeclado();
        }
        catch (OperationCanceledException) { }
    }

    IEnumerable<Botao> Acoes()
    {
        var t = selecao.Texto; var vazio = t.Length == 0;
        var regras = Ajustes.LerRegras();
        var tipo = Detector.Reconhecer(t, regras);
        // Senha não é buscada, traduzida nem copiada pela barra: a saída é o cofre.
        var segredo = !vazio && Segredos.Contem(t);
        if (segredo) yield return new("Guardar no cofre", "\uE72E", GuardarNoCofre, true, Barra.Laranja);
        if (tipo == Tipo.ViolaRegra)
        {
            var v = Regras.Violacoes(t, regras);
            yield return new(v.Count == 1 ? "1 regra" : $"{v.Count} regras", "\uE7BA",
                () => Avisar(string.Join("\n", v.Select(x => $"“{x.Trecho}”: {x.Regra.Nome}. {x.Regra.Motivo}")), 9), true, Barra.Laranja);
        }
        if (!vazio && !segredo)
        {
            yield return new("Buscar", "\uE721", () => AbrirEndereco(Enderecos.Montar(t, "https://www.google.com/search?q=***")));
            if (Enderecos.Links(t) is { Count: > 0 } links) yield return new("Abrir link", "\uE71B", () => { Sumir(); foreach (var u in links) Navegar(u); });
            if (t.Length <= 4_000) yield return new("Traduzir", "\uF2B7", () => AbrirEndereco(Enderecos.Montar(t, "https://translate.google.com/?sl=auto&tl=pt&op=translate&text=***")));
            if (aj.IAs.Any()) yield return new("Mandar para uma IA", "\uE724", EscolherIA);
            if (selecao.Editavel) yield return new("Recortar", null, () => { Sumir(); Nativo.CtrlMais(Nativo.X); });
            yield return new("Copiar", null, Copiar);
        }
        if (selecao.Editavel)
        {
            if (Transferencia.TemTexto) yield return new("Colar", null, () => { Sumir(); Nativo.CtrlMais(Nativo.V); });
            if (Cofre.Nomes() is { Count: > 0 } nomes) yield return new("Colar do cofre", "\uE8D7", () => barra.Mostrar([Voltar, .. nomes.Take(8).Select(n => new Botao(n, null, () => ColarDoCofre(n)))]));
        }
    }

    Botao Voltar => new("Voltar", "\uE72B", () => barra.Mostrar(Acoes()));

    void EscolherIA()
    {
        var ias = aj.IAs.ToList();
        // Com uma só IA ligada, não há o que escolher.
        if (ias.Count == 1) { Mandar(ias[0]); return; }
        barra.Mostrar([Voltar, .. ias.Select(a => new Botao(a.Titulo, null, () => Mandar(a)))]);
    }

    /// <summary>O texto só sai do computador aqui, no clique. Quem aperta Enter é a pessoa.</summary>
    async void Mandar(Assistente a)
    {
        var t = Segredos.Mascarar(selecao.Texto);
        Sumir();
        if (a.Link(t) is { } u) { Navegar(u); return; }
        var copiou = await Transferencia.Gravar(t);
        Navegar(a.Site);
        await Task.Delay(1200);
        Avisar(copiou ? $"Copiado. Cole no {a.Titulo} com Ctrl+V" : "Não consegui copiar. Tente de novo.", 5);
    }

    async void Copiar()
    {
        var ok = await Transferencia.Gravar(selecao.Texto);
        Avisar(ok ? "Copiado" : "Outro programa está usando a área de transferência", 1);
    }

    void GuardarNoCofre()
    {
        var valor = selecao.Texto.Trim();
        Sumir();
        new JanelaDeNome(n => Cofre.Guardar(n, valor)).Show();
    }

    async void ColarDoCofre(string nome)
    {
        Sumir();
        if (Cofre.Ler(nome) is { } v) await Transferencia.Colar(v);
    }

    async void Avisar(string t, double segundos)
    {
        vez.Cancel(); vez = new(); var minha = vez.Token;
        barra.Avisar(t); OuvirTeclado();
        try { await Task.Delay(TimeSpan.FromSeconds(segundos), minha); Sumir(); } catch (OperationCanceledException) { }
    }

    void AbrirEndereco(string u) { Sumir(); Navegar(u); }

    static void Navegar(string u)
    {
        try { Process.Start(new ProcessStartInfo(u) { UseShellExecute = true })?.Dispose(); }
        // Sem navegador padrão, por exemplo.
        catch (System.ComponentModel.Win32Exception e) { MessageBox.Show(e.Message, "Barrinha"); }
    }
}

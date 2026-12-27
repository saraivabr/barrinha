using System.Runtime.InteropServices;
using System.Runtime.InteropServices.ComTypes;

namespace Barrinha.App;

/// <summary>As chamadas diretas ao Windows, todas num lugar só.</summary>
static class Nativo
{
    /// <summary>Marca as teclas simuladas, para a Barrinha não reagir a si mesma.</summary>
    public static readonly IntPtr Marca = 0x42415252;

    [StructLayout(LayoutKind.Sequential)] public struct Ponto { public int X, Y; }
    [StructLayout(LayoutKind.Sequential)] public struct Retangulo { public int Esq, Topo, Dir, Base; }
    [StructLayout(LayoutKind.Sequential)] public struct Mouse { public Ponto Pt; public uint Dados, Marcas, Hora; public IntPtr Extra; }
    [StructLayout(LayoutKind.Sequential)] public struct Teclado { public uint Vk, Scan, Marcas, Hora; public IntPtr Extra; }
    [StructLayout(LayoutKind.Sequential)] public struct Monitor { public int Tam; public Retangulo Tudo, Util; public uint Marcas; }

    public delegate IntPtr Gancho(int codigo, IntPtr w, IntPtr l);
    [DllImport("user32.dll", SetLastError = true)] public static extern IntPtr SetWindowsHookEx(int id, Gancho f, IntPtr mod, uint thread);
    [DllImport("user32.dll")] public static extern bool UnhookWindowsHookEx(IntPtr h);
    [DllImport("user32.dll")] public static extern IntPtr CallNextHookEx(IntPtr h, int codigo, IntPtr w, IntPtr l);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr GetModuleHandle(string? nome);

    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr j, out uint pid);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr j, out Retangulo r);
    [DllImport("user32.dll")] public static extern short GetAsyncKeyState(int vk);
    [DllImport("user32.dll")] public static extern uint GetDoubleClickTime();
    [DllImport("user32.dll")] public static extern uint GetClipboardSequenceNumber();
    [DllImport("user32.dll")] public static extern bool RegisterHotKey(IntPtr j, int id, uint mods, uint vk);
    [DllImport("user32.dll")] public static extern bool UnregisterHotKey(IntPtr j, int id);
    [DllImport("user32.dll", EntryPoint = "GetWindowLongPtrW")] public static extern IntPtr LerEstilo(IntPtr j, int i);
    [DllImport("user32.dll", EntryPoint = "SetWindowLongPtrW")] public static extern IntPtr MudarEstilo(IntPtr j, int i, IntPtr v);
    [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr j, IntPtr depois, int x, int y, int l, int a, uint marcas);
    [DllImport("user32.dll")] public static extern IntPtr MonitorFromPoint(Ponto p, uint marcas);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern bool GetMonitorInfo(IntPtr m, ref Monitor i);

    [StructLayout(LayoutKind.Sequential)] struct EntradaTecla { public ushort Vk, Scan; public uint Marcas, Hora; public IntPtr Extra; }
    [StructLayout(LayoutKind.Explicit, Size = 40)] struct Entrada { [FieldOffset(0)] public uint Tipo; [FieldOffset(8)] public EntradaTecla Tecla; }
    [DllImport("user32.dll", SetLastError = true)] static extern uint SendInput(uint n, Entrada[] e, int tam);

    public const int Ctrl = 0x11, Shift = 0x10, Alt = 0x12, C = 0x43, X = 0x58, V = 0x56;

    /// <summary>Ctrl + tecla. Solta antes o que a pessoa ainda estiver segurando, senão Ctrl+C viraria Ctrl+Alt+C.</summary>
    public static void CtrlMais(int vk)
    {
        var e = new List<Entrada>();
        void Tecla(int k, bool sobe) => e.Add(new() { Tipo = 1, Tecla = new() { Vk = (ushort)k, Marcas = sobe ? 2u : 0, Extra = Marca } });
        foreach (var m in new[] { Shift, Alt }) if (GetAsyncKeyState(m) < 0) Tecla(m, true);
        Tecla(Ctrl, false); Tecla(vk, false); Tecla(vk, true); Tecla(Ctrl, true);
        SendInput((uint)e.Count, [.. e], Marshal.SizeOf<Entrada>());
    }

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct Credencial
    {
        public uint Marcas, Tipo; public string Alvo; public string? Nota; public FILETIME Escrita;
        public uint Tamanho; public IntPtr Valor; public uint Persistencia, NumAtributos; public IntPtr Atributos;
        public string? Apelido; public string? Usuario;
    }
    [DllImport("advapi32.dll", EntryPoint = "CredWriteW", CharSet = CharSet.Unicode, SetLastError = true)] public static extern bool CredWrite(ref Credencial c, uint marcas);
    [DllImport("advapi32.dll", EntryPoint = "CredReadW", CharSet = CharSet.Unicode, SetLastError = true)] public static extern bool CredRead(string alvo, uint tipo, uint marcas, out IntPtr c);
    [DllImport("advapi32.dll", EntryPoint = "CredEnumerateW", CharSet = CharSet.Unicode, SetLastError = true)] public static extern bool CredEnumerate(string filtro, uint marcas, out uint n, out IntPtr lista);
    [DllImport("advapi32.dll")] public static extern void CredFree(IntPtr p);
}

using System.ComponentModel;
using System.Runtime.InteropServices;
using System.Text;

namespace Barrinha.App;

/// <summary>Senhas no Gerenciador de Credenciais do Windows. A lista mostra só os nomes; o valor sai apenas ao colar.</summary>
static class Cofre
{
    const string Prefixo = "Barrinha/";

    public static IReadOnlyList<string> Nomes()
    {
        if (!Nativo.CredEnumerate(Prefixo + "*", 0, out var n, out var lista)) return [];
        try
        {
            return Enumerable.Range(0, (int)n)
                .Select(i => Marshal.PtrToStructure<Nativo.Credencial>(Marshal.ReadIntPtr(lista, i * IntPtr.Size)).Alvo[Prefixo.Length..])
                .Order().ToList();
        }
        finally { Nativo.CredFree(lista); }
    }

    public static void Guardar(string nome, string valor)
    {
        if (Nomes().Contains(nome, StringComparer.OrdinalIgnoreCase)) throw new InvalidOperationException($"Já existe “{nome}”. Escolha outro nome.");
        var b = Encoding.Unicode.GetBytes(valor);
        if (b.Length > 2560) throw new InvalidOperationException("É longo demais para o cofre do Windows.");
        var p = Marshal.AllocHGlobal(b.Length);
        try
        {
            Marshal.Copy(b, 0, p, b.Length);
            // Tipo 1: genérica. Persistência 2: só neste computador.
            var c = new Nativo.Credencial { Tipo = 1, Alvo = Prefixo + nome, Valor = p, Tamanho = (uint)b.Length, Persistencia = 2, Usuario = nome };
            if (!Nativo.CredWrite(ref c, 0)) throw new Win32Exception();
        }
        finally { Marshal.Copy(new byte[b.Length], 0, p, b.Length); Marshal.FreeHGlobal(p); }
    }

    public static string? Ler(string nome)
    {
        if (!Nativo.CredRead(Prefixo + nome, 1, 0, out var p)) return null;
        try { var c = Marshal.PtrToStructure<Nativo.Credencial>(p); return Marshal.PtrToStringUni(c.Valor, (int)c.Tamanho / 2); }
        finally { Nativo.CredFree(p); }
    }
}

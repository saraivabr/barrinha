using System.IO;
using System.Runtime.InteropServices;
using System.Windows;

namespace Barrinha.App;

/// <summary>Usa a área de transferência e devolve o que estava lá. Só pode ser chamada na linha da interface.</summary>
static class Transferencia
{
    static readonly string[] Conhecidos = [DataFormats.UnicodeText, DataFormats.Html, DataFormats.Rtf, DataFormats.FileDrop, DataFormats.Bitmap];

    public static bool TemTexto { get { try { return Clipboard.ContainsText(); } catch (COMException) { return false; } } }

    /// <summary>null: há algo ali que não saberíamos devolver.</summary>
    static DataObject? Guardar()
    {
        try
        {
            var d = Clipboard.GetDataObject(); var copia = new DataObject();
            if (d is null || d.GetFormats(false).Length == 0) return copia;
            var achou = false;
            foreach (var f in Conhecidos)
                if (d.GetDataPresent(f) && d.GetData(f) is { } v) { copia.SetData(f, v); achou = true; }
            return achou ? copia : null;
        }
        catch (Exception e) when (e is ExternalException or OutOfMemoryException) { return null; }
    }

    static async Task<bool> Por(DataObject d, bool escondido)
    {
        if (escondido)
        {
            // Pede ao histórico do Windows (Win+V) e à nuvem que ignorem.
            foreach (var f in new[] { "ExcludeClipboardContentFromMonitorProcessing", "CanIncludeInClipboardHistory", "CanUploadToCloudClipboard" })
                d.SetData(f, new MemoryStream(new byte[4]));
        }
        // Outro programa pode estar com a área aberta por um instante.
        for (var i = 0; i < 8; i++)
        {
            try { if (d.GetFormats().All(f => f.Contains("Clipboard"))) Clipboard.Clear(); else Clipboard.SetDataObject(d, true); return true; }
            catch (ExternalException) { await Task.Delay(40); }
        }
        return false;
    }

    public static Task<bool> Gravar(string t) => Por(new DataObject(DataFormats.UnicodeText, t), false);

    /// <summary>Copia a seleção com Ctrl+C e devolve o que estava copiado antes.</summary>
    public static async Task<string?> CopiarSelecao()
    {
        if (Guardar() is not { } antes) return null;
        var contador = Nativo.GetClipboardSequenceNumber();
        Nativo.CtrlMais(Nativo.C);
        for (var i = 0; i < 20; i++)
        {
            await Task.Delay(20);
            if (Nativo.GetClipboardSequenceNumber() == contador) continue;
            await Task.Delay(30);
            string? t = null;
            try { t = Clipboard.ContainsText() ? Clipboard.GetText() : null; } catch (ExternalException) { }
            await Por(antes, true);
            return t;
        }
        return null;
    }

    /// <summary>Cola por cima da seleção, para o Ctrl+Z do programa continuar funcionando.</summary>
    public static async Task Colar(string t)
    {
        var antes = Guardar();
        if (!await Por(new DataObject(DataFormats.UnicodeText, t), true)) return;
        var meu = Nativo.GetClipboardSequenceNumber();
        Nativo.CtrlMais(Nativo.V);
        await Task.Delay(600);
        // Uma senha não pode ficar copiada: sem o que devolver, a área fica vazia.
        if (Nativo.GetClipboardSequenceNumber() == meu) await Por(antes ?? new DataObject(), true);
    }
}

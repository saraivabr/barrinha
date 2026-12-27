using System.Text.RegularExpressions;

namespace Barrinha.Nucleo;

public enum Tipo { Segredo, ViolaRegra, Telefone, Perfil, Erro, Comando, Promessa, Prosa, Curto }

/// <summary>O que a seleção é. Mesma lógica de Detector.swift; os casos em casos/reconhecer.json valem para os dois.</summary>
public static class Detector
{
    internal static bool Casa(string padrao, string t, bool ignoraCaixa = true)
    {
        // Regra escrita à mão pode ser lenta; texto grande nunca trava a barra.
        try { return Regex.IsMatch(t, padrao, (ignoraCaixa ? RegexOptions.IgnoreCase : 0) | RegexOptions.CultureInvariant, TimeSpan.FromMilliseconds(250)); }
        catch (RegexMatchTimeoutException) { return false; }
    }

    /// <summary>A ordem importa: segredo vem sempre primeiro.</summary>
    public static Tipo Reconhecer(string texto, IReadOnlyList<Regra>? regras = null)
    {
        var t = texto.Trim();
        if (Segredos.Contem(t)) return Tipo.Segredo;
        if (Regras.Violacoes(t, regras ?? []).Count > 0) return Tipo.ViolaRegra;
        if (Telefone(t) != null) return Tipo.Telefone;
        if (Casa(@"^@[A-Za-z0-9_][A-Za-z0-9_.]{1,29}$", t)) return Tipo.Perfil;
        if (Casa(@"(\b\w*(Error|Exception)\b:|^error:|\bfatal:|traceback \(most recent|command not found|permission denied|exit code [1-9]|ECONNREFUSED|ENOENT|npm ERR!)", t)) return Tipo.Erro;
        if (PareceComando(t)) return Tipo.Comando;
        if (Promessa(t)) return Tipo.Promessa;
        return t.Length >= 25 ? Tipo.Prosa : Tipo.Curto;
    }

    /// <summary>Só celular ou fixo brasileiro com DDD. Devolve com o 55 na frente.</summary>
    public static string? Telefone(string t)
    {
        if (!Casa(@"^[+()\d\s.\-]{10,22}$", t) || Casa(@"\d{4}-\d{2}-\d{2}", t) || Casa(@"^\d{3}\.\d{3}\.\d{3}-\d{2}$", t)) return null;
        var d = string.Concat(t.Where(char.IsAsciiDigit));
        if (d.StartsWith("55") && d.Length >= 12) d = d[2..];
        // Celular tem 11 dígitos com 9 depois do DDD; sem isso, CPF viraria telefone.
        var ok = (d.Length == 11 && d[2] == '9') || (d.Length == 10 && "2345".Contains(d[2]));
        return ok && d[0] != '0' && d[1] != '0' ? "55" + d : null;
    }

    static bool PareceComando(string t)
    {
        if (t.Length >= 2000) return false;
        if (t.StartsWith("$ ")) return true;
        return Casa(@"^(sudo|git|npm|npx|pnpm|yarn|brew|docker|ssh|scp|rsync|curl|wget|rm|mv|cp|chmod|chown|kill|pkill|python3?|pip3?|node|swift|aws|gh|openclaw|systemctl|launchctl|defaults|ffmpeg|cd|mkdir|cat|ls|find|grep|sed)\s+[\-./~\w""'$]", t, false)
            && !Casa(@"[.!?]\s+[A-ZÀ-Ú]", t, false);
    }

    static bool Promessa(string t) => t.Length < 600
        && Casa(@"\b(te|lhe|vou|vamos|já|ja)\s+(mando|envio|ligo|passo|entrego|respondo|aviso|retorno|mandar|enviar|ligar|passar|entregar|responder|avisar|retornar|fazer)\b|\b(mando|envio|entrego|retorno)\b", t)
        && Casa(@"\b(hoje|amanhã|amanha|segunda|terça|terca|quarta|quinta|sexta|sábado|sabado|domingo|semana que vem|mês que vem|até|ate|dia \d{1,2}|\d{1,2}/\d{1,2}|\d{1,2}h)\b", t);
}

public static class Segredos
{
    // Formatos conhecidos + "senha: xxx". Falso positivo só mascara; falso negativo vaza.
    static readonly string[] Padroes =
    [
        @"-----BEGIN [A-Z ]*PRIVATE KEY-----[\s\S]*?(-----END [A-Z ]*PRIVATE KEY-----|$)",
        @"\bsk[-_][A-Za-z0-9_\-]{16,}",
        @"\b(ghp|gho|ghs|ghu|github_pat|glpat|xox[abpros]|pk_live|rk_live|whsec)[-_][A-Za-z0-9_\-]{12,}",
        @"\b(AKIA|ASIA)[A-Z0-9]{16}\b", @"\bAIza[A-Za-z0-9_\-]{30,}", @"\bEAA[A-Za-z0-9]{30,}",
        @"\beyJ[A-Za-z0-9_\-]{10,}\.[A-Za-z0-9_\-]{10,}\.[A-Za-z0-9_\-]*",
        @"(?i)(?<=://)[^\s:/@]+:[^\s@]+(?=@)",
        @"(?i)\b(senha|password|passwd|secret|token|api[_\- ]?key|chave)\b[""']?\s*[:=]\s*[""']?[^\s""']{6,}",
    ];

    public static bool Contem(string t)
    {
        if (Padroes.Any(p => Regex.IsMatch(t, p, RegexOptions.CultureInvariant))) return true;
        // Sequência única, longa e variada: cara de chave, não de palavra, caminho ou link.
        return t.Length is >= 20 and <= 200 && Regex.IsMatch(t, @"^[A-Za-z0-9_\-+=]+$")
            && t.Any(char.IsUpper) && t.Any(char.IsLower) && t.Count(char.IsDigit) >= 3;
    }

    public static string Mascarar(string t)
    {
        var s = Padroes.Aggregate(t, (a, p) => Regex.Replace(a, p, "[segredo oculto]", RegexOptions.CultureInvariant));
        return Contem(s) && !s.Contains(' ') ? "[segredo oculto]" : s;
    }
}

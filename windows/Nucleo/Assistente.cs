using System.Text.RegularExpressions;

namespace Barrinha.Nucleo;

/// <summary>As IAs que recebem a seleção no navegador, pela conta em que a pessoa já entrou.</summary>
public record Assistente(string Id, string Titulo, string Site, string? Modelo)
{
    /// <summary>Já codificado: acima disso, navegadores e sites começam a recusar o endereço.</summary>
    const int Limite = 6_000;

    public static readonly IReadOnlyList<Assistente> Todos =
    [
        new("chatgpt", "ChatGPT", "https://chatgpt.com/", "https://chatgpt.com/?q=***"),
        new("claude", "Claude", "https://claude.ai/new", "https://claude.ai/new?q=***"),
        new("muse", "Muse", "https://muse.ai/", null),
    ];

    /// <summary>null: o texto não cabe ou a IA não aceita por link; abre o site e a pessoa cola.</summary>
    public string? Link(string texto) => Modelo is null ? null : Enderecos.Montar(texto, Modelo) is { Length: <= Limite } u ? u : null;
}

public static class Enderecos
{
    /// <summary>`modelo` usa *** no lugar do texto. EscapeDataString cobre também o "+", que os sites leem como espaço.</summary>
    public static string Montar(string texto, string modelo) => modelo.Replace("***", Uri.EscapeDataString(texto.Trim()));

    /// <summary>Só web e e-mail. Outros esquemas (file:, javascript:, apps) ficam de fora de propósito.</summary>
    public static IReadOnlyList<string> Links(string texto) =>
        Regex.Matches(texto, @"\b(https?://|mailto:)[^\s<>""']+", RegexOptions.IgnoreCase)
            .Select(m => m.Value.TrimEnd('.', ',', ';', ':', '!', '?', ')', ']'))
            .Where(u => Uri.TryCreate(u, UriKind.Absolute, out _)).Distinct().Take(10).ToList();
}

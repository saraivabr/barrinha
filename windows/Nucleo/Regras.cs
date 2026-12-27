using System.Globalization;
using System.Text.Json;
using System.Text.RegularExpressions;

namespace Barrinha.Nucleo;

/// <summary>Uma regra do dono, no mesmo regras.json do Mac.</summary>
public record Regra(string Nome, string Padrao, string Motivo, string? Contexto = null, string? Exceto = null, double? Minimo = null);

public record Violacao(Regra Regra, string Trecho);

public static class Regras
{
    static readonly JsonSerializerOptions Opcoes = new() { PropertyNameCaseInsensitive = true };

    public static IReadOnlyList<Regra> Ler(string json) => JsonSerializer.Deserialize<List<Regra>>(json, Opcoes) ?? [];

    public static IReadOnlyList<Violacao> Violacoes(string texto, IReadOnlyList<Regra> regras)
    {
        var r = new List<Violacao>();
        foreach (var x in regras)
        {
            try
            {
                if (string.IsNullOrEmpty(x.Padrao)) continue;
                if (x.Contexto != null && !Detector.Casa(x.Contexto, texto)) continue;
                if (x.Exceto != null && Detector.Casa(x.Exceto, texto)) continue;
                foreach (Match m in Regex.Matches(texto, x.Padrao, RegexOptions.IgnoreCase | RegexOptions.CultureInvariant, TimeSpan.FromMilliseconds(250)))
                {
                    if (x.Minimo is { } min && (m.Groups.Count < 2 || Valor(m.Groups[1].Value) is not { } v || v >= min)) continue;
                    r.Add(new(x, m.Value.Trim()));
                }
            }
            // Regra mal escrita ou lenta demais não derruba as outras.
            catch (Exception e) when (e is ArgumentException or RegexMatchTimeoutException) { }
        }
        return r;
    }

    /// <summary>"1.997,50" vira 1997.5.</summary>
    static double? Valor(string s) =>
        double.TryParse(s.Trim('.', ',').Replace(".", "").Replace(',', '.'), NumberStyles.Float, CultureInfo.InvariantCulture, out var v) ? v : null;
}

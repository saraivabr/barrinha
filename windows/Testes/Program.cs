using System.Text.Json;
using Barrinha.Nucleo;

// Sem biblioteca de teste, para o projeto continuar sem dependências. Roda também no Mac e no Linux.
int total = 0, falhas = 0;
void Igual<T>(T obtido, T esperado, string caso)
{
    total++;
    if (EqualityComparer<T>.Default.Equals(obtido, esperado)) return;
    falhas++; Console.WriteLine($"FALHOU {caso}\n  esperado: {esperado}\n  obtido:   {obtido}");
}
string Arquivo(string n) => File.ReadAllText(Path.Combine(AppContext.BaseDirectory, n));

foreach (var c in JsonDocument.Parse(Arquivo("reconhecer.json")).RootElement.EnumerateArray())
{
    var texto = c.GetProperty("texto").GetString()!;
    Igual(Detector.Reconhecer(texto).ToString().ToLowerInvariant(), c.GetProperty("tipo").GetString(), texto);
}

var regras = Regras.Ler(Arquivo("regras.json"));
int Quantas(string t) => Regras.Violacoes(t, regras).Count;
Igual(regras.Count, 3, "lê o regras.json do Mac");
Igual(Quantas("A consultoria sai por R$ 197"), 1, "valor abaixo do mínimo");
Igual(Quantas("Consultoria por R$ 1.997,00"), 0, "valor acima do mínimo");
Igual(Quantas("Consultoria para ONG por R$ 100"), 0, "exceção");
Igual(Quantas("Só hoje: 40% de desconto"), 1, "desconto alto");
Igual(Regras.Violacoes("x", [new("quebrada", "(", "")]).Count, 0, "regra mal escrita não derruba");

var chave = "sk-" + string.Concat(Enumerable.Repeat("aB3d", 8));
foreach (var t in new[] { chave, $"use {chave} agora", "senha: abc12345", "AKIA" + "ABCDEFGHIJKLMNOP" })
{
    Igual(Detector.Reconhecer(t), Tipo.Segredo, t);
    var m = Segredos.Mascarar(t);
    Igual(m.Contains(chave) || m.Contains("abc12345") || m.Contains("ABCDEFGHIJKLMNOP"), false, "mascarado: " + t);
}

const string dificil = "2+2 é \"quatro\"? & #fim\nsegunda linha 🙂";
foreach (var a in Assistente.Todos.Where(a => a.Modelo != null))
{
    var u = a.Link(dificil)!;
    // Lê como um site lê: "+" sem codificar viraria espaço.
    Igual(Uri.UnescapeDataString(u[(u.IndexOf("q=") + 2)..].Replace('+', ' ')), dificil, a.Titulo + " recebe o texto inteiro");
    Igual(a.Link(new string('a', 7_000)), null, a.Titulo + " não corta texto longo");
}
Igual(Assistente.Todos[2].Link("oi"), null, "Muse não tem link");
Igual(string.Join("|", Enderecos.Links("veja https://a.com. e file:///c:/x javascript:alert(1) https://a.com")), "https://a.com", "links");

Console.WriteLine($"{total} conferências, {falhas} falhas");
return falhas == 0 ? 0 : 1;

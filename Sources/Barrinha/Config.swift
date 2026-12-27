import BarrinhaCore
import Foundation

/// Tudo o que é pessoal mora em `config.json`, na pasta do app, nunca no código.
/// Nenhum campo é obrigatório: o que faltar só desliga a parte que depende dele.
struct Config: Decodable {
    struct Agente: Decodable {
        /// Aparece na barra e no painel.
        var nome: String
        /// Executável que recebe o pedido pela entrada padrão. Sair com 0 quer dizer "recebido".
        var programa: String
        var resposta: String?
    }
    struct Voz: Decodable { var id: String; var chave: String; var modelo: String? }

    /// Como você quer ser chamado nos pedidos ao agente.
    var nome: String?
    var agente: Agente?
    var voz: Voz?
    /// Para quem são os seus vídeos; orienta o Vira Reel.
    var publico: String?
    /// Pastas com roteiros e legendas (Já falei disso?).
    var conteudo: [String]?
    /// Pastas com notas em Markdown (Raio-X e Máquina do tempo).
    var notas: [String]?
    /// Pastas com resumos do que passou na tela, com a data no começo do nome.
    var telas: [String]?
    var modelo: String?

    /// Lida uma vez, na abertura do app.
    static let atual: Config = {
        // Imagens exportadas são públicas: saem sem nada da configuração pessoal.
        if CommandLine.arguments.contains("--exportar") { return Config() }
        guard let d = try? Data(contentsOf: Pasta.app.appendingPathComponent("config.json")) else { return Config() }
        do { return try JSONDecoder().decode(Config.self, from: d) } catch { NSLog("Barrinha: config.json inválido: \(error)"); return Config() }
    }()
    static func caminho(_ p: String) -> URL { URL(fileURLWithPath: (p as NSString).expandingTildeInPath) }
    var nomeDoAgente: String { agente?.nome ?? L("agente", "my agent") }
}

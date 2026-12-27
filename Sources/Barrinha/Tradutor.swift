import BarrinhaCore
import Foundation
import NaturalLanguage
import Translation

enum Tradutor {
    enum Falha: Error { case semIdioma }

    /// Tradução feita no próprio Mac; o texto não sai do computador.
    static func traduzir(_ texto: String, para destino: String) async throws -> String {
        let r = NLLanguageRecognizer()
        r.processString(texto)
        guard let origem = r.dominantLanguage?.rawValue else { throw Falha.semIdioma }
        // Já está no idioma de destino? Vai para o inglês; de inglês, para o português ou, no app em inglês, para o espanhol.
        let alvo = origem.hasPrefix(destino) ? (destino == "en" ? L("pt", "es") : "en") : destino
        guard #available(macOS 26.0, *) else { throw Falha.semIdioma }
        let de = Locale.Language(identifier: origem), para = Locale.Language(identifier: alvo)
        guard await LanguageAvailability().status(from: de, to: para) == .installed else { throw Falha.semIdioma }
        return try await TranslationSession(installedSource: de, target: para).translate(texto).targetText
    }

    static func urlGoogle(_ texto: String, para destino: String) -> URL? {
        var c = URLComponents(string: "https://translate.google.com/")
        c?.queryItems = [.init(name: "sl", value: "auto"), .init(name: "tl", value: destino),
                         .init(name: "op", value: "translate"), .init(name: "text", value: texto)]
        return c?.url
    }
}

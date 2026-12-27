import Foundation

/// O app fala português ou inglês, conforme o idioma do Mac. Em português ele se chama Barrinha; em inglês, Bluemark.
/// O reconhecimento não depende disto: promessas, senhas e telefones valem nas duas línguas ao mesmo tempo.
public enum Idioma {
    /// Respeita o idioma escolhido só para este app, em Ajustes do Sistema → Idioma e Região → Aplicativos.
    public nonisolated(unsafe) static var portugues = falaPortugues(Locale.preferredLanguages)

    static func falaPortugues(_ preferidos: [String]) -> Bool { preferidos.first?.lowercased().hasPrefix("pt") ?? false }

    public static var nome: String { L("Barrinha", "Bluemark") }
    public static var local: Locale { Locale(identifier: L("pt_BR", "en_US")) }
}

/// O mesmo texto nas duas línguas, lado a lado: quem muda um vê o outro.
public func L(_ pt: String, _ en: String) -> String { Idioma.portugues ? pt : en }

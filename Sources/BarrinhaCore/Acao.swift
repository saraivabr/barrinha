import Foundation

/// Cada botão possível da barra. A ordem dos casos é a ordem padrão.
public enum Acao: String, CaseIterable, Codable, Identifiable {
    case ortografia, buscar, terminal, abrirLink, traduzir, explicar, mandarIA
    case recortar, copiar, colar, mostrarArquivo, dicionario, abrirNoNavegador
    case maiusculas, minusculas, capitalizar, colarSemFormato

    public var id: String { rawValue }

    public var titulo: String {
        switch self {
        case .ortografia: return L("Ortografia", "Spelling")
        case .buscar: return L("Buscar", "Search")
        case .terminal: return L("Rodar no Terminal", "Run in Terminal")
        case .abrirLink: return L("Abrir link", "Open link")
        case .traduzir: return L("Traduzir", "Translate")
        case .explicar: return L("Explicar", "Explain")
        case .mandarIA: return L("Mandar para uma IA", "Send to an AI")
        case .recortar: return L("Recortar", "Cut")
        case .copiar: return L("Copiar", "Copy")
        case .colar: return L("Colar", "Paste")
        case .mostrarArquivo: return L("Mostrar no Finder", "Show in Finder")
        case .dicionario: return L("Dicionário", "Dictionary")
        case .abrirNoNavegador: return L("Abrir no navegador", "Open in browser")
        case .maiusculas: return L("MAIÚSCULAS", "UPPERCASE")
        case .minusculas: return L("minúsculas", "lowercase")
        case .capitalizar: return L("Iniciais Maiúsculas", "Capitalize Words")
        case .colarSemFormato: return L("Colar sem formatação", "Paste without formatting")
        }
    }

    public var simbolo: String {
        switch self {
        case .ortografia: return "textformat.abc.dottedunderline"
        case .buscar: return "magnifyingglass"
        case .terminal: return "terminal"
        case .abrirLink: return "link"
        case .traduzir: return "translate"
        case .explicar: return "questionmark.bubble"
        case .mandarIA: return "arrow.up.message"
        case .recortar: return "scissors"
        case .copiar: return "doc.on.doc"
        case .colar: return "doc.on.clipboard"
        case .mostrarArquivo: return "folder"
        case .dicionario: return "character.book.closed"
        case .abrirNoNavegador: return "globe"
        case .maiusculas: return "textformat.size.larger"
        case .minusculas: return "textformat.size.smaller"
        case .capitalizar: return "textformat"
        case .colarSemFormato: return "clipboard"
        }
    }

    /// Recortar, Copiar e Colar aparecem por escrito; o resto, como ícone.
    public var mostraTexto: Bool { [.recortar, .copiar, .colar].contains(self) }

    /// As 13 primeiras vêm ligadas; as demais ficam disponíveis nos ajustes.
    public static let ligadasPorPadrao: Set<Acao> = [
        .ortografia, .buscar, .terminal, .abrirLink, .traduzir, .explicar, .mandarIA, .recortar,
        .copiar, .colar, .mostrarArquivo, .dicionario, .abrirNoNavegador,
    ]
}

/// O que se sabe sobre a seleção no momento em que a barra pode aparecer.
public struct Selecao: Equatable {
    public enum Gatilho { case arrastar, duploClique, cliqueLongo, atalho }

    public var texto: String
    public var editavel: Bool
    public var appID: String?
    public var gatilho: Gatilho

    public init(texto: String, editavel: Bool, appID: String?, gatilho: Gatilho) {
        self.texto = texto; self.editavel = editavel; self.appID = appID; self.gatilho = gatilho
    }
}

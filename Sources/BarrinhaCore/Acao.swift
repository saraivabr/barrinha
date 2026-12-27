import Foundation

/// Cada botão possível da barra. A ordem dos casos é a ordem padrão.
public enum Acao: String, CaseIterable, Codable, Identifiable {
    case ortografia, buscar, terminal, abrirLink, traduzir, explicar, mandarIA
    case recortar, copiar, colar, mostrarArquivo, dicionario, abrirNoNavegador
    case maiusculas, minusculas, capitalizar, colarSemFormato

    public var id: String { rawValue }

    public var titulo: String {
        switch self {
        case .ortografia: return "Ortografia"
        case .buscar: return "Buscar"
        case .terminal: return "Rodar no Terminal"
        case .abrirLink: return "Abrir link"
        case .traduzir: return "Traduzir"
        case .explicar: return "Explicar"
        case .mandarIA: return "Mandar para uma IA"
        case .recortar: return "Recortar"
        case .copiar: return "Copiar"
        case .colar: return "Colar"
        case .mostrarArquivo: return "Mostrar no Finder"
        case .dicionario: return "Dicionário"
        case .abrirNoNavegador: return "Abrir no navegador"
        case .maiusculas: return "MAIÚSCULAS"
        case .minusculas: return "minúsculas"
        case .capitalizar: return "Iniciais Maiúsculas"
        case .colarSemFormato: return "Colar sem formatação"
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

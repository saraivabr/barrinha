import Foundation

/// As IAs que recebem a seleção direto, pela conta em que a pessoa já entrou. Sem chave e sem servidor.
public enum Assistente: String, CaseIterable, Codable, Identifiable {
    case chatgpt, claude, muse

    public var id: String { rawValue }

    public var titulo: String {
        switch self {
        case .chatgpt: return "ChatGPT"
        case .claude: return "Claude"
        case .muse: return "Muse"
        }
    }

    public var appID: String {
        switch self {
        case .chatgpt: return "com.openai.codex"
        case .claude: return "com.anthropic.claudefordesktop"
        case .muse: return "com.meta.endo"
        }
    }

    /// O Claude corta em 14.336 sem avisar; a folga evita mandar texto pela metade.
    static let limiteDoApp = 14_000
    /// Já codificado: acima disso, navegadores e sites começam a recusar o endereço.
    static let limiteDaWeb = 6_000

    /// Conversa nova no app, já com o texto. nil: o app não aceita por link, ou o texto não cabe.
    public func linkDoApp(_ texto: String) -> URL? {
        guard texto.utf16.count <= Self.limiteDoApp else { return nil }
        switch self {
        case .chatgpt: return Analise.urlBusca(texto, modelo: "codex://threads/new?mode=chat&prompt=***")
        case .claude: return Analise.urlBusca(texto, modelo: "claude://claude.ai/new?surface=chat&q=***")
        case .muse: return nil
        }
    }

    /// Conversa vazia no app, para colar o que não cabe no link. nil: o app abre na conversa em que estava.
    public var conversaNova: URL? {
        switch self {
        case .chatgpt: return URL(string: "codex://threads/new?mode=chat")
        case .claude: return URL(string: "claude://claude.ai/new?surface=chat")
        case .muse: return nil
        }
    }

    /// Para quem não tem o app. nil: abre `site` e o texto é colado.
    public func linkDaWeb(_ texto: String) -> URL? {
        let u: URL?
        switch self {
        case .chatgpt: u = Analise.urlBusca(texto, modelo: "https://chatgpt.com/?q=***")
        case .claude: u = Analise.urlBusca(texto, modelo: "https://claude.ai/new?q=***")
        case .muse: u = nil
        }
        return u.flatMap { $0.absoluteString.utf8.count <= Self.limiteDaWeb ? $0 : nil }
    }

    public var site: URL {
        switch self {
        case .chatgpt: return URL(string: "https://chatgpt.com/")!
        case .claude: return URL(string: "https://claude.ai/new")!
        case .muse: return URL(string: "https://muse.ai/")!
        }
    }

    /// O que a IA recebe quando a pessoa manda uma seleção.
    /// `app` é de onde o texto saiu; `link` é a página, quando o app informa.
    public static func mensagem(_ texto: String, app: String, link: String?) -> String {
        // Só o que foi selecionado: a origem fica no Mac.
        return texto
    }
}

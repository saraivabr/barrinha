import AppKit
import BarrinhaCore
import ServiceManagement

@MainActor
final class Ajustes: ObservableObject {
    static let shared = Ajustes()
    private let d = UserDefaults.standard

    @Published var ativo: Bool { didSet { d.set(ativo, forKey: "ativo") } }
    @Published var ordem: [Acao] { didSet { d.set(ordem.map(\.rawValue), forKey: "ordem") } }
    @Published var ligadas: Set<Acao> { didSet { d.set(ligadas.map(\.rawValue), forKey: "ligadas") } }
    @Published var appsExcluidos: [String] { didSet { d.set(appsExcluidos, forKey: "appsExcluidos") } }
    @Published var busca: String { didSet { d.set(busca, forKey: "busca") } }
    @Published var terminalID: String { didSet { d.set(terminalID, forKey: "terminalID") } }
    @Published var idioma: String { didSet { d.set(idioma, forKey: "idioma") } }
    @Published var assistentes: Set<Assistente> { didSet { d.set(assistentes.map(\.rawValue), forKey: "assistentes") } }
    /// IAs que a pessoa prefere abrir no navegador, mesmo tendo o app.
    @Published var noNavegador: Set<Assistente> { didSet { d.set(noNavegador.map(\.rawValue), forKey: "noNavegador") } }

    static let terminais: [(id: String, nome: String)] = [
        ("com.apple.Terminal", "Terminal"),
        ("com.googlecode.iterm2", "iTerm"), ("com.mitchellh.ghostty", "Ghostty"),
    ]
    static func instalado(_ id: String) -> Bool {
        NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) != nil
    }

    private init() {
        ativo = d.object(forKey: "ativo") as? Bool ?? true
        var o = (d.stringArray(forKey: "ordem") ?? []).compactMap(Acao.init)
        o += Acao.allCases.filter { !o.contains($0) }
        ordem = o
        ligadas = d.stringArray(forKey: "ligadas").map { Set($0.compactMap(Acao.init)) } ?? Acao.ligadasPorPadrao
        appsExcluidos = d.stringArray(forKey: "appsExcluidos") ?? []
        assistentes = d.stringArray(forKey: "assistentes").map { Set($0.compactMap(Assistente.init)) } ?? Set(Assistente.allCases)
        noNavegador = Set((d.stringArray(forKey: "noNavegador") ?? []).compactMap(Assistente.init))
        busca = d.string(forKey: "busca") ?? "https://www.google.com/search?q=***"
        terminalID = d.string(forKey: "terminalID") ?? "com.apple.Terminal"
        idioma = d.string(forKey: "idioma") ?? L("pt", "en")
    }

    var abreNoLogin: Bool {
        get { SMAppService.mainApp.status == .enabled }
        set {
            do { newValue ? try SMAppService.mainApp.register() : try SMAppService.mainApp.unregister() }
            catch { NSLog("Barrinha: início no login falhou: \(error.localizedDescription)") }
            objectWillChange.send()
        }
    }
}

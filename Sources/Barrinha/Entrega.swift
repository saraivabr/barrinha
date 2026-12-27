import AppKit
import ApplicationServices
import BarrinhaCore
import Carbon.HIToolbox

/// Leva a seleção até a IA escolhida e deixa no campo de mensagem. Quem aperta Enter é a pessoa.
@MainActor
enum Entrega {
    enum Resultado { case pronto, faltaColar }

    static func app(_ a: Assistente) -> URL? { NSWorkspace.shared.urlForApplication(withBundleIdentifier: a.appID) }

    /// O app, se existe neste Mac e a pessoa não preferiu o navegador.
    static func destino(_ a: Assistente) -> URL? { Ajustes.shared.noNavegador.contains(a) ? nil : app(a) }

    static func mandar(_ texto: String, para a: Assistente) async -> Resultado {
        let chegou: Bool
        if let app = destino(a) { chegou = await peloApp(texto, a, app) } else { chegou = await peloNavegador(texto, a) }
        if chegou { return .pronto }
        AreaDeTransferencia.gravar(texto)
        return .faltaColar
    }

    private static func peloApp(_ texto: String, _ a: Assistente, _ app: URL) async -> Bool {
        let conf = NSWorkspace.OpenConfiguration()
        let link = a.linkDoApp(texto)
        if let u = link ?? a.conversaNova {
            guard (try? await NSWorkspace.shared.open([u], withApplicationAt: app, configuration: conf)) != nil else { return false }
        } else { _ = try? await NSWorkspace.shared.openApplication(at: app, configuration: conf) }
        return link != nil ? true : await colarNoCampo(de: a.appID, texto) { $0 }
    }

    static func peloNavegador(_ texto: String, _ a: Assistente) async -> Bool {
        // Abre pelo navegador de propósito: sem dizer qual, o Mac pode desviar o link para o app da IA.
        guard let host = a.site.host, let nav = NSWorkspace.shared.urlForApplication(toOpen: URL(string: "https://example.com")!),
              let id = Bundle(url: nav)?.bundleIdentifier else { return false }
        let link = a.linkDaWeb(texto)
        guard (try? await NSWorkspace.shared.open([link ?? a.site], withApplicationAt: nav, configuration: NSWorkspace.OpenConfiguration())) != nil
        else { return false }
        if link != nil { return true }
        // Só procura dentro da página da IA, nunca em outra aba ou na barra de endereço.
        return await colarNoCampo(de: id, texto) { pagina($0, host: host) }
    }

    /// Só cola depois de confirmar que o foco está no campo de mensagem: pode haver um documento aberto ao lado.
    private static func colarNoCampo(de id: String, _ texto: String, em lugar: (AXUIElement) -> AXUIElement?) async -> Bool {
        for _ in 0..<50 {
            try? await Task.sleep(for: .milliseconds(200))
            guard let app = NSWorkspace.shared.frontmostApplication, app.bundleIdentifier == id else { continue }
            let ax = acessivel(app)
            guard let janela = LeitorDeSelecao.elemento(LeitorDeSelecao.attr(ax, kAXFocusedWindowAttribute)),
                  let raiz = lugar(janela), let campo = campoDeMensagem(raiz) else { continue }
            AXUIElementSetAttributeValue(campo, kAXFocusedAttribute as CFString, kCFBooleanTrue)
            try? await Task.sleep(for: .milliseconds(150))
            guard NSWorkspace.shared.frontmostApplication?.bundleIdentifier == id,
                  let foco = LeitorDeSelecao.elemento(LeitorDeSelecao.attr(ax, kAXFocusedUIElementAttribute)),
                  CFEqual(foco, campo) else { continue }
            // Focar não garante que o texto entrou: só vale quando o campo muda.
            let antes = valor(campo)
            return await AreaDeTransferencia.colar(texto) { valor(campo) != antes }
        }
        return false
    }

    /// Apps feitos com tecnologia de navegador só descrevem a página quando alguém pede.
    private static func acessivel(_ app: NSRunningApplication) -> AXUIElement {
        let ax = AXUIElementCreateApplication(app.processIdentifier)
        AXUIElementSetMessagingTimeout(ax, 0.4)
        AXUIElementSetAttributeValue(ax, "AXManualAccessibility" as CFString, kCFBooleanTrue)
        return ax
    }

    private static func procurar(_ raiz: AXUIElement, _ serve: (AXUIElement) -> Bool) -> [AXUIElement] {
        var fila = [raiz], achados: [AXUIElement] = [], i = 0
        while i < fila.count, i < 4_000 {
            let e = fila[i]; i += 1
            if serve(e) { achados.append(e) }
            fila += LeitorDeSelecao.attr(e, kAXChildrenAttribute) as? [AXUIElement] ?? []
        }
        return achados
    }

    private static func pagina(_ janela: AXUIElement, host: String) -> AXUIElement? {
        procurar(janela) {
            guard LeitorDeSelecao.attr($0, kAXRoleAttribute) as? String == "AXWebArea" else { return false }
            return (LeitorDeSelecao.attr($0, kAXURLAttribute) as? URL)?.host == host
        }.first
    }

    /// O campo de mensagem é a área de texto que tem dica ou nome ("Mensagem"); documentos não têm. Em dúvida, nenhum.
    private static func campoDeMensagem(_ raiz: AXUIElement) -> AXUIElement? {
        let c = procurar(raiz) { e in
            LeitorDeSelecao.attr(e, kAXRoleAttribute) as? String == kAXTextAreaRole
                && [kAXPlaceholderValueAttribute, kAXDescriptionAttribute].contains { n in !(LeitorDeSelecao.attr(e, n) as? String ?? "").isEmpty }
        }
        return c.count == 1 ? c[0] : nil
    }

    private static func valor(_ e: AXUIElement) -> String { LeitorDeSelecao.attr(e, kAXValueAttribute) as? String ?? "" }
}

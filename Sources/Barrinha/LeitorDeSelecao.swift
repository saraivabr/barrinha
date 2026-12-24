import AppKit
import ApplicationServices
import BarrinhaCore
import Carbon.HIToolbox

/// Lê a seleção do app da frente: primeiro por acessibilidade, depois simulando ⌘C.
@MainActor
enum LeitorDeSelecao {
    struct Leitura { var texto: String; var editavel: Bool; var area: CGRect? }

    private static func attr(_ e: AXUIElement, _ n: String) -> CFTypeRef? {
        var v: CFTypeRef?
        return AXUIElementCopyAttributeValue(e, n as CFString, &v) == .success ? v : nil
    }
    private static func elemento(_ v: CFTypeRef?) -> AXUIElement? {
        guard let v, CFGetTypeID(v) == AXUIElementGetTypeID() else { return nil }
        return (v as! AXUIElement)
    }

    static func ler(app: NSRunningApplication, permiteCopia: Bool) async -> Leitura? {
        // Campo de senha: nunca lê nem copia.
        if IsSecureEventInputEnabled() { return nil }
        let ax = AXUIElementCreateApplication(app.processIdentifier)
        AXUIElementSetMessagingTimeout(ax, 0.4)

        let foco = elemento(attr(ax, kAXFocusedUIElementAttribute))
        var editavel = false
        if let foco {
            AXUIElementSetMessagingTimeout(foco, 0.4)
            if attr(foco, kAXSubroleAttribute) as? String == kAXSecureTextFieldSubrole { return nil }
            var pode = DarwinBoolean(false)
            AXUIElementIsAttributeSettable(foco, kAXSelectedTextAttribute as CFString, &pode)
            let papel = attr(foco, kAXRoleAttribute) as? String ?? ""
            editavel = pode.boolValue || [kAXTextFieldRole, kAXTextAreaRole, kAXComboBoxRole].contains(papel)
            if let t = attr(foco, kAXSelectedTextAttribute) as? String, !t.isEmpty {
                return Leitura(texto: t, editavel: editavel, area: area(foco))
            }
        }
        guard permiteCopia else { return Leitura(texto: "", editavel: editavel, area: nil) }

        // Sem "Copiar" habilitado no menu não há seleção; evita bipe e cópia indevida.
        if itemDeMenu(ax, tecla: "C") == false { return Leitura(texto: "", editavel: editavel, area: nil) }
        let t = await AreaDeTransferencia.copiarSelecao(pid: app.processIdentifier) ?? ""
        if !editavel { editavel = itemDeMenu(ax, tecla: "X") ?? false }
        return Leitura(texto: t, editavel: editavel, area: nil)
    }

    /// App, título da janela e endereço da página, quando o app informa.
    static func origem(_ app: NSRunningApplication) -> Origem {
        let ax = AXUIElementCreateApplication(app.processIdentifier)
        AXUIElementSetMessagingTimeout(ax, 0.3)
        let j = elemento(attr(ax, kAXFocusedWindowAttribute))
        let doc = j.flatMap { attr($0, kAXDocumentAttribute) as? String }
        return Origem(app: app.localizedName ?? "App", janela: String((j.flatMap { attr($0, kAXTitleAttribute) as? String } ?? "").prefix(120)),
                      link: doc.flatMap { $0.isEmpty ? nil : String($0.prefix(500)) })
    }

    private static func area(_ e: AXUIElement) -> CGRect? {
        guard let faixa = attr(e, kAXSelectedTextRangeAttribute) else { return nil }
        var v: CFTypeRef?
        guard AXUIElementCopyParameterizedAttributeValue(
            e, kAXBoundsForRangeParameterizedAttribute as CFString, faixa, &v) == .success,
              let v, CFGetTypeID(v) == AXValueGetTypeID() else { return nil }
        var r = CGRect.zero
        guard AXValueGetValue(v as! AXValue, .cgRect, &r), r.width > 0, r.height > 0 else { return nil }
        // Acessibilidade conta de cima para baixo; o AppKit, de baixo para cima.
        let topo = NSScreen.screens.first?.frame.maxY ?? 0
        return CGRect(x: r.minX, y: topo - r.maxY, width: r.width, height: r.height)
    }

    /// Procura o item ⌘<tecla> pelo atalho, não pelo nome, então vale em qualquer idioma.
    /// nil = não encontrado.
    private static func itemDeMenu(_ ax: AXUIElement, tecla: String) -> Bool? {
        guard let barra = elemento(attr(ax, kAXMenuBarAttribute)),
              let menus = attr(barra, kAXChildrenAttribute) as? [AXUIElement] else { return nil }
        // Arquivo/Editar ficam no começo; o índice 0 é o menu da maçã.
        for m in menus.dropFirst().prefix(5) {
            guard let sub = (attr(m, kAXChildrenAttribute) as? [AXUIElement])?.first,
                  let itens = attr(sub, kAXChildrenAttribute) as? [AXUIElement] else { continue }
            for i in itens where attr(i, kAXMenuItemCmdCharAttribute) as? String == tecla
                && (attr(i, kAXMenuItemCmdModifiersAttribute) as? Int ?? 0) == 0 {
                return attr(i, kAXEnabledAttribute) as? Bool
            }
        }
        return nil
    }
}

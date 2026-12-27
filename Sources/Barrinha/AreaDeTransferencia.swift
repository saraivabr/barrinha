import AppKit
import Carbon.HIToolbox

@MainActor
enum AreaDeTransferencia {
    private static let pb = NSPasteboard.general
    private static let transitorio = NSPasteboard.PasteboardType("org.nspasteboard.TransientType")

    /// Marca as teclas simuladas, para a Barrinha não reagir a si mesma.
    static let marca: Int64 = 0x42415252

    static var temTexto: Bool { pb.availableType(from: [.string]) != nil }

    static func tecla(_ codigo: Int, flags: CGEventFlags = .maskCommand) {
        let fonte = CGEventSource(stateID: .combinedSessionState)
        for baixo in [true, false] {
            let e = CGEvent(keyboardEventSource: fonte, virtualKey: CGKeyCode(codigo), keyDown: baixo)
            e?.flags = flags
            e?.setIntegerValueField(.eventSourceUserData, value: marca)
            e?.post(tap: .cghidEventTap)
        }
    }

    private static func guardar() -> [[NSPasteboard.PasteboardType: Data]] {
        (pb.pasteboardItems ?? []).map { i in
            Dictionary(uniqueKeysWithValues: i.types.compactMap { t in i.data(forType: t).map { (t, $0) } })
        }
    }

    private static func devolver(_ itens: [[NSPasteboard.PasteboardType: Data]]) {
        pb.clearContents()
        pb.writeObjects(itens.filter { !$0.isEmpty }.map { tipos in
            let i = NSPasteboardItem()
            for (t, d) in tipos { i.setData(d, forType: t) }
            // Pede aos históricos de cópia que ignorem esta devolução.
            i.setData(Data(), forType: transitorio)
            return i
        })
    }

    static func copiarSelecao(pid: pid_t) async -> String? {
        let antes = guardar(), contador = pb.changeCount
        tecla(kVK_ANSI_C)
        for _ in 0..<20 {
            try? await Task.sleep(for: .milliseconds(20))
            guard pb.changeCount != contador else { continue }
            try? await Task.sleep(for: .milliseconds(15))
            let t = pb.string(forType: .string)
            devolver(antes)
            return t
        }
        return nil
    }

    static func gravar(_ t: String) {
        pb.clearContents()
        pb.setString(t, forType: .string)
    }

    /// Troca a seleção por `t` colando, para o "desfazer" do app continuar funcionando.
    static func substituirSelecao(por t: String, sigiloso: Bool = false) {
        let antes = guardar()
        pb.clearContents()
        let i = NSPasteboardItem()
        i.setString(t, forType: .string)
        i.setData(Data(), forType: transitorio)
        // Convenção seguida pelos históricos de cópia para não gravar senhas.
        if sigiloso { i.setData(Data(), forType: .init("org.nspasteboard.ConcealedType")) }
        pb.writeObjects([i])
        let meu = pb.changeCount
        tecla(kVK_ANSI_V)
        Task {
            try? await Task.sleep(for: .milliseconds(500))
            if pb.changeCount == meu { devolver(antes) }
        }
    }

    /// Cola e espera `chegou`. Apps lentos leem a cópia depois da tecla: devolver a anterior antes disso cola o texto errado.
    static func colar(_ t: String, ate chegou: () -> Bool) async -> Bool {
        let antes = guardar()
        pb.clearContents()
        let i = NSPasteboardItem()
        i.setString(t, forType: .string)
        i.setData(Data(), forType: transitorio)
        pb.writeObjects([i])
        let meu = pb.changeCount
        tecla(kVK_ANSI_V)
        var ok = false
        for _ in 0..<30 where !ok {
            try? await Task.sleep(for: .milliseconds(100))
            ok = chegou()
        }
        if pb.changeCount == meu { devolver(antes) }
        return ok
    }
}

import AppKit
import ApplicationServices
import BarrinhaCore
import Carbon.HIToolbox
import SwiftUI

@MainActor
final class Delegado: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let controlador = Controlador()
    private var item: NSStatusItem!
    private var janelaAjustes: NSWindow?
    private var atalho: EventHotKeyRef?
    private var espera: Timer?

    func applicationDidFinishLaunching(_ n: Notification) {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "character.cursor.ibeam", accessibilityDescription: Idioma.nome)
        let m = NSMenu(); m.delegate = self; item.menu = m

        if let i = CommandLine.arguments.firstIndex(of: "--exportar"), CommandLine.arguments.count > i + 1 {
            Exportador.rodar(URL(fileURLWithPath: CommandLine.arguments[i + 1])); exit(0)
        }
        // --amostra: desenha a barra no centro da tela, sem ler nada do Mac.
        if let i = CommandLine.arguments.firstIndex(of: "--amostra") {
            let modo = CommandLine.arguments.dropFirst(i + 1).first ?? "", t = NSScreen.main!.frame
            let area = CGRect(x: t.midX, y: t.minY + 160, width: 2, height: 18)
            if modo == "ajustes" { abrirAjustes(); return }
            // Abre atrás das outras janelas, só para fotografar.
            if modo == "ajustes-ias" || modo == "ajustes-geral" {
                janelaAjustes = NSWindow(contentViewController: NSHostingController(rootView: TelaDeAjustes(aba: modo == "ajustes-ias" ? 2 : 0)))
                janelaAjustes?.orderBack(nil); return
            }
            let texto = CommandLine.arguments.dropFirst(i + 2).first ?? L("Hoje a maioria das empresas ainda usa IA só para escrever texto", "Most companies still use AI only to write text")
            let sel = Selecao(texto: texto, editavel: true, appID: nil, gatilho: .atalho)
            if modo == "ias" { controlador.janela.mostrar(.assistentes(Assistente.allCases), em: area); return }
            // Entrega de verdade, para testar: --amostra mandar-claude "texto" [--web].
            if modo.hasPrefix("mandar-"), let a = Assistente(rawValue: String(modo.dropFirst(7))) {
                Task { print(a.titulo, CommandLine.arguments.contains("--web") ? await Entrega.peloNavegador(texto, a) : await Entrega.mandar(texto, para: a) == .pronto); try? await Task.sleep(for: .seconds(1)); exit(0) }
                return
            }
            if modo == "barra" {
                controlador.janela.modelo.sugestao = Sugestao(Detector.tipo(texto, regras: (try? Pasta.lerRegras()) ?? []))
                controlador.janela.mostrar(.acoes([.buscar, .traduzir, .explicar, .mandarIA, .recortar, .copiar, .colar]), em: area)
            } else { controlador.painel.abrir(sel, Origem(app: "Safari", janela: "Amostra", link: nil), Recurso(rawValue: modo), em: area) }
            return
        }
        registrarAtalho()
        if AXIsProcessTrusted() { controlador.iniciar() } else {
            _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
            abrirAjustes()
            espera = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] t in
                MainActor.assumeIsolated {
                    guard AXIsProcessTrusted() else { return }
                    t.invalidate(); self?.controlador.iniciar()
                }
            }
        }
    }

    private func registrarAtalho() {
        var tipo = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, ctx in
            let d = Unmanaged<Delegado>.fromOpaque(ctx!).takeUnretainedValue()
            MainActor.assumeIsolated { d.controlador.porAtalho() }
            return noErr
        }, 1, &tipo, Unmanaged.passUnretained(self).toOpaque(), nil)
        RegisterEventHotKey(UInt32(kVK_ANSI_P), UInt32(controlKey | optionKey),
                            EventHotKeyID(signature: 0x42415252, id: 1), GetApplicationEventTarget(), 0, &atalho)
    }

    func menuNeedsUpdate(_ m: NSMenu) {
        m.removeAllItems()
        let aj = Ajustes.shared
        func add(_ t: String, _ s: Selector, _ k: String = "", ligado: Bool = false) -> NSMenuItem {
            let i = m.addItem(withTitle: t, action: s, keyEquivalent: k)
            i.target = self; i.state = ligado ? .on : .off; return i
        }
        _ = add(L("Ativada", "On"), #selector(alternar), ligado: aj.ativo)
        if let app = NSWorkspace.shared.frontmostApplication, let id = app.bundleIdentifier {
            let i = add(L("Não aparecer em \(app.localizedName ?? id)", "Hide in \(app.localizedName ?? id)"), #selector(excluir(_:)),
                        ligado: aj.appsExcluidos.contains(id))
            i.representedObject = id
        }
        m.addItem(.separator())
        _ = add(L("Ajustes…", "Settings…"), #selector(abrirAjustes), ",")
        _ = add(L("Sair da Barrinha", "Quit Bluemark"), #selector(sair), "q")
    }

    @objc private func alternar() { Ajustes.shared.ativo.toggle() }
    @objc private func excluir(_ i: NSMenuItem) {
        guard let id = i.representedObject as? String else { return }
        let aj = Ajustes.shared
        if aj.appsExcluidos.contains(id) { aj.appsExcluidos.removeAll { $0 == id } } else { aj.appsExcluidos.append(id) }
    }
    @objc private func sair() { NSApp.terminate(nil) }
    @objc private func abrirAjustes() {
        if janelaAjustes == nil {
            let j = NSWindow(contentViewController: NSHostingController(rootView: TelaDeAjustes()))
            j.title = L("Ajustes da Barrinha", "Bluemark Settings")
            j.styleMask = [.titled, .closable]
            j.isReleasedWhenClosed = false
            j.center()
            janelaAjustes = j
        }
        NSApp.activate(ignoringOtherApps: true)
        janelaAjustes?.makeKeyAndOrderFront(nil)
    }
}

MainActor.assumeIsolated {
    let d = Delegado()
    NSApplication.shared.delegate = d
    NSApplication.shared.setActivationPolicy(.accessory)
    withExtendedLifetime(d) { NSApplication.shared.run() }
}

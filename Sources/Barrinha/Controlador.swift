import AppKit
import BarrinhaCore
import Carbon.HIToolbox

/// Observa o mouse, decide quando mostrar a barra e executa as ações.
@MainActor
final class Controlador {
    let janela = JanelaDaBarra()
    let painel = JanelaDoPainel()
    private let aj = Ajustes.shared
    private var monitores: [Any] = []
    private var tarefa: Task<Void, Never>?
    private var selecao = Selecao(texto: "", editavel: false, appID: nil, gatilho: .atalho)
    private var origem = Origem(app: "", janela: "", link: nil)
    private var inicio = CGPoint.zero
    private var inicioTempo: TimeInterval = 0

    init() {
        let m = janela.modelo
        m.tocar = { [weak self] in self?.executar($0) }
        m.escolher = { [weak self] t in self?.janela.esconder(); AreaDeTransferencia.substituirSelecao(por: t) }
        m.copiar = { [weak self] t in AreaDeTransferencia.gravar(t); self?.avisar(L("Copiado", "Copied")) }
        m.abrirCom = { [weak self] app in self?.abrir(com: app) }
        m.mandarPara = { [weak self] in self?.mandar(para: $0) }
        m.voltar = { [weak self] in self?.mostrarAcoes() }
        m.abrirPainel = { [weak self] in self?.abrirPainel(nil) }
        m.abrirRecurso = { [weak self] in self?.abrirPainel($0) }
    }

    func iniciar() {
        guard monitores.isEmpty else { return }
        func ouvir(_ mascara: NSEvent.EventTypeMask, _ f: @escaping @MainActor (NSEvent) -> Void) {
            if let x = NSEvent.addGlobalMonitorForEvents(matching: mascara, handler: { e in
                MainActor.assumeIsolated { f(e) }
            }) { monitores.append(x) }
        }
        ouvir([.leftMouseDown]) { [weak self] e in
            self?.sumir(); self?.painel.esconder()
            self?.inicio = NSEvent.mouseLocation
            self?.inicioTempo = e.timestamp
        }
        ouvir([.leftMouseUp]) { [weak self] e in self?.soltou(e) }
        ouvir([.keyDown, .scrollWheel, .rightMouseDown]) { [weak self] e in
            if e.cgEvent?.getIntegerValueField(.eventSourceUserData) == AreaDeTransferencia.marca { return }
            self?.sumir()
            // Rolar a página atrás não fecha o painel; digitar em outro app fecha.
            if e.type != .scrollWheel { self?.painel.esconder() }
        }
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.sumir() }
        }
    }

    private func abrirPainel(_ r: Recurso?) {
        janela.esconder()
        painel.abrir(selecao, origem, r, em: janela.ancora)
    }

    private func sumir() { tarefa?.cancel(); janela.esconder() }

    private func soltou(_ e: NSEvent) {
        guard aj.ativo else { return }
        let p = NSEvent.mouseLocation
        let g: Selecao.Gatilho
        if hypot(p.x - inicio.x, p.y - inicio.y) > 6 { g = .arrastar }
        else if e.clickCount >= 2 { g = .duploClique }
        else if e.modifierFlags.contains(.shift) { g = .arrastar }
        else if e.timestamp - inicioTempo > 0.5 { g = .cliqueLongo }
        else { return }
        abrirBarra(g, ponto: p)
    }

    func porAtalho() { abrirBarra(.atalho, ponto: NSEvent.mouseLocation) }

    private func abrirBarra(_ g: Selecao.Gatilho, ponto: CGPoint) {
        guard let app = NSWorkspace.shared.frontmostApplication,
              app.processIdentifier != ProcessInfo.processInfo.processIdentifier else { return }
        if g != .atalho, aj.appsExcluidos.contains(app.bundleIdentifier ?? "") { return }
        tarefa?.cancel()
        tarefa = Task {
            // Dá tempo ao app de fechar a seleção; no duplo clique, espera um possível terceiro.
            try? await Task.sleep(for: .milliseconds(g == .duploClique ? 220 : 90))
            guard !Task.isCancelled,
                  let l = await LeitorDeSelecao.ler(app: app, permiteCopia: g != .cliqueLongo),
                  !Task.isCancelled else { return }
            let vazio = l.texto.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            if vazio && g != .cliqueLongo && g != .atalho { return }
            selecao = Selecao(texto: vazio ? "" : l.texto, editavel: l.editavel, appID: app.bundleIdentifier, gatilho: g)
            if g != .atalho, !RegraDeAparicao.deveAparecer(selecao) { return }
            origem = LeitorDeSelecao.origem(app)
            let tipo = Detector.tipo(selecao.texto, regras: (try? Pasta.lerRegras()) ?? [])
            janela.modelo.sugestao = selecao.texto.isEmpty ? nil : Sugestao(tipo)
            let lista = acoes()
            guard !lista.isEmpty || janela.modelo.sugestao != nil else { return }
            var area = CGRect(x: ponto.x - 1, y: ponto.y - 8, width: 2, height: 18)
            // Seleção de várias linhas: melhor perto do mouse que no topo do bloco.
            if let a = l.area, a.height < 60, a.insetBy(dx: -40, dy: -40).contains(ponto) || g == .atalho { area = a }
            janela.modelo.editavel = l.editavel
            janela.mostrar(.acoes(lista), em: area)
        }
    }

    private func acoes() -> [Acao] {
        // Senha não é buscada, traduzida nem copiada pela barra: a saída é o cofre.
        var ligadas = Segredos.contem(selecao.texto) ? aj.ligadas.intersection([.colar, .colarSemFormato]) : aj.ligadas
        if aj.assistentes.isEmpty { ligadas.remove(.mandarIA) }
        return Analise.acoes(para: selecao, ordem: aj.ordem, ligadas: ligadas,
                      temErro: Ortografia.temErro(selecao.texto), podeColar: AreaDeTransferencia.temTexto)
    }
    private func mostrarAcoes() { janela.trocar(.acoes(acoes())) }

    private func avisar(_ t: String) {
        janela.trocar(.aviso(t))
        tarefa?.cancel()
        tarefa = Task {
            try? await Task.sleep(for: .milliseconds(900))
            if !Task.isCancelled { janela.esconder() }
        }
    }

    // MARK: ações

    private func executar(_ a: Acao) {
        let t = selecao.texto
        let shift = NSEvent.modifierFlags.contains(.shift)
        switch a {
        case .copiar: AreaDeTransferencia.tecla(kVK_ANSI_C); avisar(L("Copiado", "Copied"))
        case .recortar: janela.esconder(); AreaDeTransferencia.tecla(kVK_ANSI_X)
        case .colar: janela.esconder(); AreaDeTransferencia.tecla(kVK_ANSI_V)
        case .colarSemFormato:
            janela.esconder()
            if let s = NSPasteboard.general.string(forType: .string) { AreaDeTransferencia.substituirSelecao(por: s) }
        case .buscar: abrir(Analise.urlBusca(t, modelo: aj.busca))
        case .abrirLink:
            janela.esconder()
            Analise.links(em: t).prefix(10).forEach { NSWorkspace.shared.open($0) }
        case .mostrarArquivo:
            janela.esconder()
            if let u = Analise.arquivo(em: t) { NSWorkspace.shared.activateFileViewerSelecting([u]) }
        case .dicionario:
            abrir(Analise.palavraUnica(t).flatMap { Analise.urlBusca($0, modelo: "dict://***") })
        case .ortografia: janela.trocar(.sugestoes(Ortografia.sugestoes(t)))
        case .abrirNoNavegador: janela.trocar(.navegadores(navegadores()))
        case .maiusculas, .minusculas, .capitalizar:
            let novo = Analise.transformar(t, a)
            // Com Shift, ou em texto só de leitura, copia em vez de trocar.
            if selecao.editavel && !shift { janela.esconder(); AreaDeTransferencia.substituirSelecao(por: novo) }
            else { AreaDeTransferencia.gravar(novo); avisar(L("Copiado", "Copied")) }
        case .traduzir: traduzir(t)
        case .explicar: explicar(t)
        case .mandarIA:
            let ias = Assistente.allCases.filter(aj.assistentes.contains)
            // Com uma só IA ligada, não há o que escolher.
            if ias.count == 1 { mandar(para: ias[0]) } else { janela.trocar(.assistentes(ias)) }
        case .terminal: janela.esconder(); Terminal.rodar(Analise.comando(t), em: aj.terminalID)
        }
    }

    private func abrir(_ u: URL?) { janela.esconder(); if let u { NSWorkspace.shared.open(u) } }

    private func traduzir(_ t: String) {
        janela.trocar(.aviso(L("Traduzindo…", "Translating…")))
        tarefa?.cancel()
        tarefa = Task {
            do {
                let r = try await Tradutor.traduzir(t, para: aj.idioma)
                if !Task.isCancelled { janela.trocar(.resultado(r, troca: true)) }
            } catch {
                // Sem o idioma baixado no Mac, segue pelo Google Tradutor no navegador.
                if !Task.isCancelled { abrir(Tradutor.urlGoogle(t, para: aj.idioma)) }
            }
        }
    }

    /// O texto só sai do Mac aqui, no clique, e com os segredos reconhecidos mascarados.
    private func explicar(_ t: String) {
        janela.trocar(.aviso(L("Explicando…", "Explaining…")))
        tarefa?.cancel()
        tarefa = Task {
            do {
                let r = try await IA.pedir(L("Explique este trecho para quem não é da área, em português simples e até 60 palavras. Comece direto pelo que ele quer dizer. Se pedir alguma ação ou tiver prazo, diga qual. Se faltar contexto, diga o que falta. Texto simples, sem markdown.", "Explain this excerpt to someone outside the field, in plain English and up to 60 words. Start directly with what it means. If it asks for an action or has a deadline, say which. If context is missing, say what is missing. Plain text, no markdown."), texto: t)
                if !Task.isCancelled { janela.trocar(.resultado(r, troca: false)) }
            } catch {
                if !Task.isCancelled { janela.trocar(.resultado(error.localizedDescription, troca: false)) }
            }
        }
    }

    /// Fora de `tarefa` de propósito: ela é cancelada quando outro app vem para a frente, e aqui isso é o esperado.
    private func mandar(para a: Assistente) {
        let t = Segredos.mascarar(Assistente.mensagem(selecao.texto, app: origem.app, link: origem.link))
        janela.esconder()
        Task {
            guard await Entrega.mandar(t, para: a) == .faltaColar else { return }
            // Espera o app terminar de aparecer; a troca de app esconde a barra.
            try? await Task.sleep(for: .milliseconds(800))
            janela.mostrar(.aviso(L("Copiado. Cole no \(a.titulo) com ⌘V", "Copied. Paste it into \(a.titulo) with ⌘V")), em: janela.ancora)
            try? await Task.sleep(for: .seconds(4))
            if case .aviso = janela.modelo.estado { janela.esconder() }
        }
    }

    private func navegadores() -> [URL] {
        let conhecidos = ["com.google.Chrome", "com.apple.Safari", "com.operasoftware.Opera", "com.brave.Browser",
                          "org.mozilla.firefox", "com.microsoft.edgemac", "company.thebrowser.Browser", "com.openai.atlas"]
        return conhecidos.compactMap { NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0) }
    }

    private func abrir(com app: URL) {
        janela.esconder()
        let links: [URL] = Analise.links(em: selecao.texto).filter { $0.scheme != "mailto" }
        NSWorkspace.shared.open([URL](links.prefix(10)), withApplicationAt: app, configuration: NSWorkspace.OpenConfiguration())
    }
}

@MainActor
enum Ortografia {
    /// Quem tem português entre os idiomas do Mac costuma escrever nos dois.
    private static let idiomas = Locale.preferredLanguages.contains { $0.hasPrefix("pt") } ? ["pt_BR", "en"] : ["en"]

    /// Só há erro se a palavra estiver errada em todos os idiomas.
    static func temErro(_ t: String) -> Bool {
        guard let p = Analise.palavraUnica(t) else { return false }
        return idiomas.allSatisfy {
            NSSpellChecker.shared.checkSpelling(of: p, startingAt: 0, language: $0, wrap: false,
                                                inSpellDocumentWithTag: 0, wordCount: nil).length > 0
        }
    }
    static func sugestoes(_ t: String) -> [String] {
        guard let p = Analise.palavraUnica(t) else { return [] }
        var vistos = Set<String>()
        return Array(idiomas.flatMap { l in
            (NSSpellChecker.shared.guesses(forWordRange: NSRange(p.startIndex..., in: p), in: p, language: l,
                                           inSpellDocumentWithTag: 0) ?? []).prefix(3)
        }.filter { vistos.insert($0).inserted }.prefix(5))
    }
}

@MainActor
enum Terminal {
    /// Abre uma aba e cola o comando. Uma linha roda na hora; várias linhas esperam o
    /// seu Enter, porque texto copiado da web pode trazer comando escondido.
    static func rodar(_ cmd: String, em id: String) {
        guard !cmd.isEmpty, let app = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) else { return }
        let jaAberto = !NSRunningApplication.runningApplications(withBundleIdentifier: id).isEmpty
        Task {
            _ = try? await NSWorkspace.shared.openApplication(at: app, configuration: NSWorkspace.OpenConfiguration())
            // Só digita quando o terminal estiver mesmo na frente.
            for _ in 0..<50 {
                if NSWorkspace.shared.frontmostApplication?.bundleIdentifier == id { break }
                try? await Task.sleep(for: .milliseconds(100))
            }
            func naFrente() -> Bool { NSWorkspace.shared.frontmostApplication?.bundleIdentifier == id }
            guard naFrente() else { return }
            if jaAberto { AreaDeTransferencia.tecla(kVK_ANSI_T) }
            try? await Task.sleep(for: .milliseconds(jaAberto ? 900 : 2000))
            guard naFrente() else { return }
            AreaDeTransferencia.substituirSelecao(por: cmd)
            guard !cmd.contains("\n") else { return }
            try? await Task.sleep(for: .milliseconds(250))
            if naFrente() { AreaDeTransferencia.tecla(kVK_Return, flags: []) }
        }
    }
}

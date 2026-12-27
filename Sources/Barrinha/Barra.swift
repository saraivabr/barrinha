import AppKit
import BarrinhaCore
import SwiftUI

enum EstadoDaBarra: Equatable {
    case acoes([Acao])
    case sugestoes([String])
    case navegadores([URL])
    case assistentes([Assistente])
    /// `troca`: o texto pode entrar no lugar da seleção, como uma tradução.
    case resultado(String, troca: Bool)
    case aviso(String)
}

@MainActor
final class ModeloDaBarra: ObservableObject {
    @Published var estado: EstadoDaBarra = .acoes([])
    @Published var sugestao: Sugestao?
    var editavel = false
    var tocar: (Acao) -> Void = { _ in }
    var escolher: (String) -> Void = { _ in }
    var copiar: (String) -> Void = { _ in }
    var abrirCom: (URL) -> Void = { _ in }
    var mandarPara: (Assistente) -> Void = { _ in }
    var voltar: () -> Void = {}
    var abrirPainel: () -> Void = {}
    var abrirRecurso: (Recurso) -> Void = { _ in }
}

/// Vidro nativo no macOS 26; material translúcido nos anteriores.
struct Vidro<S: Shape>: ViewModifier {
    let forma: S
    func body(content: Content) -> some View {
        // Vidro não existe fora da tela; nas imagens exportadas vira fundo liso.
        if Exportador.ativo { content.background(Exportador.fundo, in: forma) }
        else if #available(macOS 26.0, *) {
            content.background(.background.opacity(0.55), in: forma).glassEffect(.regular, in: forma)
        } else {
            content.background(.regularMaterial, in: forma).overlay(forma.stroke(.primary.opacity(0.12), lineWidth: 0.5))
        }
    }
}

struct BotaoDaBarra<C: View>: View {
    let dica: String
    let acao: () -> Void
    @ViewBuilder let conteudo: C
    @State private var sobre = false

    var body: some View {
        Button(action: acao) {
            conteudo.font(.system(size: 13, weight: .medium))
                .padding(.horizontal, 8).frame(minWidth: 30, minHeight: 28)
                .background(sobre ? AnyShapeStyle(.primary.opacity(0.12)) : AnyShapeStyle(.clear), in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain).onHover { sobre = $0 }.help(dica).accessibilityLabel(dica)
    }
}

/// O que a barra propõe para esta seleção, sem a pessoa procurar.
struct Sugestao: Equatable {
    var recurso: Recurso, rotulo: String
    var alerta: Bool { recurso == .guardiao || recurso == .cofre }

    init?(_ t: Tipo) {
        switch t {
        case .segredo: (recurso, rotulo) = (.cofre, L("Guardar no cofre", "Keep in vault"))
        case .violaRegra(let n): (recurso, rotulo) = (.guardiao, n == 1 ? L("1 regra", "1 rule") : L("\(n) regras", "\(n) rules"))
        case .telefone: (recurso, rotulo) = (.destino, L("Telefone", "Phone"))
        case .perfil: (recurso, rotulo) = (.destino, L("Perfil", "Profile"))
        case .erro: (recurso, rotulo) = (.destino, L("Diagnosticar", "Diagnose"))
        case .comando: (recurso, rotulo) = (.ensaio, L("Ensaiar", "Rehearse"))
        case .promessa: (recurso, rotulo) = (.promessa, L("Lembrar", "Remind me"))
        case .prosa: (recurso, rotulo) = (.agente, Config.atual.agente?.nome ?? L("Agente", "Agent"))
        case .curto: return nil
        }
    }
}

/// O ícone do app instalado; um globo quando a conversa abre no navegador.
struct IconeDaIA: View {
    let a: Assistente
    var body: some View {
        if let u = Entrega.destino(a) { Image(nsImage: NSWorkspace.shared.icon(forFile: u.path)).resizable().frame(width: 20, height: 20) }
        else { Image(systemName: "globe") }
    }
}

struct VistaDaBarra: View {
    @ObservedObject var m: ModeloDaBarra

    var body: some View {
        corpo.padding(4).modifier(Vidro(forma: RoundedRectangle(cornerRadius: 18, style: .continuous))).padding(10).fixedSize()
    }

    @ViewBuilder private var corpo: some View {
        switch m.estado {
        case .acoes(let lista):
            HStack(spacing: 1) {
                if let s = m.sugestao {
                    Button { m.abrirRecurso(s.recurso) } label: {
                        Label(s.rotulo, systemImage: s.recurso.simbolo).font(.system(size: 12, weight: .semibold)).foregroundStyle(.white).fixedSize()
                            .padding(.horizontal, 10).frame(height: 28).background(s.alerta ? Color.orange : .accentColor, in: Capsule())
                    }
                    .buttonStyle(.plain).help(s.recurso.nomeNaTela).padding(.trailing, 3)
                }
                ForEach(lista) { a in
                    BotaoDaBarra(dica: a.titulo, acao: { m.tocar(a) }) {
                        if a.mostraTexto { Text(a.titulo) } else { Image(systemName: a.simbolo) }
                    }
                }
                Divider().frame(height: 16).padding(.horizontal, 3)
                BotaoDaBarra(dica: L("Todas as ferramentas", "All tools"), acao: { m.abrirPainel() }) {
                    Image(systemName: "sparkles").foregroundStyle(Color.accentColor)
                }
            }
        case .sugestoes(let s):
            HStack(spacing: 1) {
                botaoVoltar
                if s.isEmpty { Text(L("Sem sugestões", "No suggestions")).foregroundStyle(.secondary).padding(.trailing, 10) }
                ForEach(s, id: \.self) { p in BotaoDaBarra(dica: L("Trocar por \(p)", "Replace with \(p)"), acao: { m.escolher(p) }) { Text(p) } }
            }
        case .navegadores(let apps):
            HStack(spacing: 1) {
                botaoVoltar
                ForEach(apps, id: \.self) { u in
                    BotaoDaBarra(dica: u.deletingPathExtension().lastPathComponent, acao: { m.abrirCom(u) }) {
                        Image(nsImage: NSWorkspace.shared.icon(forFile: u.path)).resizable().frame(width: 20, height: 20)
                    }
                }
            }
        case .assistentes(let ias):
            HStack(spacing: 1) {
                botaoVoltar
                ForEach(ias) { a in
                    BotaoDaBarra(dica: L("Mandar para o \(a.titulo)", "Send to \(a.titulo)"), acao: { m.mandarPara(a) }) {
                        HStack(spacing: 5) { IconeDaIA(a: a); Text(a.titulo) }
                    }
                }
            }
        case .resultado(let t, let troca):
            VStack(alignment: .leading, spacing: 0) {
                let corpo = Text(t).font(.system(size: 13)).frame(maxWidth: .infinity, alignment: .leading).padding(10)
                // ScrollView não sai nas imagens exportadas.
                if Exportador.ativo { corpo.frame(width: 340).fixedSize(horizontal: false, vertical: true) } else {
                    ScrollView { corpo }.frame(width: 340, height: min(220, max(44, CGFloat(t.count / 44 + t.filter(\.isNewline).count + 1) * 18 + 20)))
                }
                HStack(spacing: 1) {
                    botaoVoltar
                    BotaoDaBarra(dica: L("Copiar", "Copy"), acao: { m.copiar(t) }) { Text(L("Copiar", "Copy")) }
                    if troca && m.editavel { BotaoDaBarra(dica: L("Trocar o texto pela tradução", "Replace the text with the translation"), acao: { m.escolher(t) }) { Text(L("Substituir", "Replace")) } }
                }
            }
        case .aviso(let t):
            Text(t).font(.system(size: 13, weight: .medium)).padding(.horizontal, 12).frame(height: 28)
        }
    }

    private var botaoVoltar: some View {
        BotaoDaBarra(dica: L("Voltar", "Back"), acao: { m.voltar() }) { Image(systemName: "chevron.left") }
    }
}

final class PainelSemFoco: NSPanel {
    var aceitaTeclado = false
    override var canBecomeKey: Bool { aceitaTeclado }
    override var canBecomeMain: Bool { false }
}
final class HospedeiroClicavel<V: View>: NSHostingView<V> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
@MainActor func novoPainel(_ vista: NSView, teclado: Bool) -> PainelSemFoco {
    let p = PainelSemFoco(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    p.contentView = vista; p.level = .popUpMenu; p.isOpaque = false; p.backgroundColor = .clear
    // A sombra vem do vidro; a da janela desenharia um retângulo em volta.
    p.hasShadow = false; p.hidesOnDeactivate = false
    p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
    p.aceitaTeclado = teclado; p.becomesKeyOnlyIfNeeded = true
    return p
}

@MainActor
final class JanelaDaBarra {
    let modelo = ModeloDaBarra()
    private let painel: NSPanel
    private let vista: NSView
    private(set) var ancora = CGRect.zero

    init() {
        vista = HospedeiroClicavel(rootView: VistaDaBarra(m: modelo))
        painel = novoPainel(vista, teclado: false)
    }
    func mostrar(_ e: EstadoDaBarra, em area: CGRect) {
        ancora = area; modelo.estado = e; posicionar()
        painel.orderFrontRegardless()
    }
    func trocar(_ e: EstadoDaBarra) { modelo.estado = e; posicionar() }
    func esconder() { painel.orderOut(nil) }
    private func posicionar() { vista.layoutSubtreeIfNeeded(); painel.setFrame(lugar(vista.fittingSize, ancora), display: true) }
}

/// Acima da seleção; abaixo se não couber; sempre dentro da tela.
@MainActor func lugar(_ t: NSSize, _ ancora: CGRect) -> CGRect {
    let ponto = CGPoint(x: ancora.midX, y: ancora.midY)
    let tela = (NSScreen.screens.first { $0.frame.contains(ponto) } ?? NSScreen.main)?.visibleFrame ?? .zero
    let x = max(tela.minX, min(ancora.midX - t.width / 2, tela.maxX - t.width))
    var y = ancora.maxY - 2
    if y + t.height > tela.maxY { y = ancora.minY + 2 - t.height }
    return CGRect(x: x, y: max(tela.minY, min(y, tela.maxY - t.height)), width: t.width, height: t.height)
}

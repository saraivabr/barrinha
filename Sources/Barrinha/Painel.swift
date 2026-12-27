import AppKit
import BarrinhaCore
import Combine
import SwiftUI

extension Recurso.Grupo {
    var cor: Color { switch self { case .trabalho: .blue; case .conteudo: .pink; case .memoria: .green; case .comando: .indigo } }
}

/// Ícone branco em quadrado colorido, como nos Ajustes do Sistema.
struct Selo: View {
    let simbolo: String, cor: Color
    var lado: CGFloat = 26
    var body: some View {
        Image(systemName: simbolo).font(.system(size: lado * 0.48, weight: .semibold)).foregroundStyle(.white)
            .frame(width: lado, height: lado).background(cor.gradient, in: RoundedRectangle(cornerRadius: lado * 0.26, style: .continuous))
    }
}

struct Toque<C: View>: View {
    var ativo = true
    let acao: () -> Void
    @ViewBuilder let conteudo: C
    @State private var sobre = false
    var body: some View {
        Button(action: acao) {
            conteudo.frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 8).padding(.vertical, 6)
                .background(.primary.opacity(sobre && ativo ? 0.09 : 0), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain).disabled(!ativo).onHover { sobre = $0 }
    }
}

struct VistaDoPainel: View {
    @ObservedObject var e: Estudio
    static let largura: CGFloat = 400

    var body: some View {
        Group { if let c = e.cartao { ficha(c) } else { inicio } }
            .frame(width: Self.largura)
            .modifier(Vidro(forma: RoundedRectangle(cornerRadius: 24, style: .continuous)))
            .padding(14).fixedSize()
    }

    private var inicio: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text(e.texto.isEmpty ? L("Nada selecionado", "Nothing selected") : "“\(Segredos.contem(e.texto) ? "••••••••" : e.texto.replacingOccurrences(of: "\n", with: " "))”")
                    .font(.system(size: 13)).foregroundStyle(.secondary).lineLimit(1).truncationMode(.tail)
                Spacer(minLength: 0)
                fechar
            }
            .padding(.horizontal, 8)
            ForEach(Recurso.Grupo.allCases) { g in
                VStack(alignment: .leading, spacing: 2) {
                    Text(g.titulo).font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary).padding(.leading, 8)
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 4), GridItem(.flexible())], spacing: 0) {
                        ForEach(g.recursos) { r in
                            let ok = r.disponivel(para: e.texto)
                            Toque(ativo: ok, acao: { e.abrir(r) }) {
                                HStack(spacing: 9) {
                                    Selo(simbolo: r.simbolo, cor: g.cor)
                                    Text(r.nomeNaTela).font(.system(size: 13, weight: .medium)).lineLimit(1)
                                    if r == .laco, !e.laco.isEmpty { contador("\(e.laco.count)") }
                                    if r == .fazIgual, e.antes != nil { contador(e.depois == nil ? "2/3" : L("pronto", "ready")) }
                                }
                            }
                            .opacity(ok ? 1 : 0.4).help(r.descricao)
                        }
                    }
                }
            }
        }
        .padding(14)
    }

    private func contador(_ t: String) -> some View {
        Text(t).font(.system(size: 10, weight: .bold)).foregroundStyle(.white).padding(.horizontal, 6).padding(.vertical, 1).background(Color.accentColor, in: Capsule())
    }
    private var fechar: some View {
        Button { e.fechar() } label: { Image(systemName: "xmark.circle.fill").font(.system(size: 16)).foregroundStyle(.tertiary) }
            .buttonStyle(.plain).help(L("Fechar", "Close")).accessibilityLabel(L("Fechar", "Close"))
    }

    private func ficha(_ c: Cartao) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 9) {
                Button { e.voltar() } label: { Image(systemName: "chevron.left").font(.system(size: 14, weight: .semibold)).frame(width: 24, height: 26).contentShape(Rectangle()) }
                    .buttonStyle(.plain).help(L("Voltar", "Back")).accessibilityLabel(L("Voltar", "Back"))
                Selo(simbolo: c.recurso.simbolo, cor: c.recurso.grupo.cor)
                Text(c.recurso.nomeNaTela).font(.system(size: 15, weight: .semibold))
                Spacer(); fechar
            }
            if let a = c.carregando {
                HStack(spacing: 10) { ProgressView().controlSize(.small); Text(a).foregroundStyle(.secondary) }
                    .frame(maxWidth: .infinity, minHeight: 90)
            } else {
                Rolagem(maximo: 340) {
                    VStack(alignment: .leading, spacing: 8) { ForEach(Array(c.blocos.enumerated()), id: \.offset) { bloco($0.element) } }
                }
                if !c.botoes.isEmpty {
                    HStack(spacing: 8) {
                        Spacer(minLength: 0)
                        ForEach(c.botoes) { b in
                            Button(action: b.acao) {
                                Text(b.titulo).font(.system(size: 12, weight: .semibold)).lineLimit(1).fixedSize()
                                    .foregroundStyle(b.principal ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
                                    .padding(.horizontal, 13).frame(height: 28)
                                    .background(b.principal ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(.primary.opacity(0.09)), in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
        .padding(16)
    }

    @ViewBuilder private func bloco(_ b: Bloco) -> some View {
        switch b {
        case .texto(let t):
            Text(t).font(.system(size: 13)).lineSpacing(2).frame(maxWidth: .infinity, alignment: .leading).padding(10)
                .background(.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        case .nota(let t):
            Text(t).font(.system(size: 11)).foregroundStyle(.secondary).padding(.horizontal, 4)
        case .corte(let lido, let perdido):
            (Text(lido).fontWeight(.medium) + Text(Image(systemName: "hand.raised.fill")).foregroundColor(.red) + Text(perdido).foregroundColor(.secondary.opacity(0.6)))
                .font(.system(size: 13)).lineSpacing(2).frame(maxWidth: .infinity, alignment: .leading).padding(10)
                .background(.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        case .campo(let dica):
            Group {
                if Exportador.ativo { Text(e.campo.isEmpty ? dica : e.campo).foregroundStyle(e.campo.isEmpty ? .secondary : .primary).frame(maxWidth: .infinity, alignment: .leading) }
                else { TextField(dica, text: $e.campo).textFieldStyle(.plain) }
            }
            .font(.system(size: 13)).padding(10)
                .background(.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        case .linha(let s, let cor, let t, let d, let acao):
            let corpo = HStack(alignment: .top, spacing: 10) {
                Image(systemName: s).font(.system(size: 15)).foregroundStyle(cor).frame(width: 20)
                VStack(alignment: .leading, spacing: 2) {
                    Text(t).font(.system(size: 13, weight: .medium)).fixedSize(horizontal: false, vertical: true)
                    if !d.isEmpty { Text(d).font(.system(size: 12)).foregroundStyle(.secondary).lineLimit(4).fixedSize(horizontal: false, vertical: true) }
                }
                Spacer(minLength: 0)
                if acao != nil { Image(systemName: "chevron.right").font(.system(size: 10, weight: .bold)).foregroundStyle(.tertiary).padding(.top, 4) }
            }
            if let acao { Toque(acao: acao) { corpo } } else { corpo.padding(.horizontal, 8).padding(.vertical, 4) }
        }
    }
}

/// Cresce com o conteúdo até o limite; daí em diante, rola.
struct Rolagem<C: View>: View {
    let maximo: CGFloat
    @ViewBuilder let conteudo: C
    var body: some View {
        ViewThatFits(in: .vertical) { conteudo; ScrollView { conteudo } }
            .frame(maxHeight: maximo).fixedSize(horizontal: false, vertical: true)
    }
}

@MainActor
final class JanelaDoPainel {
    let estudio = Estudio()
    private let painel: PainelSemFoco
    private let vista: NSHostingView<VistaDoPainel>
    private var ancora = CGRect.zero
    private var observador: AnyCancellable?

    init() {
        vista = HospedeiroClicavel(rootView: VistaDoPainel(e: estudio))
        vista.sizingOptions = [.intrinsicContentSize]
        painel = novoPainel(vista, teclado: true)
        estudio.fechar = { [weak self] in self?.esconder() }
        // O painel muda de altura a cada cartão. O aviso chega antes da mudança, por isso
        // a medida só é feita na volta seguinte do laço principal.
        observador = estudio.objectWillChange.receive(on: RunLoop.main).sink { [weak self] _ in
            MainActor.assumeIsolated { self?.ajustar() }
        }
    }
    func abrir(_ s: Selecao, _ o: Origem, _ r: Recurso?, em area: CGRect) {
        ancora = area
        estudio.preparar(s, o)
        if let r { estudio.abrir(r) }
        ajustar()
        painel.orderFrontRegardless()
    }
    func esconder() { guard painel.isVisible else { return }; Voz.parar(); estudio.voltar(); painel.orderOut(nil) }

    private func ajustar() {
        vista.invalidateIntrinsicContentSize()
        vista.layoutSubtreeIfNeeded()
        let f = lugar(vista.fittingSize, ancora)
        if painel.frame != f { painel.setFrame(f, display: true) }
    }
}

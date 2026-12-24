import AppKit
import BarrinhaCore
import SwiftUI

/// Gera PNGs em 4x das telas reais, com exemplos fictícios, para vídeos e páginas.
@MainActor
enum Exportador {
    nonisolated(unsafe) static var ativo = false
    static let fundo = Color(red: 0.115, green: 0.118, blue: 0.13)

    static func rodar(_ pasta: URL) {
        ativo = true
        try? FileManager.default.createDirectory(at: pasta, withIntermediateDirectories: true)
        func salvar(_ v: some View, _ nome: String) {
            let r = ImageRenderer(content: v.environment(\.colorScheme, .dark)); r.scale = 4
            guard let i = r.cgImage, let d = NSBitmapImageRep(cgImage: i).converting(to: .sRGB, renderingIntent: .default)?.representation(using: .png, properties: [:]) else { return print("falhou:", nome) }
            try? d.write(to: pasta.appendingPathComponent(nome + ".png")); print(nome, i.width, i.height)
        }
        let regras = [Regra(nome: "Prazo mínimo: 3 dias", padrao: "24 horas", motivo: "Decisão sua, de 2 de dezembro.")]
        let textos = ["promessa": "Ana, te envio a proposta amanhã", "comando": "rm -rf fotos-antigas", "segredo": "senha: girassol-4821",
                      "telefone": "(11) 98765-4321", "regra": "Entregamos em 24 horas.", "frase": "Ninguém compra um curso. Compra a segunda-feira depois dele."]
        for (n, t) in textos {
            let m = ModeloDaBarra(), s = Selecao(texto: t, editavel: true, appID: nil, gatilho: .arrastar)
            m.sugestao = Sugestao(Detector.tipo(t, regras: regras))
            let ligadas: Set<Acao> = Segredos.contem(t) ? [.colar] : [.buscar, .traduzir, .explicar, .recortar, .copiar, .colar]
            m.estado = .acoes(Analise.acoes(para: s, ordem: Acao.allCases, ligadas: ligadas, temErro: false, podeColar: true))
            salvar(VistaDaBarra(m: m), "barra-" + n)
        }
        let r = ModeloDaBarra(); r.editavel = true
        r.estado = .resultado("Podemos passar para sexta?", troca: true); salvar(VistaDaBarra(m: r), "traduzido")
        r.estado = .resultado("Este contrato renova sozinho por mais 12 meses. Não quer continuar? Avise por escrito até 30 dias antes do fim.", troca: false); salvar(VistaDaBarra(m: r), "explicado")
        r.sugestao = nil; r.estado = .acoes([.buscar, .traduzir, .explicar, .recortar, .copiar, .colar]); salvar(VistaDaBarra(m: r), "barra-simples")
        let o = Origem(app: "Notas", janela: "", link: nil), e = Estudio()
        e.preparar(Selecao(texto: textos["frase"]!, editavel: true, appID: nil, gatilho: .arrastar), o)
        salvar(VistaDoPainel(e: e), "painel")
        func cartao(_ n: String, _ r: Recurso, _ b: [Bloco], _ bt: [(String, Bool)]) {
            e.cartao = Cartao(recurso: r, blocos: b, botoes: bt.map { t, p in Botao(titulo: t, principal: p) {} })
            salvar(VistaDoPainel(e: e), n)
        }
        cartao("promessa", .promessa, [.linha(simbolo: "bell.fill", cor: .orange, titulo: "Enviar a proposta para Ana", detalhe: "Amanhã, às 09:00"), .nota("Com Ana · Mensagens")], [("Criar lembrete", true)])
        cartao("promessa-ok", .promessa, [.linha(simbolo: "checkmark.circle.fill", cor: .green, titulo: "Está nos seus Lembretes", detalhe: "Amanhã, às 09:00")], [])
        cartao("ensaio", .ensaio, Comando.riscos(textos["comando"]!).map { Bloco.linha(simbolo: "exclamationmark.octagon.fill", cor: .red, titulo: $0.texto, detalhe: "Pode não ter volta") }
               + [.texto("Apaga: a pasta fotos-antigas, com tudo o que há dentro.\nTem volta: não."), .nota("Explicação da IA; nada foi executado.")], [("Copiar", false), ("Rodar no Terminal", false)])
        cartao("cofre", .cofre, [.linha(simbolo: "lock.fill", cor: .green, titulo: Segredos.resumo(textos["segredo"]!), detalhe: "Fica nas Chaves do macOS, só neste Mac."), .campo("Nome, por exemplo: Senha do painel")], [("Guardar", true)])
        let v = Regras.violacoes(em: textos["regra"]!, regras: regras)
        cartao("guardiao", .guardiao, v.map { Bloco.linha(simbolo: "xmark.shield.fill", cor: .red, titulo: "“\($0.trecho)”", detalhe: "\($0.regra.nome). \($0.regra.motivo)") }, [("Editar regras", false), ("Corrigir", true)])
        cartao("guardiao-ok", .guardiao, [.texto("Entregamos em 3 dias.")], [("Copiar", false), ("Substituir", true)])
        cartao("laco", .laco, [("Notas", "Público: quem nunca usou IA"), ("Safari", "3 formas de começar hoje"), ("Mensagens", "“Quero algo simples”")].enumerated().map { i, x in
            Bloco.linha(simbolo: "\(i + 1).circle.fill", cor: .blue, titulo: x.0, detalhe: x.1) }, [("Copiar com fontes", false), ("Virar pedido", true)])
        cartao("reel", .reel, [.linha(simbolo: "bolt.fill", cor: .orange, titulo: "Ninguém compra um curso.", detalhe: "Gancho · ~31 s de fala"),
                               .texto("Ninguém compra um curso. Compra a segunda-feira depois dele. Pensa no seu cliente às oito da manhã. O que mudou no dia dele?")], [("Copiar", false), ("Pedir o vídeo", true)])
        cartao("ouvir", .ouvir, [.linha(simbolo: "speaker.wave.2.fill", cor: .pink, titulo: "Tocando", detalhe: "Ouvir de novo não gasta créditos.")], [("Parar", false), ("De novo", true)])
    }
}

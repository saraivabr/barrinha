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
        let regras = [Regra(nome: L("Prazo mínimo: 3 dias", "Minimum lead time: 3 days"), padrao: L("24 horas", "24 hours"), motivo: L("Decisão sua, de 2 de dezembro.", "You decided this on December 2."))]
        let textos = ["promessa": L("Ana, te envio a proposta amanhã", "Ana, I'll send the proposal tomorrow"), "comando": L("rm -rf fotos-antigas", "rm -rf old-photos"), "segredo": L("senha: girassol-4821", "password: sunflower-4821"),
                      "telefone": L("(11) 98765-4321", "(212) 555-0123"), "regra": L("Entregamos em 24 horas.", "Delivered in 24 hours."), "frase": L("Ninguém compra um curso. Compra a segunda-feira depois dele.", "Nobody buys a course. They buy the Monday after it.")]
        for (n, t) in textos {
            let m = ModeloDaBarra(), s = Selecao(texto: t, editavel: true, appID: nil, gatilho: .arrastar)
            m.sugestao = Sugestao(Detector.tipo(t, regras: regras))
            let ligadas: Set<Acao> = Segredos.contem(t) ? [.colar] : [.buscar, .traduzir, .explicar, .recortar, .copiar, .colar]
            m.estado = .acoes(Analise.acoes(para: s, ordem: Acao.allCases, ligadas: ligadas, temErro: false, podeColar: true))
            salvar(VistaDaBarra(m: m), "barra-" + n)
        }
        let r = ModeloDaBarra(); r.editavel = true
        r.estado = .resultado(L("Podemos passar para sexta?", "Can we move it to Friday?"), troca: true); salvar(VistaDaBarra(m: r), "traduzido")
        r.estado = .resultado(L("Este contrato renova sozinho por mais 12 meses. Não quer continuar? Avise por escrito até 30 dias antes do fim.", "This contract renews itself for another 12 months. Don't want to continue? Say so in writing at least 30 days before it ends."), troca: false); salvar(VistaDaBarra(m: r), "explicado")
        r.sugestao = nil; r.estado = .acoes([.buscar, .traduzir, .explicar, .recortar, .copiar, .colar]); salvar(VistaDaBarra(m: r), "barra-simples")
        let o = Origem(app: L("Notas", "Notes"), janela: "", link: nil), e = Estudio()
        e.preparar(Selecao(texto: textos["frase"]!, editavel: true, appID: nil, gatilho: .arrastar), o)
        salvar(VistaDoPainel(e: e), "painel")
        func cartao(_ n: String, _ r: Recurso, _ b: [Bloco], _ bt: [(String, Bool)]) {
            e.cartao = Cartao(recurso: r, blocos: b, botoes: bt.map { t, p in Botao(titulo: t, principal: p) {} })
            salvar(VistaDoPainel(e: e), n)
        }
        cartao("promessa", .promessa, [.linha(simbolo: "bell.fill", cor: .orange, titulo: L("Enviar a proposta para Ana", "Send the proposal to Ana"), detalhe: L("Amanhã, às 09:00", "Tomorrow at 9:00 AM")), .nota(L("Com Ana · Mensagens", "With Ana · Messages"))], [(L("Criar lembrete", "Create reminder"), true)])
        cartao("promessa-ok", .promessa, [.linha(simbolo: "checkmark.circle.fill", cor: .green, titulo: L("Está nos seus Lembretes", "It is in your Reminders"), detalhe: L("Amanhã, às 09:00", "Tomorrow at 9:00 AM"))], [])
        cartao("ensaio", .ensaio, Comando.riscos(textos["comando"]!).map { Bloco.linha(simbolo: "exclamationmark.octagon.fill", cor: .red, titulo: $0.texto, detalhe: L("Pode não ter volta", "May not be reversible")) }
               + [.texto(L("Apaga: a pasta fotos-antigas, com tudo o que há dentro.\nTem volta: não.", "Deletes: the old-photos folder and everything in it.\nReversible: no.")), .nota(L("Explicação da IA; nada foi executado.", "Explained by AI; nothing was run."))], [(L("Copiar", "Copy"), false), (L("Rodar no Terminal", "Run in Terminal"), false)])
        cartao("cofre", .cofre, [.linha(simbolo: "lock.fill", cor: .green, titulo: Segredos.resumo(textos["segredo"]!), detalhe: L("Fica nas Chaves do macOS, só neste Mac.", "Stays in the macOS Keychain, only on this Mac.")), .campo(L("Nome, por exemplo: Senha do painel", "Name, for example: Dashboard password"))], [(L("Guardar", "Keep"), true)])
        let v = Regras.violacoes(em: textos["regra"]!, regras: regras)
        cartao("guardiao", .guardiao, v.map { Bloco.linha(simbolo: "xmark.shield.fill", cor: .red, titulo: "“\($0.trecho)”", detalhe: "\($0.regra.nome). \($0.regra.motivo)") }, [(L("Editar regras", "Edit rules"), false), (L("Corrigir", "Fix"), true)])
        cartao("guardiao-ok", .guardiao, [.texto(L("Entregamos em 3 dias.", "Delivered in 3 days."))], [(L("Copiar", "Copy"), false), (L("Substituir", "Replace"), true)])
        cartao("laco", .laco, [(L("Notas", "Notes"), L("Público: quem nunca usou IA", "Audience: people who never used AI")), ("Safari", L("3 formas de começar hoje", "3 ways to start today")), (L("Mensagens", "Messages"), L("“Quero algo simples”", "“I want something simple”"))].enumerated().map { i, x in
            Bloco.linha(simbolo: "\(i + 1).circle.fill", cor: .blue, titulo: x.0, detalhe: x.1) }, [(L("Copiar com fontes", "Copy with sources"), false), (L("Virar pedido", "Make a request"), true)])
        cartao("reel", .reel, [.linha(simbolo: "bolt.fill", cor: .orange, titulo: L("Ninguém compra um curso.", "Nobody buys a course."), detalhe: L("Gancho · ~31 s de fala", "Hook · ~31 s spoken")),
                               .texto(L("Ninguém compra um curso. Compra a segunda-feira depois dele. Pensa no seu cliente às oito da manhã. O que mudou no dia dele?", "Nobody buys a course. They buy the Monday after it. Picture your customer at eight in the morning. What changed in their day?"))], [(L("Copiar", "Copy"), false), (L("Pedir o vídeo", "Request the video"), true)])
        cartao("ouvir", .ouvir, [.linha(simbolo: "speaker.wave.2.fill", cor: .pink, titulo: L("Tocando", "Playing"), detalhe: L("Ouvir de novo não gasta créditos.", "Listening again uses no credits."))], [(L("Parar", "Stop"), false), (L("De novo", "Again"), true)])
    }
}

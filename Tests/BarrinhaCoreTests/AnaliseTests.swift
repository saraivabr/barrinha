import XCTest
@testable import BarrinhaCore

final class AnaliseTests: XCTestCase {
    func sel(_ t: String, editavel: Bool = false) -> Selecao {
        Selecao(texto: t, editavel: editavel, appID: nil, gatilho: .arrastar)
    }
    func acoes(_ s: Selecao, temErro: Bool = false, podeColar: Bool = true) -> [Acao] {
        Analise.acoes(para: s, ordem: Acao.allCases, ligadas: Acao.ligadasPorPadrao, temErro: temErro, podeColar: podeColar)
    }

    func testLinks() {
        XCTAssertEqual(Analise.links(em: "veja https://a.com e https://a.com").count, 1)
        XCTAssertEqual(Analise.links(em: "exemplo.com").first?.host, "exemplo.com")
        XCTAssertTrue(Analise.links(em: "file:///etc/passwd javascript:alert(1)").isEmpty)
    }
    func testArquivo() {
        XCTAssertEqual(Analise.arquivo(em: " \"/usr/bin\" ")?.path, "/usr/bin")
        XCTAssertNil(Analise.arquivo(em: "/nao/existe"))
        XCTAssertNil(Analise.arquivo(em: "usr/bin"))
    }
    func testBuscaEscapaTudo() {
        XCTAssertEqual(Analise.urlBusca("pão & café #1", modelo: "https://g.co/?q=***")?.absoluteString,
                       "https://g.co/?q=p%C3%A3o%20%26%20caf%C3%A9%20%231")
        XCTAssertNil(Analise.urlBusca("x", modelo: "https://g.co"))
    }
    func testComando() { XCTAssertEqual(Analise.comando("$ ls\n$ pwd\n"), "ls\npwd") }
    func testTransformar() { XCTAssertEqual(Analise.transformar("ação", .maiusculas), "AÇÃO") }

    func testTextoSomenteLeituraNaoOferecEdicao() {
        let a = acoes(sel("bom dia mundo"), temErro: true)
        XCTAssertEqual(a, [.buscar, .terminal, .traduzir, .explicar, .mandarIA, .copiar])
    }
    func testPalavraEditavelComErro() {
        XCTAssertEqual(acoes(sel("cassa", editavel: true), temErro: true),
                       [.ortografia, .buscar, .terminal, .traduzir, .explicar, .mandarIA, .recortar, .copiar, .colar, .dicionario])
    }
    func testCampoVazioSoCola() {
        XCTAssertEqual(acoes(sel("", editavel: true)), [.colar])
        XCTAssertEqual(acoes(sel("", editavel: true), podeColar: false), [])
    }
    func testEmailNaoVaiParaNavegador() {
        let a = acoes(sel("oi@exemplo.com"))
        XCTAssertTrue(a.contains(.abrirLink)); XCTAssertFalse(a.contains(.abrirNoNavegador))
    }
}

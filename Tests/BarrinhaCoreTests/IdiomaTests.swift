import XCTest
@testable import BarrinhaCore

final class IdiomaTests: XCTestCase {
    override func tearDown() { Idioma.portugues = Idioma.falaPortugues(Locale.preferredLanguages) }

    func testNomePorIdioma() {
        for (l, n) in [("pt-BR", "Barrinha"), ("pt-PT", "Barrinha"), ("en-US", "Bluemark"), ("es-ES", "Bluemark")] {
            Idioma.portugues = Idioma.falaPortugues([l, "pt-BR"]); XCTAssertEqual(Idioma.nome, n, l)
        }
        XCTAssertFalse(Idioma.falaPortugues([]))
    }
    func testTudoTemInglesDiferente() {
        func textos() -> [String] { Acao.allCases.map(\.titulo) + Recurso.allCases.flatMap { [$0.titulo, $0.descricao] } + Recurso.Grupo.allCases.map(\.titulo) }
        Idioma.portugues = true; let pt = textos()
        Idioma.portugues = false; let en = textos()
        for (a, b) in zip(pt, en) { XCTAssertNotEqual(a, b) }
        for t in en { XCTAssertNil(t.range(of: "[ãõáéíóúçêâ]", options: .regularExpression), t) }
    }
    /// O reconhecimento vale nas duas línguas, seja qual for a do app.
    func testPromessas() {
        for pt in [true, false] {
            Idioma.portugues = pt
            for t in ["Ana, I'll send the proposal tomorrow", "I’ll get back to you by Friday", "We will ship it next week", "Let me check and call you in 2 hours",
                      "I'm going to pay at 3pm", "Dad, I'll be home Sunday", "Ana, te envio a proposta amanhã"] { XCTAssertEqual(Detector.tipo(t), .promessa, t) }
            for t in ["I will not send it tomorrow", "I'll never call you today", "The meeting is on Friday", "I'll send it by email", "Send me the file tomorrow"] {
                XCTAssertNotEqual(Detector.tipo(t), .promessa, t) }
        }
    }
    func testPalavraInglesaNaoEComando() {
        for t in ["find the best restaurant near me", "kill the noise in this mix", "cat and dog people will love it", "node is a word here as well"] { XCTAssertNotEqual(Detector.tipo(t), .comando, t) }
        for t in ["find . -name '*.swift'", "kill -9 123", "cat README.md", "node index.js", "swift build", "rm -rf old-photos"] { XCTAssertEqual(Detector.tipo(t), .comando, t) }
    }
    func testTelefonesDeFora() {
        for t in ["(212) 555-0123", "212-555-0123", "+1 212 555 0123", "+1 (212) 555-0123"] { XCTAssertEqual(Detector.telefone(t), "12125550123", t) }
        XCTAssertEqual(Detector.telefone("+44 20 7946 0958"), "442079460958")
        XCTAssertEqual(Detector.telefone("(21) 2555-0123"), "552125550123")
        XCTAssertNil(Detector.telefone("+55 11 1234")); XCTAssertNil(Detector.telefone("+1 2")); XCTAssertNil(Detector.telefone("2026-12-24 10"))
    }
    func testSegredosEmIngles() {
        for t in ["password: sunflower-4821", "passcode = 998877", "access key: abcd1234"] { XCTAssertEqual(Detector.tipo(t), .segredo, t); XCTAssertFalse(Segredos.mascarar(t).contains("4821")) }
        XCTAssertFalse(Segredos.contem("the secret to success is showing up"))
    }
    func testValoresNosDoisFormatos() {
        for (t, v) in [("1.997,50", 1997.5), ("1,997.50", 1997.5), ("1.997", 1997), ("1,997", 1997), ("500.", 500), ("197", 197), ("12,5", 12.5), ("1.000.000", 1_000_000), ("1,000,000.99", 1_000_000.99)] {
            XCTAssertEqual(Regras.valor(t), v, t) }
    }
    func testRegrasDeExemploEmIngles() throws {
        let u = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("recursos/rules.json")
        let r = try JSONDecoder().decode([Regra].self, from: Data(contentsOf: u))
        func n(_ t: String) -> Int { Regras.violacoes(em: t, regras: r).count }
        XCTAssertEqual(n("Today only: 40% off"), 1); XCTAssertEqual(n("10% off"), 0)
        XCTAssertEqual(n("Consulting for $197"), 1); XCTAssertEqual(n("Consulting for $1,997.00"), 0); XCTAssertEqual(n("Consulting for a nonprofit, $100"), 0)
        XCTAssertEqual(n("Guaranteed results in 7 days"), 1)
    }
}

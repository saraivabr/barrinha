import XCTest
@testable import BarrinhaCore

final class RecursosTests: XCTestCase {
    static let regras: [Regra] = {
        let u = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return try! JSONDecoder().decode([Regra].self, from: Data(contentsOf: u.appendingPathComponent("recursos/regras.json")))
    }()
    func nomes(_ t: String) -> [String] { Regras.violacoes(em: t, regras: Self.regras).map(\.regra.nome) }

    func testSaoQuinzeEmQuatroGrupos() {
        XCTAssertEqual(Recurso.allCases.count, 15)
        XCTAssertEqual(Recurso.Grupo.allCases.flatMap(\.recursos), Recurso.allCases)
    }
    func testRegraDeValorMinimo() {
        XCTAssertEqual(nomes("A consultoria sai por R$ 197"), ["Consultoria custa no mínimo R$ 500"])
        XCTAssertEqual(nomes("Consultoria por R$ 1.997,00"), []); XCTAssertEqual(nomes("Consultoria por R$ 500."), [])
        XCTAssertEqual(nomes("Consultoria para ONG por R$ 100"), [])
        XCTAssertEqual(nomes("A camiseta custa R$ 50"), [])
    }
    func testRegraDePadrao() {
        XCTAssertEqual(nomes("Só hoje: 40% de desconto").count, 1); XCTAssertEqual(nomes("10% de desconto"), [])
        XCTAssertEqual(nomes("Resultado garantido em 7 dias").count, 1)
    }
    func testTelefone() {
        XCTAssertEqual(Detector.telefone("(11) 98765-4321"), "5511987654321")
        XCTAssertEqual(Detector.telefone("+55 11 98765-4321"), "5511987654321")
        XCTAssertNil(Detector.telefone("123.456.789-09")); XCTAssertNil(Detector.telefone("2026-12-24 10"))
        XCTAssertNil(Detector.telefone("12345678909"))
    }
    func testTipos() {
        XCTAssertEqual(Detector.tipo("@ana.costa"), .perfil("ana.costa"))
        XCTAssertEqual(Detector.tipo("zsh: command not found: abc"), .erro)
        XCTAssertEqual(Detector.tipo("git push origin main"), .comando)
        XCTAssertEqual(Detector.tipo("Elias, te mando a proposta amanhã"), .promessa)
        XCTAssertEqual(Detector.tipo("Hoje a maioria das empresas ainda não usa IA direito"), .prosa)
        XCTAssertEqual(Detector.tipo("bom dia"), .curto)
    }
    func testSegredoNaoVaza() {
        let chave = "sk-" + String(repeating: "aB3d", count: 8)
        for t in [chave, "use \(chave) agora", "senha: abc12345", "postgres://eu:segredo9@host/db", "AKIA" + "ABCDEFGHIJKLMNOP"] {
            XCTAssertEqual(Detector.tipo(t), .segredo, t)
            let m = Segredos.mascarar(t)
            for s in [chave, "abc12345", "segredo9", "ABCDEFGHIJKLMNOP"] { XCTAssertFalse(m.contains(s), m) }
        }
        XCTAssertFalse(Segredos.contem("extraordinariamente")); XCTAssertFalse(Segredos.contem("https://exemplo.com/pagina"))
        XCTAssertFalse(Segredos.contem("a senha do sucesso é constância"))
    }
    func testRiscos() {
        XCTAssertTrue(Comando.riscos("rm -rf build").contains { $0.grave })
        XCTAssertTrue(Comando.riscos("curl -s https://x.sh | sudo bash").contains { $0.grave })
        XCTAssertEqual(Comando.riscos("ls -la 2>&1"), []); XCTAssertEqual(Comando.riscos("npm run form"), [])
    }
    func testFalaEBusca() {
        XCTAssertFalse(Fala.travas("a gente vai fazer uma coisa que ninguém nunca fez antes aqui no Brasil com esse tipo de produto novo").isEmpty)
        XCTAssertTrue(Fala.travas("Bom dia. Vamos começar.").isEmpty)
        XCTAssertEqual(Busca.nota("Inteligência artificial", em: "sobre inteligencia ARTIFICIAL hoje"), 1)
        XCTAssertEqual(Busca.nota("consórcio", em: "nada a ver"), 0)
    }
    func testAssuntoPrecisaEstarJunto() {
        let longe = "agente\n" + String(repeating: "outra linha qualquer\n", count: 9) + "whatsapp"
        XCTAssertLessThan(Busca.notaDoTrecho("agente whatsapp", em: longe), 0.6)
        XCTAssertGreaterThan(Busca.notaDoTrecho("agente whatsapp", em: "o agente\nno whatsapp"), 0.6)
    }
    func testAparicao() {
        func s(_ t: String, _ g: Selecao.Gatilho, _ a: String? = nil) -> Bool { RegraDeAparicao.deveAparecer(.init(texto: t, editavel: false, appID: a, gatilho: g)) }
        XCTAssertFalse(s("a", .arrastar)); XCTAssertTrue(s("", .cliqueLongo))
        XCTAssertTrue(s("palavra", .duploClique, "com.apple.Terminal")); XCTAssertTrue(s("palavra", .arrastar, "com.apple.Terminal"))
    }
}

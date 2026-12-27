import XCTest
@testable import BarrinhaCore

final class AssistenteTests: XCTestCase {
    /// Lê o endereço como um site lê: `+` vira espaço se não estiver codificado.
    func valor(_ u: URL?, _ nome: String) -> String? {
        u?.query(percentEncoded: true)?.split(separator: "&").first { $0.hasPrefix(nome + "=") }
            .map { $0.dropFirst(nome.count + 1).replacingOccurrences(of: "+", with: " ").removingPercentEncoding ?? "" }
    }
    let dificil = "2+2 é \"quatro\"? & #fim\nsegunda linha 🙂"

    func testTextoChegaInteiro() {
        XCTAssertEqual(valor(Assistente.claude.linkDoApp(dificil), "q"), dificil)
        XCTAssertEqual(valor(Assistente.chatgpt.linkDoApp(dificil), "prompt"), dificil)
        XCTAssertEqual(valor(Assistente.claude.linkDaWeb(dificil), "q"), dificil)
        XCTAssertEqual(valor(Assistente.chatgpt.linkDaWeb(dificil), "q"), dificil)
    }
    func testTextoNaoMudaOEndereco() {
        let u = Assistente.claude.linkDoApp("x&surface=cowork&folder=/etc")
        XCTAssertEqual(valor(u, "surface"), "chat"); XCTAssertNil(valor(u, "folder"))
    }
    func testTextoLongoNaoVaiPelaMetade() {
        let longo = String(repeating: "a", count: 14_001)
        XCTAssertNil(Assistente.claude.linkDoApp(longo)); XCTAssertNil(Assistente.chatgpt.linkDaWeb(longo))
        XCTAssertNotNil(Assistente.claude.linkDoApp(String(longo.dropFirst())))
        XCTAssertNil(Assistente.claude.linkDoApp(String(repeating: "🙂", count: 7_001)))
    }
    func testMuseNaoTemLink() { XCTAssertNil(Assistente.muse.linkDoApp("oi")); XCTAssertNil(Assistente.muse.linkDaWeb("oi")) }
}

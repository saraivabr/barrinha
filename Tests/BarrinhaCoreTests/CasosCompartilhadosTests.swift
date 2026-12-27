import XCTest
@testable import BarrinhaCore

/// Os mesmos casos valem para o Mac e para o Windows: mudou o reconhecimento em um, o outro avisa.
final class CasosCompartilhadosTests: XCTestCase {
    struct Caso: Decodable { var texto: String; var tipo: String }

    func testReconhecer() throws {
        let raiz = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let casos = try JSONDecoder().decode([Caso].self, from: Data(contentsOf: raiz.appendingPathComponent("casos/reconhecer.json")))
        XCTAssertFalse(casos.isEmpty)
        for c in casos {
            let nome = String(describing: Detector.tipo(c.texto)).prefix { $0 != "(" }
            XCTAssertEqual(String(nome), c.tipo, c.texto)
        }
    }
}

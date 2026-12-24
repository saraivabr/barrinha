import Foundation

public enum RegraDeAparicao {
    /// Decide se a barra aparece sozinha depois de uma seleção com o mouse.
    /// O atalho de teclado não passa por aqui: ele sempre mostra a barra.
    public static func deveAparecer(_ s: Selecao) -> Bool {
        if s.gatilho == .cliqueLongo { return true }
        let t = s.texto.trimmingCharacters(in: .whitespacesAndNewlines)
        // Uma letra solta quase sempre é escorregão do mouse.
        return t.count >= 2
    }
}

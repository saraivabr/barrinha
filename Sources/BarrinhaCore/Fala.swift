import Foundation

public enum Fala {
    public struct Trava: Equatable { public var trecho: String; public var motivo: String }

    /// Trechos que costumam travar na leitura em voz alta.
    public static func travas(_ texto: String) -> [Trava] {
        var r: [Trava] = []
        let frases = texto.split(whereSeparator: { ".!?\n".contains($0) }).map { $0.trimmingCharacters(in: .whitespaces) }
        for f in frases {
            let palavras = f.split(separator: " ").map(String.init)
            let folego = f.split(whereSeparator: { ",;:—".contains($0) }).map { $0.split(separator: " ").count }.max() ?? 0
            if folego > 16 { r.append(.init(trecho: resumo(palavras), motivo: L("\(folego) palavras sem pausa para respirar", "\(folego) words with no pause to breathe"))) }
            for p in palavras where p.filter(\.isLetter).count >= 14 {
                r.append(.init(trecho: p.trimmingCharacters(in: .punctuationCharacters), motivo: L("Palavra longa; troque por uma mais simples", "Long word; try a simpler one")))
            }
            for (a, b) in zip(palavras, palavras.dropFirst()) {
                let x = a.lowercased().filter(\.isLetter), y = b.lowercased().filter(\.isLetter)
                if x.count > 4, y.count > 4, x.suffix(4) == y.suffix(4) {
                    r.append(.init(trecho: "\(a) \(b)", motivo: L("Eco: duas palavras com o mesmo final", "Echo: two words with the same ending")))
                }
            }
        }
        return Array(r.prefix(6))
    }
    private static func resumo(_ p: [String]) -> String { p.prefix(7).joined(separator: " ") + (p.count > 7 ? "…" : "") }

    public static func segundos(_ t: String) -> Int { max(1, Int((Double(t.split(whereSeparator: \.isWhitespace).count) / 2.6).rounded())) }
}

public enum Busca {
    static let vazias: Set<String> = ["para", "com", "que", "uma", "por", "mais", "isso", "esse", "essa", "este", "esta", "como", "dos", "das", "nos", "nas", "seu", "sua", "você", "voce", "não", "nao", "quando", "porque", "muito", "sobre", "tem", "ser", "são", "the", "and", "for", "with", "that", "this", "you", "your", "have", "from", "are", "was", "not", "but", "what", "when", "about", "they", "will", "can", "foi", "vai"]

    public static func termos(_ t: String) -> [String] {
        var v = Set<String>()
        return normal(t).split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init)
            .filter { $0.count > 2 && !vazias.contains($0) && v.insert($0).inserted }
    }
    public static func normal(_ t: String) -> String {
        t.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "pt_BR"))
    }

    /// Nota de 0 a 1: quanto dos termos aparece. Frase inteira igual vale 1.
    public static func nota(_ consulta: String, em texto: String) -> Double {
        let n = normal(texto), q = normal(consulta).trimmingCharacters(in: .whitespacesAndNewlines)
        if q.count > 3, n.contains(q) { return 1 }
        let ts = termos(consulta)
        guard !ts.isEmpty else { return 0 }
        let palavras = Set(n.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init))
        return 0.95 * Double(ts.filter(palavras.contains).count) / Double(ts.count)
    }

    /// Nota do melhor bloco de 3 linhas: palavras espalhadas pelo arquivo não contam como assunto.
    public static func notaDoTrecho(_ consulta: String, em texto: String) -> Double {
        // Sem os termos no arquivo todo, nem vale olhar linha a linha.
        guard nota(consulta, em: texto) >= 0.6 else { return 0 }
        let l = texto.components(separatedBy: .newlines).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        return l.indices.map { nota(consulta, em: l[$0..<min($0 + 3, l.count)].joined(separator: " ")) }.max() ?? 0
    }

    /// Pedaço do texto em volta do ponto mais parecido com a consulta.
    public static func trecho(_ consulta: String, em texto: String, tamanho: Int = 220) -> String {
        let linhas = texto.components(separatedBy: .newlines).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        let melhor = linhas.max { nota(consulta, em: $0) < nota(consulta, em: $1) } ?? ""
        let limpa = melhor.trimmingCharacters(in: .whitespaces)
        guard limpa.count > tamanho else { return limpa }
        var inicio = limpa.startIndex
        for t in termos(consulta) {
            if let f = limpa.range(of: t, options: [.caseInsensitive, .diacriticInsensitive]) {
                inicio = limpa.index(f.lowerBound, offsetBy: -60, limitedBy: limpa.startIndex) ?? limpa.startIndex; break
            }
        }
        return (inicio > limpa.startIndex ? "…" : "") + limpa[inicio...].prefix(tamanho) + "…"
    }
}

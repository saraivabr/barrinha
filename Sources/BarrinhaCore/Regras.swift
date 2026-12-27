import Foundation

/// Uma regra do dono. Fica em JSON, fora do app: mudar regra não exige recompilar.
public struct Regra: Codable, Equatable {
    public var nome: String
    public var padrao: String
    public var motivo: String
    /// Só vale quando o texto também fala disto.
    public var contexto: String?
    /// Não vale quando o texto fala disto.
    public var exceto: String?
    /// Se houver, o padrão captura um valor em dinheiro e só reclama abaixo deste mínimo.
    public var minimo: Double?

    public init(nome: String, padrao: String, motivo: String, contexto: String? = nil, exceto: String? = nil, minimo: Double? = nil) {
        self.nome = nome; self.padrao = padrao; self.motivo = motivo
        self.contexto = contexto; self.exceto = exceto; self.minimo = minimo
    }
}

public struct Violacao: Equatable { public var regra: Regra; public var trecho: String }

public enum Regras {
    public static func violacoes(em texto: String, regras: [Regra]) -> [Violacao] {
        func fala(_ p: String?) -> Bool? {
            p.map { texto.range(of: $0, options: [.regularExpression, .caseInsensitive]) != nil }
        }
        return regras.flatMap { r -> [Violacao] in
            guard !r.padrao.isEmpty, fala(r.contexto) != false, fala(r.exceto) != true,
                  let re = try? NSRegularExpression(pattern: r.padrao, options: .caseInsensitive) else { return [] }
            return re.matches(in: texto, range: NSRange(texto.startIndex..., in: texto)).compactMap { m in
                guard let f = Range(m.range, in: texto) else { return nil }
                if let min = r.minimo {
                    guard m.numberOfRanges > 1, let g = Range(m.range(at: 1), in: texto),
                          let v = valor(String(texto[g])), v < min else { return nil }
                }
                return Violacao(regra: r, trecho: String(texto[f]).trimmingCharacters(in: .whitespaces))
            }
        }
    }

    /// "1.997,50" e "1,997.50" -> 1997.5. O último separador é o decimal, a não ser que venham três dígitos depois dele.
    static func valor(_ s: String) -> Double? {
        let t = s.trimmingCharacters(in: CharacterSet(charactersIn: ".,"))
        guard let i = t.lastIndex(where: { ".,".contains($0) }) else { return Double(t) }
        let fim = t[t.index(after: i)...], inteiro = t[..<i].filter(\.isNumber)
        let milhar = fim.count == 3 && !t[..<i].contains { ".,".contains($0) && $0 != t[i] }
        return Double(milhar ? inteiro + fim : inteiro + "." + fim)
    }
}

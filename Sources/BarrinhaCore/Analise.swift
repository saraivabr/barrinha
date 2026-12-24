import Foundation

public enum Analise {
    /// Links web e e-mails. Outros esquemas (file:, javascript:, apps) ficam de fora de propósito.
    public static func links(em texto: String) -> [URL] {
        guard let d = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) else { return [] }
        let r = NSRange(texto.startIndex..., in: texto)
        var vistos = Set<URL>()
        return d.matches(in: texto, range: r).compactMap(\.url).filter {
            ["http", "https", "mailto"].contains($0.scheme?.lowercased() ?? "") && vistos.insert($0).inserted
        }
    }

    /// Caminho de um arquivo que existe de verdade no disco.
    public static func arquivo(em texto: String) -> URL? {
        var t = texto.trimmingCharacters(in: .whitespacesAndNewlines)
        t = t.trimmingCharacters(in: CharacterSet(charactersIn: "\"'`"))
        guard !t.contains("\n") else { return nil }
        if t.hasPrefix("file://"), let u = URL(string: t) { t = u.path }
        guard t.hasPrefix("/") || t.hasPrefix("~/") else { return nil }
        for c in [t, t.replacingOccurrences(of: "\\ ", with: " ")] {
            let p = (c as NSString).expandingTildeInPath
            if p != "/", FileManager.default.fileExists(atPath: p) { return URL(fileURLWithPath: p) }
        }
        return nil
    }

    /// `modelo` usa *** no lugar do texto buscado.
    public static func urlBusca(_ texto: String, modelo: String) -> URL? {
        var ok = CharacterSet.alphanumerics
        ok.insert(charactersIn: "-._~")
        guard modelo.contains("***"),
              let q = texto.trimmingCharacters(in: .whitespacesAndNewlines).addingPercentEncoding(withAllowedCharacters: ok)
        else { return nil }
        return URL(string: modelo.replacingOccurrences(of: "***", with: q))
    }

    /// Tira o "$ " copiado de tutoriais.
    public static func comando(_ texto: String) -> String {
        texto.trimmingCharacters(in: .whitespacesAndNewlines).components(separatedBy: .newlines)
            .map { $0.hasPrefix("$ ") ? String($0.dropFirst(2)) : $0 }.joined(separator: "\n")
    }

    public static func palavraUnica(_ texto: String) -> String? {
        let t = texto.trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
        guard !t.isEmpty, t.count <= 40, t.rangeOfCharacter(from: .whitespacesAndNewlines) == nil,
              t.rangeOfCharacter(from: CharacterSet(charactersIn: "/@:._0123456789")) == nil else { return nil }
        return t
    }

    public static func transformar(_ texto: String, _ acao: Acao) -> String {
        let br = Locale(identifier: "pt_BR")
        switch acao {
        case .maiusculas: return texto.uppercased(with: br)
        case .minusculas: return texto.lowercased(with: br)
        case .capitalizar: return texto.capitalized(with: br)
        default: return texto
        }
    }

    /// Quais ações fazem sentido para esta seleção, na ordem escolhida pelo usuário.
    public static func acoes(para s: Selecao, ordem: [Acao], ligadas: Set<Acao>,
                             temErro: Bool, podeColar: Bool) -> [Acao] {
        let vazio = s.texto.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        return ordem.filter { a in
            guard ligadas.contains(a) else { return false }
            switch a {
            case .colar, .colarSemFormato: return s.editavel && podeColar
            case .recortar: return !vazio && s.editavel
            case .ortografia: return s.editavel && temErro
            case .abrirLink, .abrirNoNavegador:
                return links(em: s.texto).contains { a == .abrirLink || $0.scheme != "mailto" }
            case .mostrarArquivo: return arquivo(em: s.texto) != nil
            case .dicionario: return palavraUnica(s.texto) != nil
            default: return !vazio
            }
        }
    }
}

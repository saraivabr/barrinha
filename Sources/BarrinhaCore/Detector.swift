import Foundation

/// O que a seleção é. A ordem de checagem importa: segredo vem sempre primeiro.
public enum Tipo: Equatable {
    case segredo, violaRegra(Int), telefone(String), perfil(String), erro, comando, promessa, prosa, curto
}

public enum Detector {
    static func casa(_ p: String, _ t: String) -> Bool {
        t.range(of: p, options: [.regularExpression, .caseInsensitive]) != nil
    }

    public static func tipo(_ texto: String, regras: [Regra] = []) -> Tipo {
        let t = texto.trimmingCharacters(in: .whitespacesAndNewlines)
        if Segredos.contem(t) { return .segredo }
        let v = Regras.violacoes(em: t, regras: regras).count
        if v > 0 { return .violaRegra(v) }
        if let f = telefone(t) { return .telefone(f) }
        if casa(#"^@[A-Za-z0-9_][A-Za-z0-9_.]{1,29}$"#, t) { return .perfil(String(t.dropFirst())) }
        if casa(#"(\b\w*(Error|Exception)\b:|^error:|\bfatal:|traceback \(most recent|command not found|permission denied|exit code [1-9]|ECONNREFUSED|ENOENT|npm ERR!)"#, t) { return .erro }
        if Comando.parece(t) { return .comando }
        if promessa(t) { return .promessa }
        return t.count >= 25 ? .prosa : .curto
    }

    /// Só celular ou fixo brasileiro com DDD. Devolve com o 55 na frente.
    public static func telefone(_ t: String) -> String? {
        guard casa(#"^[+()\d\s.\-]{10,22}$"#, t), !casa(#"\d{4}-\d{2}-\d{2}"#, t),
              !casa(#"^\d{3}\.\d{3}\.\d{3}-\d{2}$"#, t) else { return nil }
        var d = t.filter(\.isASCII).filter(\.isNumber)
        if d.hasPrefix("55"), d.count >= 12 { d = String(d.dropFirst(2)) }
        // Celular tem 11 dígitos com 9 depois do DDD; sem isso, CPF viraria telefone.
        let ok = (d.count == 11 && Array(d)[2] == "9") || (d.count == 10 && "2345".contains(Array(d)[2]))
        guard ok, !d.hasPrefix("0"), Array(d)[1] != "0" else { return nil }
        return "55" + d
    }

    static func promessa(_ t: String) -> Bool {
        let verbo = #"\b(te|lhe|vou|vamos|já|ja)\s+(mando|envio|ligo|passo|entrego|respondo|aviso|retorno|mandar|enviar|ligar|passar|entregar|responder|avisar|retornar|fazer)\b|\b(mando|envio|entrego|retorno)\b"#
        let prazo = #"\b(hoje|amanhã|amanha|segunda|terça|terca|quarta|quinta|sexta|sábado|sabado|domingo|semana que vem|mês que vem|até|ate|dia \d{1,2}|\d{1,2}/\d{1,2}|\d{1,2}h)\b"#
        return t.count < 600 && casa(verbo, t) && casa(prazo, t)
    }
}

public enum Segredos {
    // Formatos conhecidos + "senha: xxx". Falso positivo só mascara; falso negativo vaza.
    static let padroes = [
        #"-----BEGIN [A-Z ]*PRIVATE KEY-----[\s\S]*?(-----END [A-Z ]*PRIVATE KEY-----|$)"#,
        #"\bsk[-_][A-Za-z0-9_\-]{16,}"#,
        #"\b(ghp|gho|ghs|ghu|github_pat|glpat|xox[abpros]|pk_live|rk_live|whsec)[-_][A-Za-z0-9_\-]{12,}"#,
        #"\b(AKIA|ASIA)[A-Z0-9]{16}\b"#, #"\bAIza[A-Za-z0-9_\-]{30,}"#, #"\bEAA[A-Za-z0-9]{30,}"#,
        #"\beyJ[A-Za-z0-9_\-]{10,}\.[A-Za-z0-9_\-]{10,}\.[A-Za-z0-9_\-]*"#,
        #"(?i)(?<=://)[^\s:/@]+:[^\s@]+(?=@)"#,
        #"(?i)\b(senha|password|passwd|secret|token|api[_\- ]?key|chave)\b["']?\s*[:=]\s*["']?[^\s"']{6,}"#,
    ]

    public static func contem(_ t: String) -> Bool {
        if padroes.contains(where: { t.range(of: $0, options: .regularExpression) != nil }) { return true }
        // Sequência única, longa e variada: cara de chave, não de palavra, caminho ou link.
        guard (20...200).contains(t.count), t.range(of: #"^[A-Za-z0-9_\-+=]+$"#, options: .regularExpression) != nil,
              t.contains(where: \.isUppercase), t.contains(where: \.isLowercase) else { return false }
        return t.filter(\.isNumber).count >= 3
    }

    public static func mascarar(_ t: String) -> String {
        var s = t
        for p in padroes { s = s.replacingOccurrences(of: p, with: "[segredo oculto]", options: .regularExpression) }
        return contem(s) && !s.contains(" ") ? "[segredo oculto]" : s
    }

    public static func resumo(_ t: String) -> String { t.count > 12 ? "••••••••" + t.suffix(4) : "••••••••" }
}

public enum Comando {
    public struct Risco: Equatable { public var texto: String; public var grave: Bool }

    public static func parece(_ t: String) -> Bool {
        let l = Analise.comando(t)
        guard l.count < 2000 else { return false }
        return t.hasPrefix("$ ") || l.range(of: #"^(sudo|git|npm|npx|pnpm|yarn|brew|docker|ssh|scp|rsync|curl|wget|rm|mv|cp|chmod|chown|kill|pkill|python3?|pip3?|node|swift|aws|gh|openclaw|systemctl|launchctl|defaults|ffmpeg|cd|mkdir|cat|ls|find|grep|sed)\s+[\-./~\w"'$]"#, options: .regularExpression) != nil
            && l.range(of: #"[.!?]\s+[A-ZÀ-Ú]"#, options: .regularExpression) == nil
    }

    /// Checagem local e imediata; a explicação completa vem da IA.
    public static func riscos(_ cmd: String) -> [Risco] {
        let t: [(String, String, Bool)] = [
            (#"\brm\s+(-\w+\s+)*"#, "Apaga arquivos sem passar pela Lixeira", true),
            (#"\b(curl|wget)\b[^\n]*\|\s*(sudo\s+)?(ba|z)?sh\b"#, "Baixa um script da internet e roda na hora", true),
            (#"\bgit\s+(reset\s+--hard|clean\s+-\w*f|checkout\s+--\s|restore\s)"#, "Descarta alterações não salvas no Git", true),
            (#"\bgit\s+push\b[^\n]*(--force|-f)\b"#, "Sobrescreve o histórico no servidor", true),
            (#"\b(dd|mkfs\S*|diskutil\s+erase\w*)\b"#, "Mexe direto no disco", true),
            (#"(?i)\b(drop|truncate)\s+(table|database)\b|\bdelete\s+from\b"#, "Apaga dados do banco", true),
            (#"\baws\b[^\n]*\b(delete|terminate|rm|remove)\S*"#, "Remove recursos na AWS", true),
            (#"\bsudo\b"#, "Roda como administrador", false),
            (#"\b(kill(all)?|pkill)\b"#, "Encerra programas abertos", false),
            (#"\bchmod\b|\bchown\b"#, "Muda permissões de arquivos", false),
            (#"(?<![>&\d])>(?![>&])\s*[^\s&]"#, "Substitui o conteúdo de um arquivo", false),
            (#"\b(ssh|scp|rsync)\b"#, "Age em outro computador", false),
            (#"\bgit\s+push\b"#, "Envia para o repositório remoto", false),
        ]
        return t.filter { cmd.range(of: $0.0, options: .regularExpression) != nil }.map { Risco(texto: $0.1, grave: $0.2) }
    }
}

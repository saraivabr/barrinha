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

    /// Celular ou fixo brasileiro com DDD, número dos EUA e do Canadá no formato 3-3-4, ou qualquer país com "+".
    /// Devolve com o código do país na frente.
    public static func telefone(_ t: String) -> String? {
        // O agrupamento separa (212) 555-0123, dos EUA, de (21) 2555-0123, do Brasil.
        if casa(#"^(\+?1[\s.\-]?)?(\([2-9]\d{2}\)\s?|[2-9]\d{2}[\s.\-])[2-9]\d{2}[\s.\-]\d{4}$"#, t) {
            return "1" + t.filter(\.isNumber).suffix(10)
        }
        if t.hasPrefix("+"), !casa(#"^\+\s?55"#, t), casa(#"^\+[1-9][()\d\s.\-]{6,20}$"#, t) {
            let d = t.filter(\.isNumber)
            return (8...15).contains(d.count) ? d : nil
        }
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
        let verb = #"\b(i['’]ll|i will|we['’]ll|we will|i['’]m going to|we['’]re going to|let me)\s+(?!not\b|never\b)(\w+\s+){0,2}?(send|e-?mail|call|text|message|share|deliver|reply|respond|get back|follow up|finish|submit|pay|ship|bring|let you know|have it|be there|be back|be home|write|review|check|confirm|update|return|fix|book|schedule|prepare)\b"#
        let when = #"\b(today|tonight|tomorrow|(mon|tues|wednes|thurs|fri|satur|sun)day|(this|next) (week|month|morning|afternoon|evening)|end of (the )?(day|week|month)|eod|noon|in (an?|\d+) (minutes?|hours?|days?|weeks?)|\d{1,2}(:\d{2})?\s?(am|pm)|\d{1,2}/\d{1,2})\b"#
        return t.count < 600 && ((casa(verbo, t) && casa(prazo, t)) || (casa(verb, t) && casa(when, t)))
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
        #"(?i)\b(senha|password|passwd|passcode|passphrase|pwd|secret|token|(api|access|private)[_\- ]?key|chave)\b["']?\s*[:=]\s*["']?[^\s"']{6,}"#,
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
        for p in padroes { s = s.replacingOccurrences(of: p, with: L("[segredo oculto]", "[hidden secret]"), options: .regularExpression) }
        return contem(s) && !s.contains(" ") ? L("[segredo oculto]", "[hidden secret]") : s
    }

    public static func resumo(_ t: String) -> String { t.count > 12 ? "••••••••" + t.suffix(4) : "••••••••" }
}

public enum Comando {
    public struct Risco: Equatable { public var texto: String; public var grave: Bool }

    public static func parece(_ t: String) -> Bool {
        let l = Analise.comando(t)
        guard l.count < 2000 else { return false }
        // Em inglês, estes nomes também são palavras: "find the best price" não é um comando.
        if l.range(of: #"^(find|cat|kill|node|swift)\s+(the|an?|me|my|your|his|her|their|our|us|out|some|this|that|these|those|it|is|was|and|or|who|what|where|how|two|people|someone|something|time)\b"#, options: .regularExpression) != nil { return false }
        return t.hasPrefix("$ ") || l.range(of: #"^(sudo|git|npm|npx|pnpm|yarn|brew|docker|ssh|scp|rsync|curl|wget|rm|mv|cp|chmod|chown|kill|pkill|python3?|pip3?|node|swift|aws|gh|openclaw|systemctl|launchctl|defaults|ffmpeg|cd|mkdir|cat|ls|find|grep|sed)\s+[\-./~\w"'$]"#, options: .regularExpression) != nil
            && l.range(of: #"[.!?]\s+[A-ZÀ-Ú]"#, options: .regularExpression) == nil
    }

    /// Checagem local e imediata; a explicação completa vem da IA.
    public static func riscos(_ cmd: String) -> [Risco] {
        let t: [(String, String, Bool)] = [
            (#"\brm\s+(-\w+\s+)*"#, L("Apaga arquivos sem passar pela Lixeira", "Deletes files without using the Trash"), true),
            (#"\b(curl|wget)\b[^\n]*\|\s*(sudo\s+)?(ba|z)?sh\b"#, L("Baixa um script da internet e roda na hora", "Downloads a script and runs it right away"), true),
            (#"\bgit\s+(reset\s+--hard|clean\s+-\w*f|checkout\s+--\s|restore\s)"#, L("Descarta alterações não salvas no Git", "Discards uncommitted Git changes"), true),
            (#"\bgit\s+push\b[^\n]*(--force|-f)\b"#, L("Sobrescreve o histórico no servidor", "Overwrites the history on the server"), true),
            (#"\b(dd|mkfs\S*|diskutil\s+erase\w*)\b"#, L("Mexe direto no disco", "Writes directly to the disk"), true),
            (#"(?i)\b(drop|truncate)\s+(table|database)\b|\bdelete\s+from\b"#, L("Apaga dados do banco", "Deletes database data"), true),
            (#"\baws\b[^\n]*\b(delete|terminate|rm|remove)\S*"#, L("Remove recursos na AWS", "Removes AWS resources"), true),
            (#"\bsudo\b"#, L("Roda como administrador", "Runs as administrator"), false),
            (#"\b(kill(all)?|pkill)\b"#, L("Encerra programas abertos", "Quits running programs"), false),
            (#"\bchmod\b|\bchown\b"#, L("Muda permissões de arquivos", "Changes file permissions"), false),
            (#"(?<![>&\d])>(?![>&])\s*[^\s&]"#, L("Substitui o conteúdo de um arquivo", "Replaces the contents of a file"), false),
            (#"\b(ssh|scp|rsync)\b"#, L("Age em outro computador", "Acts on another computer"), false),
            (#"\bgit\s+push\b"#, L("Envia para o repositório remoto", "Sends to the remote repository"), false),
        ]
        return t.filter { cmd.range(of: $0.0, options: .regularExpression) != nil }.map { Risco(texto: $0.1, grave: $0.2) }
    }
}

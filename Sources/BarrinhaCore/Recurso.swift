import Foundation

/// As 15 ferramentas do painel ✦, já na ordem e nos grupos em que aparecem.
public enum Recurso: String, CaseIterable, Identifiable {
    case agente, destino, laco, fazIgual, promessa
    case reel, ouvir, dedo, jaFalei
    case guardiao, pessoa, tempo, cofre
    case ensaio, bastao

    public enum Grupo: String, CaseIterable, Identifiable {
        case trabalho = "Trabalho", conteudo = "Conteúdo", memoria = "Memória e proteção", comando = "Comando e IA"
        public var id: String { rawValue }
        public var recursos: [Recurso] { Recurso.allCases.filter { $0.grupo == self } }
    }

    public var id: String { rawValue }

    public var grupo: Grupo {
        switch self {
        case .agente, .destino, .laco, .fazIgual, .promessa: return .trabalho
        case .reel, .ouvir, .dedo, .jaFalei: return .conteudo
        case .guardiao, .pessoa, .tempo, .cofre: return .memoria
        case .ensaio, .bastao: return .comando
        }
    }

    private var ficha: (String, String, String) {
        switch self {
        case .agente: return ("Manda pro agente", "paperplane.fill", "Vira tarefa, com o link e o app de origem")
        case .destino: return ("Destino certo", "arrow.triangle.branch", "O que dá para fazer com isto")
        case .laco: return ("Laço", "lasso", "Junta trechos de vários apps em um pedido")
        case .fazIgual: return ("Faz igual", "wand.and.stars", "Repete a mudança que você fez à mão")
        case .promessa: return ("Promessa", "bell.fill", "Transforma o combinado em lembrete")
        case .reel: return ("Vira Reel", "film.fill", "Gancho, roteiro falado e b-roll")
        case .ouvir: return ("Ouvir antes", "waveform", "Na sua voz, com os trechos que travam")
        case .dedo: return ("Teste do dedo", "hand.point.up.left.fill", "Onde a pessoa para de ler")
        case .jaFalei: return ("Já falei disso?", "quote.bubble.fill", "Procura nos seus roteiros e legendas")
        case .guardiao: return ("Guardião", "checkmark.shield.fill", "Confere com as suas regras")
        case .pessoa: return ("Raio-X", "person.fill.viewfinder", "Quem é e o que ficou pendente")
        case .tempo: return ("Máquina do tempo", "clock.arrow.circlepath", "Onde você já viu isto")
        case .cofre: return ("Cofre", "lock.fill", "Guarda senhas e cola mascarado")
        case .ensaio: return ("Ensaio", "testtube.2", "O que o comando faz, antes de rodar")
        case .bastao: return ("Passa o bastão", "figure.run", "Resumo para continuar em outra IA")
        }
    }
    public var titulo: String { ficha.0 }
    public var simbolo: String { ficha.1 }
    public var descricao: String { ficha.2 }

    /// O cofre abre sem seleção; o resto precisa de texto.
    public func disponivel(para texto: String) -> Bool { self == .cofre || !texto.isEmpty }
}

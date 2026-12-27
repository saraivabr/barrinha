import Foundation

/// As 15 ferramentas do painel ✦, já na ordem e nos grupos em que aparecem.
public enum Recurso: String, CaseIterable, Identifiable {
    case agente, destino, laco, fazIgual, promessa
    case reel, ouvir, dedo, jaFalei
    case guardiao, pessoa, tempo, cofre
    case ensaio, bastao

    public enum Grupo: String, CaseIterable, Identifiable {
        case trabalho, conteudo, memoria, comando
        public var id: String { rawValue }
        public var titulo: String {
            switch self {
            case .trabalho: return L("Trabalho", "Work")
            case .conteudo: return L("Conteúdo", "Content")
            case .memoria: return L("Memória e proteção", "Memory and protection")
            case .comando: return L("Comando e IA", "Commands and AI")
            }
        }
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
        case .agente: return (L("Manda pro agente", "Send to agent"), "paperplane.fill", L("Vira tarefa, com o link e o app de origem", "Becomes a task, with the link and source app"))
        case .destino: return (L("Destino certo", "Right place"), "arrow.triangle.branch", L("O que dá para fazer com isto", "What you can do with this"))
        case .laco: return (L("Laço", "Lasso"), "lasso", L("Junta trechos de vários apps em um pedido", "Gathers pieces from several apps into one request"))
        case .fazIgual: return (L("Faz igual", "Do the same"), "wand.and.stars", L("Repete a mudança que você fez à mão", "Repeats the change you made by hand"))
        case .promessa: return (L("Promessa", "Promise"), "bell.fill", L("Transforma o combinado em lembrete", "Turns what you agreed to into a reminder"))
        case .reel: return (L("Vira Reel", "Make a Reel"), "film.fill", L("Gancho, roteiro falado e b-roll", "Hook, spoken script and b-roll"))
        case .ouvir: return (L("Ouvir antes", "Hear it first"), "waveform", L("Na sua voz, com os trechos que travam", "In your voice, with the parts that stumble"))
        case .dedo: return (L("Teste do dedo", "Thumb test"), "hand.point.up.left.fill", L("Onde a pessoa para de ler", "Where people stop reading"))
        case .jaFalei: return (L("Já falei disso?", "Said it before?"), "quote.bubble.fill", L("Procura nos seus roteiros e legendas", "Searches your scripts and captions"))
        case .guardiao: return (L("Guardião", "Guardian"), "checkmark.shield.fill", L("Confere com as suas regras", "Checks against your rules"))
        case .pessoa: return (L("Raio-X", "X-ray"), "person.fill.viewfinder", L("Quem é e o que ficou pendente", "Who they are and what is pending"))
        case .tempo: return (L("Máquina do tempo", "Time machine"), "clock.arrow.circlepath", L("Onde você já viu isto", "Where you have seen this before"))
        case .cofre: return (L("Cofre", "Vault"), "lock.fill", L("Guarda senhas e cola mascarado", "Keeps passwords and pastes them hidden"))
        case .ensaio: return (L("Ensaio", "Rehearsal"), "testtube.2", L("O que o comando faz, antes de rodar", "What the command does, before you run it"))
        case .bastao: return (L("Passa o bastão", "Pass the baton"), "figure.run", L("Resumo para continuar em outra IA", "A summary to continue in another AI"))
        }
    }
    public var titulo: String { ficha.0 }
    public var simbolo: String { ficha.1 }
    public var descricao: String { ficha.2 }

    /// O cofre abre sem seleção; o resto precisa de texto.
    public func disponivel(para texto: String) -> Bool { self == .cofre || !texto.isEmpty }
}

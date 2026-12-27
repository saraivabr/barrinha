import ApplicationServices
import BarrinhaCore
import SwiftUI

struct TelaDeAjustes: View {
    @ObservedObject var a = Ajustes.shared
    @State var aba = 0
    @State private var permitido = AXIsProcessTrusted()
    private let relogio = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        TabView(selection: $aba) {
            geral.tabItem { Label(L("Geral", "General"), systemImage: "gearshape") }.tag(0)
            acoes.tabItem { Label(L("Ações", "Actions"), systemImage: "square.grid.2x2") }.tag(1)
            ias.tabItem { Label(L("IAs", "AIs"), systemImage: "arrow.up.message") }.tag(2)
            apps.tabItem { Label("Apps", systemImage: "nosign") }.tag(3)
        }
        .frame(width: 460, height: 470)
        .onReceive(relogio) { _ in permitido = AXIsProcessTrusted() }
    }

    private var geral: some View {
        Form {
            Section(L("Permissão", "Permission")) {
                HStack {
                    Label(permitido ? L("Acessibilidade liberada", "Accessibility is on") : L("Falta liberar a Acessibilidade", "Accessibility is off"),
                          systemImage: permitido ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .foregroundStyle(permitido ? .green : .orange)
                    Spacer()
                    if !permitido {
                        Button(L("Liberar…", "Turn on…")) {
                            NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
                        }
                    }
                }
            }
            Section {
                Toggle(L("Aparecer ao selecionar texto", "Show when I select text"), isOn: $a.ativo)
                Toggle(L("Abrir ao iniciar o Mac", "Open at login"), isOn: Binding(get: { a.abreNoLogin }, set: { a.abreNoLogin = $0 }))
                LabeledContent(L("Chamar pelo teclado", "Keyboard shortcut"), value: "⌃⌥P")
            }
            Section {
                Picker("Terminal", selection: $a.terminalID) {
                    ForEach(Ajustes.terminais.filter { Ajustes.instalado($0.id) }, id: \.id) { Text($0.nome).tag($0.id) }
                }
                Picker(L("Traduzir para", "Translate to"), selection: $a.idioma) {
                    Text(L("Português", "Portuguese")).tag("pt"); Text(L("Inglês", "English")).tag("en"); Text(L("Espanhol", "Spanish")).tag("es")
                }
                LabeledContent(L("Regras do Guardião", "Guardian rules")) {
                    Button(L("Editar…", "Edit…")) {
                        NSWorkspace.shared.open([Pasta.regras], withApplicationAt: URL(fileURLWithPath: "/System/Applications/TextEdit.app"),
                                                configuration: NSWorkspace.OpenConfiguration())
                    }
                }
                TextField(L("Busca (*** = texto)", "Search (*** = text)"), text: $a.busca)
            }
        }
        .formStyle(.grouped)
    }

    private var acoes: some View {
        VStack(alignment: .leading) {
            Text(L("Marque o que aparece na barra e arraste para mudar a ordem.", "Check what appears in the bar and drag to change the order.")).foregroundStyle(.secondary)
            List {
                ForEach(a.ordem) { x in
                    Toggle(isOn: Binding(get: { a.ligadas.contains(x) },
                                         set: { if $0 { a.ligadas.insert(x) } else { a.ligadas.remove(x) } })) {
                        Label(x.titulo, systemImage: x.simbolo)
                    }
                }
                .onMove { a.ordem.move(fromOffsets: $0, toOffset: $1) }
            }
        }
        .padding()
    }

    private var ias: some View {
        Form {
            Section {
                ForEach(Assistente.allCases) { x in
                    Toggle(isOn: Binding(get: { a.assistentes.contains(x) },
                                         set: { if $0 { a.assistentes.insert(x) } else { a.assistentes.remove(x) } })) {
                        HStack {
                            IconeDaIA(a: x)
                            Text(x.titulo)
                            Spacer()
                            if Entrega.app(x) == nil { Text(L("Navegador", "Browser")).foregroundStyle(.secondary) } else {
                                Picker(L("Onde abrir o \(x.titulo)", "Where to open \(x.titulo)"), selection: Binding(
                                    get: { a.noNavegador.contains(x) },
                                    set: { if $0 { a.noNavegador.insert(x) } else { a.noNavegador.remove(x) } })) {
                                    Text("App").tag(false); Text(L("Navegador", "Browser")).tag(true)
                                }
                                .labelsHidden().fixedSize()
                            }
                        }
                    }
                }
            } footer: {
                Text(L("O texto vai para a conta em que você já entrou e espera o seu Enter. Com uma só IA ligada, o botão manda direto para ela.", "The text goes to the account you are already signed in to and waits for you to press Enter. With only one AI on, the button sends straight to it."))
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }

    private var apps: some View {
        VStack(alignment: .leading) {
            Text(L("A barra não aparece sozinha nestes apps. O atalho continua funcionando.", "The bar does not show up by itself in these apps. The shortcut still works.")).foregroundStyle(.secondary)
            List {
                ForEach(a.appsExcluidos, id: \.self) { id in
                    HStack {
                        Text(NSWorkspace.shared.urlForApplication(withBundleIdentifier: id)?
                            .deletingPathExtension().lastPathComponent ?? id)
                        Spacer()
                        Button(L("Remover", "Remove")) { a.appsExcluidos.removeAll { $0 == id } }
                    }
                }
            }
            Button(L("Adicionar app…", "Add app…")) {
                let p = NSOpenPanel()
                p.directoryURL = URL(fileURLWithPath: "/Applications")
                p.allowedContentTypes = [.application]
                if p.runModal() == .OK, let u = p.url, let id = Bundle(url: u)?.bundleIdentifier,
                   !a.appsExcluidos.contains(id) { a.appsExcluidos.append(id) }
            }
        }
        .padding()
    }
}

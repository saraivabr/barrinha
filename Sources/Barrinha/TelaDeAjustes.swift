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
            geral.tabItem { Label("Geral", systemImage: "gearshape") }.tag(0)
            acoes.tabItem { Label("Ações", systemImage: "square.grid.2x2") }.tag(1)
            ias.tabItem { Label("IAs", systemImage: "arrow.up.message") }.tag(2)
            apps.tabItem { Label("Apps", systemImage: "nosign") }.tag(3)
        }
        .frame(width: 460, height: 470)
        .onReceive(relogio) { _ in permitido = AXIsProcessTrusted() }
    }

    private var geral: some View {
        Form {
            Section("Permissão") {
                HStack {
                    Label(permitido ? "Acessibilidade liberada" : "Falta liberar a Acessibilidade",
                          systemImage: permitido ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .foregroundStyle(permitido ? .green : .orange)
                    Spacer()
                    if !permitido {
                        Button("Liberar…") {
                            NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
                        }
                    }
                }
            }
            Section {
                Toggle("Aparecer ao selecionar texto", isOn: $a.ativo)
                Toggle("Abrir ao iniciar o Mac", isOn: Binding(get: { a.abreNoLogin }, set: { a.abreNoLogin = $0 }))
                LabeledContent("Chamar pelo teclado", value: "⌃⌥P")
            }
            Section {
                Picker("Terminal", selection: $a.terminalID) {
                    ForEach(Ajustes.terminais.filter { Ajustes.instalado($0.id) }, id: \.id) { Text($0.nome).tag($0.id) }
                }
                Picker("Traduzir para", selection: $a.idioma) {
                    Text("Português").tag("pt"); Text("Inglês").tag("en"); Text("Espanhol").tag("es")
                }
                LabeledContent("Regras do Guardião") {
                    Button("Editar…") {
                        NSWorkspace.shared.open([Pasta.regras], withApplicationAt: URL(fileURLWithPath: "/System/Applications/TextEdit.app"),
                                                configuration: NSWorkspace.OpenConfiguration())
                    }
                }
                TextField("Busca (*** = texto)", text: $a.busca)
            }
        }
        .formStyle(.grouped)
    }

    private var acoes: some View {
        VStack(alignment: .leading) {
            Text("Marque o que aparece na barra e arraste para mudar a ordem.").foregroundStyle(.secondary)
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
                            if Entrega.app(x) == nil { Text("Navegador").foregroundStyle(.secondary) } else {
                                Picker("Onde abrir o \(x.titulo)", selection: Binding(
                                    get: { a.noNavegador.contains(x) },
                                    set: { if $0 { a.noNavegador.insert(x) } else { a.noNavegador.remove(x) } })) {
                                    Text("App").tag(false); Text("Navegador").tag(true)
                                }
                                .labelsHidden().fixedSize()
                            }
                        }
                    }
                }
            } footer: {
                Text("O texto vai para a conta em que você já entrou e espera o seu Enter. Com uma só IA ligada, o botão manda direto para ela.")
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }

    private var apps: some View {
        VStack(alignment: .leading) {
            Text("A barra não aparece sozinha nestes apps. O atalho continua funcionando.").foregroundStyle(.secondary)
            List {
                ForEach(a.appsExcluidos, id: \.self) { id in
                    HStack {
                        Text(NSWorkspace.shared.urlForApplication(withBundleIdentifier: id)?
                            .deletingPathExtension().lastPathComponent ?? id)
                        Spacer()
                        Button("Remover") { a.appsExcluidos.removeAll { $0 == id } }
                    }
                }
            }
            Button("Adicionar app…") {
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

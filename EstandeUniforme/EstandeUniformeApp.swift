import SwiftData
import SwiftUI

@main
struct EstandeUniformeApp: App {
    private let captura = CapturaTela.atual

    var body: some Scene {
        WindowGroup {
            Group {
                if let captura {
                    CapturaHospedeira(tela: captura)
                } else {
                    ConteudoPrincipal()
                }
            }
            .environment(\.locale, Locale(identifier: "pt_BR"))
        }
        .modelContainer(for: [Amostra.self, Medicao.self], inMemory: captura != nil)
    }
}

struct ConteudoPrincipal: View {
    var rascunho = RascunhoMedicao()
    @State private var aba: Int

    init(abaInicial: Int = 0, rascunho: RascunhoMedicao = RascunhoMedicao()) {
        self.rascunho = rascunho
        _aba = State(initialValue: abaInicial)
    }

    var body: some View {
        TabView(selection: $aba) {
            AbaAvaliar(rascunho: rascunho)
                .tabItem {
                    Label("Avaliar", systemImage: "viewfinder")
                }
                .tag(0)
            NavigationStack {
                HistoricoView()
            }
            .tabItem {
                Label("Histórico", systemImage: "list.bullet.rectangle")
            }
            .tag(1)
        }
        .tint(CoresCampo.folha)
    }
}

enum Destino: Hashable {
    case realidadeAumentada(ConfiguracaoAmostra)
    case manual(ConfiguracaoAmostra)
    case resultado(UUID)
}

struct AbaAvaliar: View {
    var rascunho = RascunhoMedicao()
    @State private var caminho = NavigationPath()

    var body: some View {
        NavigationStack(path: $caminho) {
            TelaInicial(caminho: $caminho, rascunho: rascunho)
                .navigationDestination(for: Destino.self) { destino in
                    switch destino {
                    case .realidadeAumentada(let config):
                        MedicaoARTela(config: config, aoSalvar: abrirResultado)
                    case .manual(let config):
                        MedicaoManualTela(config: config, aoSalvar: abrirResultado)
                    case .resultado(let id):
                        ResultadosView(amostraID: id)
                    }
                }
        }
    }

    private func abrirResultado(_ id: UUID) {
        var novo = NavigationPath()
        novo.append(Destino.resultado(id))
        caminho = novo
    }
}

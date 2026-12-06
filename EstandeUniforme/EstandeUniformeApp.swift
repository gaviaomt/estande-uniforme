import SwiftData
import SwiftUI

@main
struct EstandeUniformeApp: App {
    var body: some Scene {
        WindowGroup {
            ConteudoPrincipal()
                .environment(\.locale, Locale(identifier: "pt_BR"))
        }
        .modelContainer(for: [Amostra.self, Medicao.self], inMemory: false)
    }
}

struct ConteudoPrincipal: View {
    var body: some View {
        TabView {
            AbaAvaliar()
                .tabItem {
                    Label("Avaliar", systemImage: "viewfinder")
                }
            NavigationStack {
                HistoricoView()
            }
            .tabItem {
                Label("Histórico", systemImage: "list.bullet.rectangle")
            }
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
    @State private var caminho = NavigationPath()

    var body: some View {
        NavigationStack(path: $caminho) {
            TelaInicial(caminho: $caminho)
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

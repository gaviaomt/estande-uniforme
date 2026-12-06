import SwiftData
import SwiftUI

@MainActor
enum PreviewDados {
    static let vazio: ModelContainer = fazerContainer(nome: "EstandePreviewVazio", comAmostra: false)
    static let cheio: ModelContainer = fazerContainer(nome: "EstandePreviewCheio", comAmostra: true)

    static var amostraID: UUID {
        let itens = (try? cheio.mainContext.fetch(FetchDescriptor<Amostra>())) ?? []
        return itens.first?.identificador ?? UUID()
    }

    private static func fazerContainer(nome: String, comAmostra: Bool) -> ModelContainer {
        let schema = Schema([Amostra.self, Medicao.self])
        let configuration = ModelConfiguration(nome, schema: schema, isStoredInMemoryOnly: true)
        guard let container = try? ModelContainer(for: schema, configurations: [configuration]) else {
            fatalError("Não foi possível abrir o arquivo de preview.")
        }
        guard comAmostra else { return container }
        let amostra = Amostra(
            nome: "Talhão norte",
            xrefCm: 30,
            espacamentoEntreLinhasCm: 45,
            origem: OrigemMedicao.camera,
            usouLiDAR: true
        )
        amostra.latitude = -15.78
        amostra.longitude = -47.93
        container.mainContext.insert(amostra)
        for (indice, cm) in [22.0, 28, 31, 14, 48, 27, 9, 33, 30, 55, 26].enumerated() {
            amostra.medicoes.append(Medicao(ordem: indice + 1, espacamentoCm: cm))
        }
        return container
    }
}

#Preview("Critério") {
    NavigationStack {
        CriterioView()
    }
    .environment(\.locale, Locale(identifier: "pt_BR"))
}

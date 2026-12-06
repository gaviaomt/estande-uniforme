import SwiftData
import SwiftUI

struct LinhaAmostra: View {
    let amostra: Amostra

    var body: some View {
        let resumo = amostra.resumo()
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(amostra.nome)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                Spacer(minLength: 8)
                SeloQualidade(qualidade: resumo.qualidade, compacto: true)
            }
            if !amostra.variedade.isEmpty, amostra.variedade.caseInsensitiveCompare(amostra.nome) != .orderedSame {
                Text(amostra.variedade)
                    .font(.subheadline)
                    .foregroundStyle(CoresCampo.folha)
            }
            Text(FormatoCampo.data(amostra.criadaEm))
                .font(.caption)
                .foregroundStyle(CoresCampo.tintaSuave)
            Text(subtitulo(amostra, resumo: resumo))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }

    private func subtitulo(_ amostra: Amostra, resumo: ResumoEstande) -> String {
        var partes: [String] = []
        if amostra.sementesInformadas > 0 {
            partes.append("\(FormatoCampo.numeroCSV(amostra.sementesInformadas, casas: 1)) sem./m")
        }
        if amostra.quantidadeLinhas > 1 {
            partes.append("\(amostra.quantidadeLinhas) linhas")
        }
        partes.append("Média \(FormatoCampo.cm(resumo.mediaCm)) cm")
        partes.append("\(FormatoCampo.percentual(resumo.percentualNormais)) normais")
        return partes.joined(separator: " · ")
    }
}

struct HistoricoView: View {
    @Environment(\.modelContext) private var contexto
    @Query(sort: \Amostra.criadaEm, order: .reverse) private var amostras: [Amostra]
    @State private var busca = ""
    @State private var apagando: Amostra?

    private var filtradas: [Amostra] {
        let termo = busca.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !termo.isEmpty else { return amostras }
        return amostras.filter {
            $0.nome.localizedCaseInsensitiveContains(termo)
                || $0.variedade.localizedCaseInsensitiveContains(termo)
        }
    }

    var body: some View {
        Group {
            if amostras.isEmpty {
                ContentUnavailableView(
                    "Nenhuma amostra",
                    systemImage: "leaf",
                    description: Text("As avaliações salvas aparecem aqui, com a data e a leitura do estande.")
                )
            } else if filtradas.isEmpty {
                ContentUnavailableView(
                    "Nada com esse nome",
                    systemImage: "magnifyingglass",
                    description: Text("Nenhuma amostra contém “\(busca)”.")
                )
            } else {
                lista
            }
        }
        .background(CoresCampo.fundo.ignoresSafeArea())
        .navigationTitle("Histórico")
        .searchable(text: $busca, prompt: "Buscar variedade")
        .confirmationDialog(
            "Apagar esta amostra?",
            isPresented: apagandoAberto,
            titleVisibility: .visible,
            presenting: apagando
        ) { amostra in
            Button("Apagar", role: .destructive) {
                contexto.delete(amostra)
                try? contexto.save()
                apagando = nil
            }
            Button("Cancelar", role: .cancel) { apagando = nil }
        } message: { amostra in
            Text("\(amostra.nome) sai deste iPhone. O CSV exportado antes continua com você.")
        }
    }

    private var lista: some View {
        List {
            Section {
                Text("\(filtradas.count) \(filtradas.count == 1 ? "amostra" : "amostras")")
                    .font(.caption)
                    .foregroundStyle(CoresCampo.tintaSuave)
                    .listRowBackground(Color.clear)
            }
            ForEach(filtradas) { amostra in
                NavigationLink {
                    ResultadosView(amostraID: amostra.identificador)
                } label: {
                    LinhaAmostra(amostra: amostra)
                }
                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                    Button(role: .destructive) {
                        apagando = amostra
                    } label: {
                        Label("Apagar", systemImage: "trash")
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
    }

    private var apagandoAberto: Binding<Bool> {
        Binding(get: { apagando != nil }, set: { if !$0 { apagando = nil } })
    }
}

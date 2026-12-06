import SwiftData
import SwiftUI

/// Telas abertas só quando o processo recebe `-capturaTela <nome>`.
/// Sem o argumento, o app segue o fluxo normal.
enum CapturaTela: String {
    case inicio
    case manual
    case resultado
    case historico
    case criterio

    static var atual: CapturaTela? {
        let argumentos = ProcessInfo.processInfo.arguments
        guard let indice = argumentos.firstIndex(of: "-capturaTela"),
              argumentos.indices.contains(indice + 1) else { return nil }
        return CapturaTela(rawValue: argumentos[indice + 1])
    }
}

struct CapturaHospedeira: View {
    let tela: CapturaTela

    @Environment(\.modelContext) private var contexto
    @State private var pronta = false
    @State private var amostraID: UUID?

    var body: some View {
        Group {
            if pronta {
                conteudo
            } else {
                CoresCampo.fundo.ignoresSafeArea()
            }
        }
        .task {
            if tela == .historico || tela == .resultado {
                amostraID = semear()
            }
            pronta = true
        }
    }

    @ViewBuilder
    private var conteudo: some View {
        switch tela {
        case .inicio:
            ConteudoPrincipal(rascunho: .captura)
        case .historico:
            ConteudoPrincipal(abaInicial: 1)
        case .criterio:
            NavigationStack {
                CriterioView()
            }
        case .manual:
            NavigationStack {
                MedicaoManualTela(
                    config: configuracaoExemplo,
                    espacamentosIniciaisPorLinha: [
                        [6.8, 7.2, 7.4, 3.1, 11.8],
                        [7.0, 6.5, 8.0, 7.1],
                        [7.3, 6.9, 12.5, 7.6]
                    ],
                    aoSalvar: { _ in }
                )
            }
        case .resultado:
            NavigationStack {
                if let amostraID {
                    ResultadosView(amostraID: amostraID)
                }
            }
        }
    }

    private var configuracaoExemplo: ConfiguracaoAmostra {
        let sementes = 14.0
        let xref = AvaliadorEstande.xrefCm(aPartirDePlantasPorMetro: sementes) ?? (100 / sementes)
        return ConfiguracaoAmostra(
            nome: "TMG 2383",
            xrefCm: xref,
            espacamentoEntreLinhasCm: 45,
            plantasPorMetroAlvo: sementes,
            registrarLocalizacao: false,
            variedade: "TMG 2383",
            sementesPorMetro: sementes,
            quantidadeLinhas: 3
        )
    }

    private func semear() -> UUID {
        let sementes = 14.0
        let xref = AvaliadorEstande.xrefCm(aPartirDePlantasPorMetro: sementes) ?? (100 / sementes)
        let amostra = Amostra(
            nome: "TMG 2383",
            xrefCm: xref,
            espacamentoEntreLinhasCm: 45,
            plantasPorMetroAlvo: sementes,
            origem: OrigemMedicao.manual,
            usouLiDAR: false,
            variedade: "TMG 2383",
            sementesPorMetro: sementes,
            quantidadeLinhas: 3,
            criadaEm: Date(timeIntervalSince1970: 1_700_000_000)
        )
        contexto.insert(amostra)
        let porLinha: [[Double]] = [
            [6.8, 7.2, 7.4, 3.1, 11.8],
            [7.0, 6.5, 8.0, 7.1],
            [7.3, 6.9, 12.5, 7.6]
        ]
        for (indiceLinha, grupo) in porLinha.enumerated() {
            for (indice, cm) in grupo.enumerated() {
                amostra.medicoes.append(Medicao(ordem: indice + 1, espacamentoCm: cm, linha: indiceLinha + 1))
            }
        }
        try? contexto.save()
        return amostra.identificador
    }
}

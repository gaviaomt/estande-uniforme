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
            ConteudoPrincipal()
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
                    espacamentosIniciais: [28, 31, 14, 48, 27, 30],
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
        ConfiguracaoAmostra(
            nome: "Talhão norte",
            xrefCm: 30,
            espacamentoEntreLinhasCm: 45,
            plantasPorMetroAlvo: nil,
            registrarLocalizacao: false
        )
    }

    private func semear() -> UUID {
        let amostra = Amostra(
            nome: "Talhão norte",
            xrefCm: 30,
            espacamentoEntreLinhasCm: 45,
            origem: OrigemMedicao.manual,
            usouLiDAR: false,
            criadaEm: Date(timeIntervalSince1970: 1_700_000_000)
        )
        contexto.insert(amostra)
        for (indice, cm) in [28.0, 31, 14, 48, 27, 30, 33, 9, 45].enumerated() {
            amostra.medicoes.append(Medicao(ordem: indice + 1, espacamentoCm: cm))
        }
        try? contexto.save()
        return amostra.identificador
    }
}

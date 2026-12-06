import Foundation

struct ConfiguracaoAmostra: Hashable {
    var nome: String
    var xrefCm: Double
    var espacamentoEntreLinhasCm: Double
    var plantasPorMetroAlvo: Double?
    var registrarLocalizacao: Bool
    var variedade: String = ""
    var sementesPorMetro: Double = 0
    var quantidadeLinhas: Int = 1
}

/// Valores iniciais da tela de avaliar. O padrão é uma linha a 45 cm.
struct RascunhoMedicao: Equatable {
    var sementesPorMetro: Double = 14
    var variedade: String = ""
    var linhaCm: Double = 45
    var quantidadeLinhas: Int = 1

    static let captura = RascunhoMedicao(
        sementesPorMetro: 14,
        variedade: "TMG 2383",
        linhaCm: 45,
        quantidadeLinhas: 3
    )
}

enum CampoFoco: Hashable {
    case sementes
    case linha
    case variedade
    case manual
}

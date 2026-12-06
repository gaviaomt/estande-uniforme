import Foundation

struct ConfiguracaoAmostra: Hashable {
    var nome: String
    var xrefCm: Double
    var espacamentoEntreLinhasCm: Double
    var plantasPorMetroAlvo: Double?
    var registrarLocalizacao: Bool
}

struct PresetCultura: Identifiable, Hashable {
    let id: String
    let nome: String
    let xrefCm: Double
    let linhaCm: Double

    static let todos: [PresetCultura] = [
        PresetCultura(id: "milho45", nome: "Milho · 45 cm", xrefCm: 30, linhaCm: 45),
        PresetCultura(id: "milho90", nome: "Milho · 90 cm", xrefCm: 20, linhaCm: 90),
        PresetCultura(id: "soja45", nome: "Soja · 45 cm", xrefCm: 8, linhaCm: 45)
    ]
}

enum ModoAlvo: String, CaseIterable, Identifiable {
    case centimetros
    case plantasPorMetro

    var id: String { rawValue }

    var titulo: String {
        switch self {
        case .centimetros: return "Centímetros"
        case .plantasPorMetro: return "Plantas por metro"
        }
    }
}

enum CampoFoco: Hashable {
    case alvo
    case linha
    case nome
    case manual
}

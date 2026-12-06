import Foundation
import SwiftData

enum OrigemMedicao {
    static let camera = "camera"
    static let manual = "manual"

    static func titulo(_ origem: String, usouLiDAR: Bool) -> String {
        switch origem {
        case camera:
            return usouLiDAR ? "Câmera com LiDAR" : "Câmera sem LiDAR"
        default:
            return "Digitação manual"
        }
    }
}

@Model
final class Medicao {
    var ordem: Int
    var espacamentoCm: Double
    var amostra: Amostra?

    init(ordem: Int, espacamentoCm: Double) {
        self.ordem = ordem
        self.espacamentoCm = espacamentoCm
    }
}

@Model
final class Amostra {
    var identificador: UUID
    var criadaEm: Date
    var nome: String
    var xrefCm: Double
    var espacamentoEntreLinhasCm: Double
    var plantasPorMetroAlvo: Double?
    var latitude: Double?
    var longitude: Double?
    var origem: String
    var usouLiDAR: Bool

    @Relationship(deleteRule: .cascade, inverse: \Medicao.amostra)
    var medicoes: [Medicao]

    init(
        nome: String,
        xrefCm: Double,
        espacamentoEntreLinhasCm: Double,
        plantasPorMetroAlvo: Double? = nil,
        latitude: Double? = nil,
        longitude: Double? = nil,
        origem: String,
        usouLiDAR: Bool,
        criadaEm: Date = Date()
    ) {
        self.identificador = UUID()
        self.criadaEm = criadaEm
        self.nome = nome
        self.xrefCm = xrefCm
        self.espacamentoEntreLinhasCm = espacamentoEntreLinhasCm
        self.plantasPorMetroAlvo = plantasPorMetroAlvo
        self.latitude = latitude
        self.longitude = longitude
        self.origem = origem
        self.usouLiDAR = usouLiDAR
        self.medicoes = []
    }

    var espacamentosOrdenados: [Double] {
        medicoes.sorted { $0.ordem < $1.ordem }.map(\.espacamentoCm)
    }

    func resumo() -> ResumoEstande {
        AvaliadorEstande.resumir(
            espacamentosCm: espacamentosOrdenados,
            xrefCm: xrefCm,
            espacamentoEntreLinhasCm: espacamentoEntreLinhasCm
        )
    }

    func dadosExportacao() -> DadosExportacao {
        DadosExportacao(
            nome: nome,
            data: criadaEm,
            origem: origem,
            usouLiDAR: usouLiDAR,
            latitude: latitude,
            longitude: longitude,
            resumo: resumo()
        )
    }
}

enum ErroGravacao: LocalizedError {
    case semEspacamentos

    var errorDescription: String? {
        switch self {
        case .semEspacamentos:
            return "Marque pelo menos duas plantas para ter um espaçamento."
        }
    }
}

enum GravadorAmostra {
    @discardableResult
    static func gravar(
        config: ConfiguracaoAmostra,
        espacamentosCm: [Double],
        origem: String,
        usouLiDAR: Bool,
        latitude: Double?,
        longitude: Double?,
        contexto: ModelContext
    ) throws -> UUID {
        let validos = espacamentosCm.filter { $0 >= 0 && $0.isFinite }
        guard !validos.isEmpty else { throw ErroGravacao.semEspacamentos }

        let amostra = Amostra(
            nome: config.nome,
            xrefCm: config.xrefCm,
            espacamentoEntreLinhasCm: config.espacamentoEntreLinhasCm,
            plantasPorMetroAlvo: config.plantasPorMetroAlvo,
            latitude: config.registrarLocalizacao ? latitude : nil,
            longitude: config.registrarLocalizacao ? longitude : nil,
            origem: origem,
            usouLiDAR: usouLiDAR
        )
        contexto.insert(amostra)
        for (indice, valor) in validos.enumerated() {
            amostra.medicoes.append(Medicao(ordem: indice + 1, espacamentoCm: valor))
        }
        do {
            try contexto.save()
        } catch {
            contexto.delete(amostra)
            throw error
        }
        return amostra.identificador
    }
}

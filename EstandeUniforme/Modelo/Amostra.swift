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

    /// Linha da medição, começando em 1. Amostras antigas ficam na linha 1.
    var linha: Int = 1

    init(ordem: Int, espacamentoCm: Double, linha: Int = 1) {
        self.ordem = ordem
        self.espacamentoCm = espacamentoCm
        self.linha = linha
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
    /// Cultivar avaliado. Vazio nas amostras gravadas antes deste campo.
    var variedade: String = ""
    /// Sementes por metro informadas na regulagem. Zero pede o valor derivado do Xref.
    var sementesPorMetro: Double = 0
    /// Quantas linhas entraram nesta medição. Amostras antigas são de uma linha.
    var quantidadeLinhas: Int = 1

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
        variedade: String = "",
        sementesPorMetro: Double = 0,
        quantidadeLinhas: Int = 1,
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
        self.variedade = variedade
        self.sementesPorMetro = sementesPorMetro
        self.quantidadeLinhas = max(quantidadeLinhas, 1)
        self.medicoes = []
    }

    var sementesInformadas: Double {
        if sementesPorMetro > 0 { return sementesPorMetro }
        return AvaliadorEstande.plantasPorMetro(xrefCm: xrefCm) ?? 0
    }

    /// Espaçamentos de cada linha, na ordem da marcação. O índice 0 é a linha 1.
    func espacamentosPorLinha() -> [[Double]] {
        let n = max(quantidadeLinhas, 1)
        var grupos = Array(repeating: [Double](), count: n)
        let ordenadas = medicoes.sorted { a, b in
            let linhaA = max(a.linha, 1)
            let linhaB = max(b.linha, 1)
            if linhaA != linhaB { return linhaA < linhaB }
            return a.ordem < b.ordem
        }
        for medicao in ordenadas {
            var indice = max(medicao.linha, 1) - 1
            if indice >= grupos.count {
                grupos.append(contentsOf: Array(repeating: [Double](), count: indice - grupos.count + 1))
                indice = grupos.count - 1
            }
            grupos[indice].append(medicao.espacamentoCm)
        }
        return grupos
    }

    var espacamentosOrdenados: [Double] {
        espacamentosPorLinha().flatMap { $0 }
    }

    func resumo() -> ResumoEstande {
        AvaliadorEstande.resumir(
            espacamentosCm: espacamentosOrdenados,
            xrefCm: xrefCm,
            espacamentoEntreLinhasCm: espacamentoEntreLinhasCm
        )
    }

    func dadosExportacao() -> DadosExportacao {
        let grupos = espacamentosPorLinha()
        var linhasCSV: [Int] = []
        for (indice, grupo) in grupos.enumerated() {
            linhasCSV.append(contentsOf: Array(repeating: indice + 1, count: grupo.count))
        }
        return DadosExportacao(
            nome: nome,
            variedade: variedade,
            sementesPorMetro: sementesInformadas,
            quantidadeLinhas: max(quantidadeLinhas, grupos.count, 1),
            data: criadaEm,
            origem: origem,
            usouLiDAR: usouLiDAR,
            latitude: latitude,
            longitude: longitude,
            resumo: resumo(),
            linhasDosEspacamentos: linhasCSV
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
        espacamentosPorLinha: [[Double]],
        origem: String,
        usouLiDAR: Bool,
        latitude: Double?,
        longitude: Double?,
        contexto: ModelContext
    ) throws -> UUID {
        let grupos = espacamentosPorLinha.map { $0.filter { $0 >= 0 && $0.isFinite } }
        guard grupos.contains(where: { !$0.isEmpty }) else { throw ErroGravacao.semEspacamentos }

        let amostra = Amostra(
            nome: config.nome,
            xrefCm: config.xrefCm,
            espacamentoEntreLinhasCm: config.espacamentoEntreLinhasCm,
            plantasPorMetroAlvo: config.sementesPorMetro > 0 ? config.sementesPorMetro : config.plantasPorMetroAlvo,
            latitude: config.registrarLocalizacao ? latitude : nil,
            longitude: config.registrarLocalizacao ? longitude : nil,
            origem: origem,
            usouLiDAR: usouLiDAR,
            variedade: config.variedade,
            sementesPorMetro: config.sementesPorMetro,
            quantidadeLinhas: max(config.quantidadeLinhas, grupos.count, 1)
        )
        contexto.insert(amostra)
        for (indiceLinha, grupo) in grupos.enumerated() {
            for (indice, valor) in grupo.enumerated() {
                amostra.medicoes.append(Medicao(ordem: indice + 1, espacamentoCm: valor, linha: indiceLinha + 1))
            }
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

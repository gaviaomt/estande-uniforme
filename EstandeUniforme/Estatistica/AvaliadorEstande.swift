import Foundation

/// Classe de um espaçamento entre plantas consecutivas.
///
/// Critério de Kurachi et al. (avaliação de semeadoras, também adotado na
/// prática das normas de mecanismos dosadores): sendo Xref o espaçamento alvo,
/// - dupla ou múltipla: x ≤ 0,5 × Xref
/// - normal: 0,5 × Xref < x ≤ 1,5 × Xref
/// - falha: x > 1,5 × Xref
enum ClasseEspacamento: String, Codable, CaseIterable, Equatable {
    case normal
    case dupla
    case falha

    var titulo: String {
        switch self {
        case .normal: return "Normal"
        case .dupla: return "Dupla"
        case .falha: return "Falha"
        }
    }

    var explicacao: String {
        switch self {
        case .normal:
            return "Acima de metade do alvo e até uma vez e meia o alvo."
        case .dupla:
            return "Igual ou menor que metade do alvo. Inclui plantas múltiplas, juntas demais."
        case .falha:
            return "Maior que uma vez e meia o alvo. É uma falha de estande."
        }
    }
}

/// Leitura prática do estande a partir da porcentagem de espaçamentos normais.
/// Os cortes são: acima de 90 ótimo, de 75 a 90 bom, de 50 até menos de 75 regular,
/// abaixo de 50 insatisfatório. O valor comparado é a porcentagem arredondada
/// em uma casa, a mesma que aparece na tela.
enum QualidadeEstande: String, Codable, Equatable {
    case otimo
    case bom
    case regular
    case insatisfatorio
    case semDados

    var titulo: String {
        switch self {
        case .otimo: return "Ótimo"
        case .bom: return "Bom"
        case .regular: return "Regular"
        case .insatisfatorio: return "Insatisfatório"
        case .semDados: return "Sem dados"
        }
    }
}

struct EspacamentoClassificado: Equatable, Identifiable {
    var id: Int { ordem }
    let ordem: Int
    let valorCm: Double
    let classe: ClasseEspacamento
}

struct FaixaHistograma: Equatable, Identifiable {
    let indice: Int
    let inicioCm: Double
    let fimCm: Double
    let normais: Int
    let duplas: Int
    let falhas: Int

    var id: Int { indice }
    var total: Int { normais + duplas + falhas }
}

struct ResumoEstande: Equatable {
    let espacamentos: [EspacamentoClassificado]
    let xrefCm: Double
    let espacamentoEntreLinhasCm: Double
    let mediaCm: Double
    let desvioPadraoCm: Double
    let cvPercent: Double
    let totalNormais: Int
    let totalDuplas: Int
    let totalFalhas: Int
    let percentualNormais: Double
    let percentualDuplas: Double
    let percentualFalhas: Double
    let comprimentoTotalCm: Double
    let plantasPorMetro: Double
    let populacaoPorHectare: Double
    let qualidade: QualidadeEstande
    let numeroPlantas: Int
    let faixas: [FaixaHistograma]

    var comprimentoTotalM: Double { comprimentoTotalCm / 100 }
    var limiteDuplaCm: Double { xrefCm * 0.5 }
    var limiteNormalCm: Double { xrefCm * 1.5 }

    static let vazio = ResumoEstande(
        espacamentos: [],
        xrefCm: 0,
        espacamentoEntreLinhasCm: 0,
        mediaCm: 0,
        desvioPadraoCm: 0,
        cvPercent: 0,
        totalNormais: 0,
        totalDuplas: 0,
        totalFalhas: 0,
        percentualNormais: 0,
        percentualDuplas: 0,
        percentualFalhas: 0,
        comprimentoTotalCm: 0,
        plantasPorMetro: 0,
        populacaoPorHectare: 0,
        qualidade: .semDados,
        numeroPlantas: 0,
        faixas: []
    )
}

enum AvaliadorEstande {
    /// Converte plantas por metro no espaçamento alvo, em centímetros.
    /// Plantas por metro = 100 / Xref(cm), então Xref = 100 / plantas por metro.
    static func xrefCm(aPartirDePlantasPorMetro plantasPorMetro: Double) -> Double? {
        guard plantasPorMetro > 0, plantasPorMetro.isFinite else { return nil }
        return 100.0 / plantasPorMetro
    }

    static func plantasPorMetro(xrefCm: Double) -> Double? {
        guard xrefCm > 0, xrefCm.isFinite else { return nil }
        return 100.0 / xrefCm
    }

    /// População (plantas/ha) = plantas por metro × 10.000 / espaçamento entre linhas (m).
    static func populacaoPorHectare(plantasPorMetro: Double, espacamentoEntreLinhasCm: Double) -> Double {
        let linhaM = espacamentoEntreLinhasCm / 100
        guard plantasPorMetro.isFinite, linhaM > 0, linhaM.isFinite else { return 0 }
        let valor = plantasPorMetro * 10_000 / linhaM
        return valor.isFinite ? valor : 0
    }

    static func classificar(espacamentoCm: Double, xrefCm: Double) -> ClasseEspacamento {
        let metade = 0.5 * xrefCm
        let umaVezEMeia = 1.5 * xrefCm
        if espacamentoCm <= metade {
            return .dupla
        }
        if espacamentoCm <= umaVezEMeia {
            return .normal
        }
        return .falha
    }

    /// `percentualNormais` deve ser o valor já arredondado para uma casa decimal.
    static func qualidade(percentualNormais: Double, possuiAmostras: Bool) -> QualidadeEstande {
        guard possuiAmostras else { return .semDados }
        if percentualNormais > 90 {
            return .otimo
        }
        if percentualNormais >= 75 {
            return .bom
        }
        if percentualNormais >= 50 {
            return .regular
        }
        return .insatisfatorio
    }

    /// Desvio padrão amostral, o mesmo do DESVPAD.A do Excel (divisor n − 1).
    static func desvioPadraoAmostral(_ valores: [Double]) -> Double {
        guard valores.count >= 2 else { return 0 }
        let media = valores.reduce(0, +) / Double(valores.count)
        let soma = valores.reduce(0) { parcial, valor in
            let delta = valor - media
            return parcial + delta * delta
        }
        return (soma / Double(valores.count - 1)).squareRoot()
    }

    static func percentual(parte: Int, total: Int) -> Double {
        guard total > 0 else { return 0 }
        let bruto = (Double(parte) / Double(total)) * 100
        return (bruto * 10).rounded() / 10
    }

    /// Largura "redonda" (1, 2, 5, 10 × potência de dez) para cerca de 8 faixas.
    static func larguraDaFaixa(teto: Double) -> Double {
        guard teto > 0 else { return 1 }
        let alvo = max(teto / 8.0, 0.5)
        let potencia = pow(10.0, floor(log10(alvo)))
        let mantissa = alvo / potencia
        let passo: Double
        if mantissa <= 1 {
            passo = 1
        } else if mantissa <= 2 {
            passo = 2
        } else if mantissa <= 5 {
            passo = 5
        } else {
            passo = 10
        }
        return passo * potencia
    }

    static func resumir(
        espacamentosCm: [Double],
        xrefCm: Double,
        espacamentoEntreLinhasCm: Double
    ) -> ResumoEstande {
        let validos = espacamentosCm.filter { $0 >= 0 && $0.isFinite }
        guard xrefCm > 0, xrefCm.isFinite, !validos.isEmpty else {
            return ResumoEstande.vazio
        }

        let classificados = validos.enumerated().map { indice, valor in
            EspacamentoClassificado(
                ordem: indice + 1,
                valorCm: valor,
                classe: classificar(espacamentoCm: valor, xrefCm: xrefCm)
            )
        }

        let total = classificados.count
        let normais = classificados.filter { $0.classe == .normal }.count
        let duplas = classificados.filter { $0.classe == .dupla }.count
        let falhas = classificados.filter { $0.classe == .falha }.count
        let percentualNormais = percentual(parte: normais, total: total)
        let media = validos.reduce(0, +) / Double(total)
        let desvio = desvioPadraoAmostral(validos)
        let cv = media > 0 ? (desvio / media) * 100 : 0
        let plantasPorMetro = media > 0 ? 100.0 / media : 0
        let populacao = populacaoPorHectare(
            plantasPorMetro: plantasPorMetro,
            espacamentoEntreLinhasCm: espacamentoEntreLinhasCm
        )

        return ResumoEstande(
            espacamentos: classificados,
            xrefCm: xrefCm,
            espacamentoEntreLinhasCm: espacamentoEntreLinhasCm,
            mediaCm: media,
            desvioPadraoCm: desvio,
            cvPercent: cv.isFinite ? cv : 0,
            totalNormais: normais,
            totalDuplas: duplas,
            totalFalhas: falhas,
            percentualNormais: percentualNormais,
            percentualDuplas: percentual(parte: duplas, total: total),
            percentualFalhas: percentual(parte: falhas, total: total),
            comprimentoTotalCm: validos.reduce(0, +),
            plantasPorMetro: plantasPorMetro.isFinite ? plantasPorMetro : 0,
            populacaoPorHectare: populacao,
            qualidade: qualidade(percentualNormais: percentualNormais, possuiAmostras: true),
            numeroPlantas: total + 1,
            faixas: faixas(de: classificados, xrefCm: xrefCm)
        )
    }

    static func faixas(de itens: [EspacamentoClassificado], xrefCm: Double) -> [FaixaHistograma] {
        guard let maximo = itens.map(\.valorCm).max(), xrefCm > 0 else { return [] }
        let teto = max(maximo, xrefCm * 1.5)
        let largura = larguraDaFaixa(teto: teto)
        guard largura > 0 else { return [] }

        var quantidade = Int(ceil(teto / largura))
        if quantidade < 1 { quantidade = 1 }
        if Double(quantidade) * largura <= teto {
            quantidade += 1
        }

        var normais = Array(repeating: 0, count: quantidade)
        var duplas = Array(repeating: 0, count: quantidade)
        var falhas = Array(repeating: 0, count: quantidade)

        for item in itens {
            var indice = Int(item.valorCm / largura)
            if indice < 0 { indice = 0 }
            if indice >= quantidade { indice = quantidade - 1 }
            switch item.classe {
            case .normal: normais[indice] += 1
            case .dupla: duplas[indice] += 1
            case .falha: falhas[indice] += 1
            }
        }

        return (0..<quantidade).map { indice in
            FaixaHistograma(
                indice: indice,
                inicioCm: Double(indice) * largura,
                fimCm: Double(indice + 1) * largura,
                normais: normais[indice],
                duplas: duplas[indice],
                falhas: falhas[indice]
            )
        }
    }

    /// Um resumo por linha e o combinado, que junta os espaçamentos de todas.
    static func resumosPorLinha(
        espacamentosPorLinha: [[Double]],
        xrefCm: Double,
        espacamentoEntreLinhasCm: Double
    ) -> (linhas: [ResumoEstande], combinado: ResumoEstande) {
        let linhas = espacamentosPorLinha.map {
            resumir(
                espacamentosCm: $0,
                xrefCm: xrefCm,
                espacamentoEntreLinhasCm: espacamentoEntreLinhasCm
            )
        }
        let combinado = resumir(
            espacamentosCm: espacamentosPorLinha.flatMap { $0 },
            xrefCm: xrefCm,
            espacamentoEntreLinhasCm: espacamentoEntreLinhasCm
        )
        return (linhas, combinado)
    }

    static func avisoTamanho(quantidadeEspacamentos: Int) -> String? {
        if quantidadeEspacamentos <= 0 { return nil }
        if quantidadeEspacamentos < 10 {
            return "Amostra curta. Com menos de 10 espaçamentos, o CV e a porcentagem de normais oscilam muito. Se a linha permitir, marque mais plantas."
        }
        if quantidadeEspacamentos < 25 {
            return "Avaliações de semeadora costumam usar 25 espaçamentos ou mais. Dá para concluir, mas o CV fica mais estável com uma amostra maior."
        }
        return nil
    }
}

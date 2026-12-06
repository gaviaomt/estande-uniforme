import XCTest
@testable import EstandeUniforme

final class AvaliadorEstandeTests: XCTestCase {
    func testClassificacaoNosLimites() {
        let xref = 20.0
        XCTAssertEqual(AvaliadorEstande.classificar(espacamentoCm: 10, xrefCm: xref), .dupla)
        XCTAssertEqual(AvaliadorEstande.classificar(espacamentoCm: 0, xrefCm: xref), .dupla)
        XCTAssertEqual(AvaliadorEstande.classificar(espacamentoCm: 10.01, xrefCm: xref), .normal)
        XCTAssertEqual(AvaliadorEstande.classificar(espacamentoCm: 30, xrefCm: xref), .normal)
        XCTAssertEqual(AvaliadorEstande.classificar(espacamentoCm: 30.01, xrefCm: xref), .falha)
    }

    func testMediaDesvioCVPopulacao() {
        let resumo = AvaliadorEstande.resumir(
            espacamentosCm: [20, 30, 40],
            xrefCm: 30,
            espacamentoEntreLinhasCm: 45
        )
        XCTAssertEqual(resumo.mediaCm, 30, accuracy: 0.0001)
        XCTAssertEqual(resumo.desvioPadraoCm, 10, accuracy: 0.0001)
        XCTAssertEqual(resumo.cvPercent, 100.0 / 3.0, accuracy: 0.0001)
        XCTAssertEqual(resumo.numeroPlantas, 4)
        XCTAssertEqual(resumo.comprimentoTotalCm, 90, accuracy: 0.0001)
        XCTAssertEqual(resumo.plantasPorMetro, 100.0 / 30.0, accuracy: 0.0001)
        let populacao = (100.0 / 30.0) * 10_000 / 0.45
        XCTAssertEqual(resumo.populacaoPorHectare, populacao, accuracy: 0.01)
        XCTAssertEqual(resumo.totalNormais, 3)
        XCTAssertEqual(resumo.qualidade, .otimo)
    }

    func testNoveDeDezNormaisEBom() {
        let valores = Array(repeating: 10.0, count: 9) + [4.0]
        let resumo = AvaliadorEstande.resumir(
            espacamentosCm: valores,
            xrefCm: 10,
            espacamentoEntreLinhasCm: 45
        )
        XCTAssertEqual(resumo.totalNormais, 9)
        XCTAssertEqual(resumo.totalDuplas, 1)
        XCTAssertEqual(resumo.totalFalhas, 0)
        XCTAssertEqual(resumo.percentualNormais, 90, accuracy: 0.001)
        XCTAssertEqual(resumo.percentualDuplas, 10, accuracy: 0.001)
        XCTAssertEqual(resumo.qualidade, .bom)
        XCTAssertEqual(resumo.totalNormais + resumo.totalDuplas + resumo.totalFalhas, valores.count)
    }

    func testDezDeOnzeEOtimo() {
        let valores = Array(repeating: 10.0, count: 10) + [4.0]
        let resumo = AvaliadorEstande.resumir(
            espacamentosCm: valores,
            xrefCm: 10,
            espacamentoEntreLinhasCm: 45
        )
        XCTAssertEqual(resumo.percentualNormais, 90.9, accuracy: 0.001)
        XCTAssertEqual(resumo.qualidade, .otimo)
    }

    func testQualidadeNosCortes() {
        XCTAssertEqual(AvaliadorEstande.qualidade(percentualNormais: 90.1, possuiAmostras: true), .otimo)
        XCTAssertEqual(AvaliadorEstande.qualidade(percentualNormais: 90, possuiAmostras: true), .bom)
        XCTAssertEqual(AvaliadorEstande.qualidade(percentualNormais: 75, possuiAmostras: true), .bom)
        XCTAssertEqual(AvaliadorEstande.qualidade(percentualNormais: 74.9, possuiAmostras: true), .regular)
        XCTAssertEqual(AvaliadorEstande.qualidade(percentualNormais: 50, possuiAmostras: true), .regular)
        XCTAssertEqual(AvaliadorEstande.qualidade(percentualNormais: 49.9, possuiAmostras: true), .insatisfatorio)
        XCTAssertEqual(AvaliadorEstande.qualidade(percentualNormais: 0, possuiAmostras: false), .semDados)
    }

    func testRegularEInsatisfatorioPelaContagem() {
        let metade = AvaliadorEstande.resumir(
            espacamentosCm: [10, 10, 4, 40],
            xrefCm: 10,
            espacamentoEntreLinhasCm: 45
        )
        XCTAssertEqual(metade.totalNormais, 2)
        XCTAssertEqual(metade.totalDuplas, 1)
        XCTAssertEqual(metade.totalFalhas, 1)
        XCTAssertEqual(metade.percentualNormais, 50, accuracy: 0.001)
        XCTAssertEqual(metade.qualidade, .regular)

        let ruim = AvaliadorEstande.resumir(
            espacamentosCm: [10, 4, 40],
            xrefCm: 10,
            espacamentoEntreLinhasCm: 45
        )
        XCTAssertEqual(ruim.percentualNormais, 33.3, accuracy: 0.001)
        XCTAssertEqual(ruim.qualidade, .insatisfatorio)
    }

    func testSemDadosEXRefInvalido() {
        let vazio = AvaliadorEstande.resumir(espacamentosCm: [], xrefCm: 30, espacamentoEntreLinhasCm: 45)
        XCTAssertEqual(vazio, .vazio)
        XCTAssertEqual(vazio.qualidade, .semDados)
        XCTAssertEqual(vazio.numeroPlantas, 0)

        let invalido = AvaliadorEstande.resumir(espacamentosCm: [20, 30], xrefCm: 0, espacamentoEntreLinhasCm: 45)
        XCTAssertEqual(invalido.qualidade, .semDados)
        XCTAssertTrue(invalido.espacamentos.isEmpty)
    }

    func testUmEspacamentoTemDesvioZero() {
        let resumo = AvaliadorEstande.resumir(espacamentosCm: [25], xrefCm: 20, espacamentoEntreLinhasCm: 50)
        XCTAssertEqual(resumo.desvioPadraoCm, 0, accuracy: 0.0001)
        XCTAssertEqual(resumo.cvPercent, 0, accuracy: 0.0001)
        XCTAssertEqual(resumo.numeroPlantas, 2)
        XCTAssertEqual(resumo.espacamentos.first?.classe, .normal)
        XCTAssertEqual(resumo.qualidade, .otimo)
    }

    func testIgnoraNegativoENaoFinito() {
        let resumo = AvaliadorEstande.resumir(
            espacamentosCm: [10, -5, .nan, .infinity, 20],
            xrefCm: 10,
            espacamentoEntreLinhasCm: 45
        )
        XCTAssertEqual(resumo.espacamentos.map(\.valorCm), [10, 20])
        XCTAssertEqual(resumo.espacamentos.map(\.classe), [.normal, .falha])
    }

    func testConversaoDePlantasPorMetro() {
        XCTAssertEqual(AvaliadorEstande.xrefCm(aPartirDePlantasPorMetro: 4) ?? 0, 25, accuracy: 0.0001)
        XCTAssertEqual(AvaliadorEstande.plantasPorMetro(xrefCm: 25) ?? 0, 4, accuracy: 0.0001)
        XCTAssertNil(AvaliadorEstande.xrefCm(aPartirDePlantasPorMetro: 0))
        XCTAssertNil(AvaliadorEstande.xrefCm(aPartirDePlantasPorMetro: -2))
        XCTAssertNil(AvaliadorEstande.plantasPorMetro(xrefCm: 0))
    }

    func testPopulacao() {
        XCTAssertEqual(
            AvaliadorEstande.populacaoPorHectare(plantasPorMetro: 4, espacamentoEntreLinhasCm: 50),
            80_000,
            accuracy: 0.01
        )
        XCTAssertEqual(
            AvaliadorEstande.populacaoPorHectare(plantasPorMetro: 4, espacamentoEntreLinhasCm: 0),
            0,
            accuracy: 0.001
        )
    }

    func testLarguraDaFaixa() {
        XCTAssertEqual(AvaliadorEstande.larguraDaFaixa(teto: 40), 5, accuracy: 0.001)
        XCTAssertEqual(AvaliadorEstande.larguraDaFaixa(teto: 16), 2, accuracy: 0.001)
        XCTAssertEqual(AvaliadorEstande.larguraDaFaixa(teto: 8), 1, accuracy: 0.001)
        XCTAssertEqual(AvaliadorEstande.larguraDaFaixa(teto: 100), 20, accuracy: 0.001)
        XCTAssertEqual(AvaliadorEstande.larguraDaFaixa(teto: 0), 1, accuracy: 0.001)
    }

    func testHistogramaContaAClasseNaFaixa() {
        let itens = [4.0, 10, 16, 40].enumerated().map { indice, valor in
            EspacamentoClassificado(
                ordem: indice + 1,
                valorCm: valor,
                classe: AvaliadorEstande.classificar(espacamentoCm: valor, xrefCm: 20)
            )
        }
        let faixas = AvaliadorEstande.faixas(de: itens, xrefCm: 20)
        XCTAssertEqual(faixas.map(\.total).reduce(0, +), 4)
        XCTAssertEqual(faixas.first { $0.indice == 0 }?.duplas, 1)
        XCTAssertEqual(faixas.first { $0.indice == 2 }?.duplas, 1)
        XCTAssertEqual(faixas.first { $0.indice == 3 }?.normais, 1)
        XCTAssertEqual(faixas.first { $0.indice == 8 }?.falhas, 1)
    }

    func testAvisoDeTamanho() {
        XCTAssertNil(AvaliadorEstande.avisoTamanho(quantidadeEspacamentos: 0))
        XCTAssertTrue(AvaliadorEstande.avisoTamanho(quantidadeEspacamentos: 9)?.contains("10") == true)
        XCTAssertTrue(AvaliadorEstande.avisoTamanho(quantidadeEspacamentos: 10)?.contains("25") == true)
        XCTAssertTrue(AvaliadorEstande.avisoTamanho(quantidadeEspacamentos: 24)?.contains("25") == true)
        XCTAssertNil(AvaliadorEstande.avisoTamanho(quantidadeEspacamentos: 25))
    }

    func testResumoPorLinhaECombinadoPooled() {
        let (linhas, combinado) = AvaliadorEstande.resumosPorLinha(
            espacamentosPorLinha: [
                [20, 30, 40],
                [10, 10, 10]
            ],
            xrefCm: 20,
            espacamentoEntreLinhasCm: 45
        )
        XCTAssertEqual(linhas.count, 2)
        XCTAssertEqual(linhas[0].mediaCm, 30, accuracy: 0.001)
        XCTAssertEqual(linhas[0].totalNormais, 2)
        XCTAssertEqual(linhas[0].totalFalhas, 1)
        XCTAssertEqual(linhas[1].cvPercent, 0, accuracy: 0.001)
        XCTAssertEqual(linhas[1].percentualNormais, 0, accuracy: 0.001)
        let pooled = AvaliadorEstande.resumir(
            espacamentosCm: [20, 30, 40, 10, 10, 10],
            xrefCm: 20,
            espacamentoEntreLinhasCm: 45
        )
        XCTAssertEqual(combinado.mediaCm, pooled.mediaCm, accuracy: 0.001)
        XCTAssertEqual(combinado.totalDuplas, pooled.totalDuplas)
        XCTAssertEqual(combinado.totalFalhas, pooled.totalFalhas)
        XCTAssertEqual(combinado.totalNormais, pooled.totalNormais)
        XCTAssertEqual(combinado.plantasPorMetro, pooled.plantasPorMetro, accuracy: 0.001)
    }
}

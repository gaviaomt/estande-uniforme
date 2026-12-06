import simd
import XCTest
@testable import EstandeUniforme

final class GeometriaCampoTests: XCTestCase {
    func testDistanciaHorizontalIgnoraAltura() {
        let a = SIMD3<Float>(0, 1, 0)
        let b = SIMD3<Float>(3, 5, 4)
        XCTAssertEqual(GeometriaCampo.distanciaHorizontalCm(a, b), 500, accuracy: 0.01)
    }

    func testSomenteVerticalDaZero() {
        let a = SIMD3<Float>(0, 0, 0)
        let b = SIMD3<Float>(0, 10, 3)
        XCTAssertEqual(GeometriaCampo.distanciaHorizontalCm(a, b), 300, accuracy: 0.01)
    }

    func testProjecaoUsaAMenorAltura() {
        let a = SIMD3<Float>(1, 0.4, 2)
        let b = SIMD3<Float>(4, 0.9, 6)
        let (pa, pb) = GeometriaCampo.projetarNoSolo(a, b)
        XCTAssertEqual(pa.y, 0.4, accuracy: 0.0001)
        XCTAssertEqual(pb.y, 0.4, accuracy: 0.0001)
        XCTAssertEqual(pa.x, 1, accuracy: 0.0001)
        XCTAssertEqual(pb.z, 6, accuracy: 0.0001)
    }

    func testUmaLinhaFicaJunta() {
        let pontos = sintetizar(linhas: 1, plantas: 6, espacamento: 0.45, passo: 0.08, angulo: 0.2, ruido: 0.01, semente: 3)
        let atribuicao = GeometriaCampo.atribuirLinhas(
            pontos: pontos.posicoes,
            quantidadeLinhas: 1,
            espacamentoEntreLinhasM: 0.45
        )
        XCTAssertEqual(Set(atribuicao.linhas), [0])
    }

    func testAtribuicaoDeUmaACincoLinhas() {
        let casos = [(1, 0.45), (1, 0.50), (2, 0.45), (2, 0.50), (3, 0.45), (3, 0.50), (4, 0.45), (4, 0.50), (5, 0.45), (5, 0.50)]
        for (linhas, espacamento) in casos {
            for angulo in [0.0, 0.28, -0.45] {
                let grade = sintetizar(
                    linhas: linhas,
                    plantas: 6,
                    espacamento: espacamento,
                    passo: 0.08,
                    angulo: angulo,
                    ruido: 0.012,
                    semente: UInt64(linhas * 100 + Int(espacamento * 100))
                )
                let atribuicao = GeometriaCampo.atribuirLinhas(
                    pontos: grade.posicoes,
                    quantidadeLinhas: linhas,
                    espacamentoEntreLinhasM: espacamento
                )
                XCTAssertEqual(
                    grupos(atribuicao.linhas),
                    grupos(grade.linhas),
                    "linhas \(linhas), espaçamento \(espacamento), ângulo \(angulo)"
                )
            }
        }
    }

    func testEspacamentoAcompanhaALinhaMesmoComRotacao() {
        let grade = sintetizar(linhas: 2, plantas: 5, espacamento: 0.50, passo: 0.08, angulo: 0.35, ruido: 0, semente: 9)
        let atribuicao = GeometriaCampo.atribuirLinhas(
            pontos: grade.posicoes,
            quantidadeLinhas: 2,
            espacamentoEntreLinhasM: 0.50
        )
        let medidos = GeometriaCampo.espacamentosCm(
            pontos: grade.posicoes,
            linhas: atribuicao.linhas,
            quantidadeLinhas: 2,
            direcao: atribuicao.direcao
        )
        XCTAssertEqual(medidos.count, 2)
        for linha in medidos {
            XCTAssertEqual(linha.count, 4)
            for valor in linha {
                XCTAssertEqual(valor, 8, accuracy: 0.05)
            }
        }
    }

    private func grupos(_ linhas: [Int]) -> Set<Set<Int>> {
        var mapa: [Int: Set<Int>] = [:]
        for (indice, linha) in linhas.enumerated() {
            mapa[linha, default: []].insert(indice)
        }
        return Set(mapa.values)
    }

    private func sintetizar(
        linhas: Int,
        plantas: Int,
        espacamento: Double,
        passo: Double,
        angulo: Double,
        ruido: Double,
        semente: UInt64
    ) -> (posicoes: [SIMD2<Double>], linhas: [Int]) {
        let aoLongo = SIMD2(cos(angulo), sin(angulo))
        let atraves = SIMD2(-sin(angulo), cos(angulo))
        var gerador = Gerador(semente: semente == 0 ? 1 : semente)
        var posicoes: [SIMD2<Double>] = []
        var etiquetas: [Int] = []
        for linha in 0..<linhas {
            for planta in 0..<plantas {
                let base = aoLongo * (Double(planta) * passo) + atraves * (Double(linha) * espacamento)
                let desvio = SIMD2(gerador.uniforme(-ruido, ruido), gerador.uniforme(-ruido, ruido))
                posicoes.append(base + desvio)
                etiquetas.append(linha)
            }
        }
        var ordem = Array(posicoes.indices)
        gerador.embaralhar(&ordem)
        return (ordem.map { posicoes[$0] }, ordem.map { etiquetas[$0] })
    }
}

private struct Gerador {
    var estado: UInt64

    init(semente: UInt64) {
        estado = semente
    }

    mutating func proximo() -> UInt64 {
        estado = estado &* 6364136223846793005 &+ 1
        return estado
    }

    mutating func uniforme(_ minimo: Double, _ maximo: Double) -> Double {
        let fracao = Double(proximo() % 10_000) / 10_000
        return minimo + (maximo - minimo) * fracao
    }

    mutating func embaralhar(_ valores: inout [Int]) {
        guard valores.count > 1 else { return }
        for indice in stride(from: valores.count - 1, through: 1, by: -1) {
            let troca = Int(proximo() % UInt64(indice + 1))
            valores.swapAt(indice, troca)
        }
    }
}

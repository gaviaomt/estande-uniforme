import simd

struct AtribuicaoLinhas: Equatable {
    /// Índice da linha, começando em 0, na mesma ordem dos pontos.
    var linhas: [Int]
    /// Vetor unitário ao longo da linha, no plano do solo.
    var direcao: SIMD2<Double>
}

enum GeometriaCampo {
    /// Distância no plano do solo (X e Z). O eixo Y do ARKit é a vertical da gravidade,
    /// então a diferença de altura entre os toques não entra na conta.
    static func distanciaHorizontalCm(_ a: SIMD3<Float>, _ b: SIMD3<Float>) -> Double {
        let dx = Double(b.x - a.x)
        let dz = Double(b.z - a.z)
        return (dx * dx + dz * dz).squareRoot() * 100
    }

    static func projetarNoSolo(_ a: SIMD3<Float>, _ b: SIMD3<Float>) -> (SIMD3<Float>, SIMD3<Float>) {
        let y = min(a.y, b.y)
        return (SIMD3(a.x, y, a.z), SIMD3(b.x, y, b.z))
    }

    /// Distribui pontos do plano do solo nas linhas da medição.
    ///
    /// A direção da linha é a que melhor alinha os pontos a um pente de retas
    /// paralelas, separadas pelo espaçamento conhecido. Com uma linha só, ou com
    /// menos de dois pontos, todo mundo fica na primeira.
    static func atribuirLinhas(
        pontos: [SIMD2<Double>],
        quantidadeLinhas: Int,
        espacamentoEntreLinhasM: Double
    ) -> AtribuicaoLinhas {
        let quantidade = max(quantidadeLinhas, 1)
        guard pontos.count >= 2, quantidade > 1, espacamentoEntreLinhasM > 0 else {
            return AtribuicaoLinhas(
                linhas: Array(repeating: 0, count: pontos.count),
                direcao: eixoPrincipal(pontos)
            )
        }

        var melhorCusto = Double.greatestFiniteMagnitude
        var melhorNormal = SIMD2<Double>(0, 1)
        var melhorLinhas = Array(repeating: 0, count: pontos.count)
        let passos = 180
        for passo in 0..<passos {
            let angulo = Double(passo) * .pi / Double(passos)
            let normal = SIMD2(cos(angulo), sin(angulo))
            let offsets = pontos.map { simd_dot($0, normal) }
            let (custo, linhas) = melhorFase(
                offsets: offsets,
                espacamento: espacamentoEntreLinhasM,
                quantidade: quantidade
            )
            if custo < melhorCusto {
                melhorCusto = custo
                melhorNormal = normal
                melhorLinhas = linhas
            }
        }
        let bruta = SIMD2(-melhorNormal.y, melhorNormal.x)
        let comprimento = simd_length(bruta)
        let direcao = comprimento > 1e-9 ? bruta / comprimento : SIMD2<Double>(1, 0)
        return AtribuicaoLinhas(linhas: melhorLinhas, direcao: direcao)
    }

    /// Espaçamentos, em centímetros, medidos ao longo da direção da linha.
    /// O resultado tem uma lista por linha, mesmo quando a linha ficou vazia.
    static func espacamentosCm(
        pontos: [SIMD2<Double>],
        linhas: [Int],
        quantidadeLinhas: Int,
        direcao: SIMD2<Double>
    ) -> [[Double]] {
        let quantidade = max(quantidadeLinhas, 1)
        var indices = Array(repeating: [Int](), count: quantidade)
        for (indice, linha) in linhas.enumerated() where indice < pontos.count {
            let ajustada = min(max(linha, 0), quantidade - 1)
            indices[ajustada].append(indice)
        }
        let eixo = simd_length(direcao) > 1e-9 ? simd_normalize(direcao) : SIMD2<Double>(1, 0)
        return indices.map { grupo in
            let ordenados = grupo.sorted { simd_dot(pontos[$0], eixo) < simd_dot(pontos[$1], eixo) }
            guard ordenados.count >= 2 else { return [] }
            return zip(ordenados, ordenados.dropFirst()).map { a, b in
                abs(simd_dot(pontos[b] - pontos[a], eixo)) * 100
            }
        }
    }

    private static func melhorFase(
        offsets: [Double],
        espacamento: Double,
        quantidade: Int
    ) -> (Double, [Int]) {
        let amostras = 48
        var melhorCusto = Double.greatestFiniteMagnitude
        var melhor = Array(repeating: 0, count: offsets.count)
        for amostra in 0..<amostras {
            let fase = espacamento * Double(amostra) / Double(amostras)
            var brutos: [Int] = []
            brutos.reserveCapacity(offsets.count)
            var custo = 0.0
            for offset in offsets {
                let k = Int(((offset - fase) / espacamento).rounded())
                let centro = fase + Double(k) * espacamento
                let erro = offset - centro
                custo += erro * erro
                brutos.append(k)
            }
            let menor = brutos.min() ?? 0
            let deslocados = brutos.map { $0 - menor }
            let ocupadas = (deslocados.max() ?? 0) + 1
            if ocupadas > quantidade {
                let excesso = Double(ocupadas - quantidade)
                custo += excesso * excesso * espacamento * espacamento * Double(offsets.count)
            }
            let indices = deslocados.map { min(max($0, 0), quantidade - 1) }
            if custo < melhorCusto {
                melhorCusto = custo
                melhor = indices
            }
        }
        return (melhorCusto, melhor)
    }

    private static func eixoPrincipal(_ pontos: [SIMD2<Double>]) -> SIMD2<Double> {
        guard pontos.count >= 2 else { return SIMD2(1, 0) }
        let media = pontos.reduce(SIMD2<Double>.zero, +) / Double(pontos.count)
        var xx = 0.0
        var xy = 0.0
        var yy = 0.0
        for ponto in pontos {
            let d = ponto - media
            xx += d.x * d.x
            xy += d.x * d.y
            yy += d.y * d.y
        }
        let traco = xx + yy
        let determinante = xx * yy - xy * xy
        let discriminante = max(0, traco * traco / 4 - determinante)
        let lambda = traco / 2 + discriminante.squareRoot()
        let vetor: SIMD2<Double>
        if abs(xy) > 1e-9 {
            vetor = SIMD2(lambda - yy, xy)
        } else if xx >= yy {
            vetor = SIMD2(1, 0)
        } else {
            vetor = SIMD2(0, 1)
        }
        let comprimento = simd_length(vetor)
        return comprimento > 1e-9 ? vetor / comprimento : SIMD2(1, 0)
    }
}

import CoreText
import RealityKit
import UIKit
import simd

enum FabricaCena {
    private static let amarelo = UIColor(red: 0.98, green: 0.78, blue: 0.16, alpha: 1)
    private static let tinta = UIColor(red: 0.09, green: 0.16, blue: 0.09, alpha: 1)

    static func marcador(em ponto: SIMD3<Float>, indice: Int, cor: UIColor) -> AnchorEntity {
        let ancora = AnchorEntity(world: ponto)
        ancora.name = "planta-\(indice)"
        let esfera = ModelEntity(
            mesh: .generateSphere(radius: 0.012),
            materials: [UnlitMaterial(color: cor)]
        )
        esfera.name = "planta-\(indice)"
        let anel = ModelEntity(
            mesh: malhaCilindro(altura: 0.003, raio: 0.028),
            materials: [UnlitMaterial(color: .white)]
        )
        anel.position.y = 0.002
        ancora.addChild(anel)
        ancora.addChild(esfera)
        return ancora
    }

    static func previa() -> (AnchorEntity, ModelEntity) {
        let ancora = AnchorEntity(world: SIMD3<Float>(0, 0, 0))
        let esfera = ModelEntity(
            mesh: .generateSphere(radius: 0.009),
            materials: [UnlitMaterial(color: .white)]
        )
        ancora.addChild(esfera)
        return (ancora, esfera)
    }

    /// Linha no plano do solo, com o comprimento da distância horizontal, e um rótulo que
    /// a sessão vira na direção da câmera.
    static func linha(de a: SIMD3<Float>, ate b: SIMD3<Float>, distanciaCm: Double) -> (AnchorEntity, Entity) {
        let (pa, pb) = GeometriaCampo.projetarNoSolo(a, b)
        let meio = (pa + pb) / 2
        let ancora = AnchorEntity(world: meio)
        let elevacao = SIMD3<Float>(0, 0.006, 0)

        if let chao = segmento(
            de: (pa - meio) + elevacao,
            ate: (pb - meio) + elevacao,
            espessura: 0.005,
            cor: amarelo
        ) {
            ancora.addChild(chao)
        }
        if let tick = segmento(de: a - meio, ate: (pa - meio) + elevacao, espessura: 0.003, cor: .white) {
            ancora.addChild(tick)
        }
        if let tick = segmento(de: b - meio, ate: (pb - meio) + elevacao, espessura: 0.003, cor: .white) {
            ancora.addChild(tick)
        }

        let suporte = rotulo(FormatoCampo.numeroCSV(distanciaCm, casas: 1) + " cm")
        suporte.position = SIMD3(0, 0.04, 0)
        ancora.addChild(suporte)
        return (ancora, suporte)
    }

    private static func segmento(
        de a: SIMD3<Float>,
        ate b: SIMD3<Float>,
        espessura: Float,
        cor: UIColor
    ) -> ModelEntity? {
        let delta = b - a
        let comprimento = simd_length(delta)
        guard comprimento >= 0.002 else { return nil }
        let entidade = ModelEntity(
            mesh: .generateBox(width: espessura, height: espessura, depth: comprimento),
            materials: [UnlitMaterial(color: cor)]
        )
        entidade.position = (a + b) / 2
        entidade.orientation = quaternion(de: SIMD3<Float>(0, 0, 1), para: delta)
        return entidade
    }

    private static func rotulo(_ texto: String) -> Entity {
        let malha = MeshResource.generateText(
            texto,
            extrusionDepth: 0.0006,
            font: .systemFont(ofSize: 0.03, weight: .bold),
            containerFrame: .zero,
            alignment: CTTextAlignment.left,
            lineBreakMode: CTLineBreakMode.byClipping
        )
        let letras = ModelEntity(mesh: malha, materials: [UnlitMaterial(color: tinta)])
        let limites = letras.visualBounds(relativeTo: nil)
        letras.position = SIMD3(-limites.center.x, -limites.center.y, 0.001)

        let placa = ModelEntity(
            mesh: .generateBox(
                width: max(limites.extents.x + 0.016, 0.04),
                height: max(limites.extents.y + 0.012, 0.02),
                depth: 0.001
            ),
            materials: [UnlitMaterial(color: .white)]
        )

        let miolo = Entity()
        miolo.addChild(placa)
        miolo.addChild(letras)
        // O texto nasce virado para +Z. O look(at:) aponta o −Z do suporte para a câmera.
        miolo.orientation = simd_quatf(angle: .pi, axis: SIMD3(0, 1, 0))

        let suporte = Entity()
        suporte.addChild(miolo)
        return suporte
    }

    /// Disco cilíndrico montado na mão. `MeshResource.generateCylinder` só existe no iOS 18,
    /// e o app continua com alvo iOS 17.
    private static func malhaCilindro(altura: Float, raio: Float, fatias: Int = 28) -> MeshResource {
        var posicoes: [SIMD3<Float>] = []
        var indices: [UInt32] = []
        let meia = altura / 2
        let centroTopo = UInt32(fatias * 2)
        let centroBase = centroTopo + 1

        for indice in 0..<fatias {
            let angulo = Float(indice) / Float(fatias) * 2 * .pi
            let x = cos(angulo) * raio
            let z = sin(angulo) * raio
            posicoes.append(SIMD3(x, meia, z))
            posicoes.append(SIMD3(x, -meia, z))
        }
        posicoes.append(SIMD3(0, meia, 0))
        posicoes.append(SIMD3(0, -meia, 0))

        for indice in 0..<fatias {
            let proximo = (indice + 1) % fatias
            let topo0 = UInt32(indice * 2)
            let base0 = topo0 + 1
            let topo1 = UInt32(proximo * 2)
            let base1 = topo1 + 1
            indices.append(contentsOf: [
                topo0, base0, topo1,
                topo1, base0, base1,
                topo0, topo1, base0,
                topo1, base1, base0,
                centroTopo, topo0, topo1,
                centroTopo, topo1, topo0,
                centroBase, base0, base1,
                centroBase, base1, base0
            ])
        }

        var descritor = MeshDescriptor(name: "cilindro")
        descritor.positions = MeshBuffer(posicoes)
        descritor.primitives = .triangles(indices)
        if let malha = try? MeshResource.generate(from: [descritor]) {
            return malha
        }
        return .generateBox(width: raio * 2, height: altura, depth: raio * 2)
    }

    private static func quaternion(de origem: SIMD3<Float>, para destino: SIMD3<Float>) -> simd_quatf {
        let comprimentoOrigem = simd_length(origem)
        let comprimentoDestino = simd_length(destino)
        guard comprimentoOrigem > 0.00001, comprimentoDestino > 0.00001 else {
            return simd_quatf(ix: 0, iy: 0, iz: 0, r: 1)
        }
        let u = origem / comprimentoOrigem
        let v = destino / comprimentoDestino
        var produto = simd_dot(u, v)
        if produto > 1 { produto = 1 }
        if produto < -1 { produto = -1 }
        if produto > 0.9995 {
            return simd_quatf(ix: 0, iy: 0, iz: 0, r: 1)
        }
        if produto < -0.9995 {
            let referencia: SIMD3<Float> = abs(u.x) < 0.9 ? SIMD3(1, 0, 0) : SIMD3(0, 1, 0)
            return simd_quatf(angle: .pi, axis: simd_normalize(simd_cross(u, referencia)))
        }
        return simd_quatf(angle: acos(produto), axis: simd_normalize(simd_cross(u, v)))
    }
}

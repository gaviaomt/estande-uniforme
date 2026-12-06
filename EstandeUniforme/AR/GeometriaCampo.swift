import simd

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
}

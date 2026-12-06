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
}

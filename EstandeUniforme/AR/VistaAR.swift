import ARKit
import RealityKit
import SwiftUI

/// ARView com a orientação da Apple por cima, no tamanho certo da tela.
final class SuperficieAR: ARView {
    let coaching = ARCoachingOverlayView()

    required init(frame frameRect: CGRect) {
        super.init(frame: frameRect)
        preparar()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        preparar()
    }

    private func preparar() {
        automaticallyConfigureSession = false
        coaching.translatesAutoresizingMaskIntoConstraints = true
        addSubview(coaching)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        coaching.frame = bounds
    }
}

struct VistaAR: UIViewRepresentable {
    var sessao: SessaoCampo

    func makeUIView(context: Context) -> SuperficieAR {
        let view = SuperficieAR(frame: .zero)
        sessao.anexar(view)
        return view
    }

    func updateUIView(_ uiView: SuperficieAR, context: Context) {}
}

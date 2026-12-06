import ARKit
import RealityKit
import SwiftUI

/// ARView com a orientação da Apple por cima, no tamanho certo da tela.
final class SuperficieAR: ARView {
    let coaching = ARCoachingOverlayView()
    var aoToque: ((CGPoint) -> Void)?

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
        let toque = UITapGestureRecognizer(target: self, action: #selector(reconheceuToque(_:)))
        toque.cancelsTouchesInView = false
        addGestureRecognizer(toque)
    }

    @objc private func reconheceuToque(_ gesto: UITapGestureRecognizer) {
        guard !coaching.isActive else { return }
        aoToque?(gesto.location(in: self))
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

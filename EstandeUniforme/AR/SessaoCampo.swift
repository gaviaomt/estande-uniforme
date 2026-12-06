import ARKit
import Combine
import Foundation
import Observation
import RealityKit
import UIKit

/// Sessão de medição. Os pontos ficam na memória até a amostra ser salva.
/// A distância gravada é sempre a horizontal, no plano do solo.
@Observable
final class SessaoCampo {
    let xrefCm: Double
    let linhaCm: Double

    private(set) var espacamentosCm: [Double] = []
    private(set) var quantidadePontos = 0
    private(set) var temPrevia = false
    private(set) var possuiLiDAR = false
    private(set) var avaliouSensor = false
    private(set) var coachingAtivo = false
    private(set) var mostrarMalha = false
    var instrucao = "Aponte o círculo para a base da planta."
    var alerta: String?

    @ObservationIgnored private weak var arView: ARView?
    @ObservationIgnored private var inscricao: (any Cancellable)?
    @ObservationIgnored private var delegadoCoaching: DelegadoCoaching?
    @ObservationIgnored private var pontos: [SIMD3<Float>] = []
    @ObservationIgnored private var marcadores: [AnchorEntity] = []
    @ObservationIgnored private var linhas: [AnchorEntity] = []
    @ObservationIgnored private var rotulos: [Entity] = []
    @ObservationIgnored private var ancoraPrevia: AnchorEntity?
    @ObservationIgnored private var esferaPrevia: ModelEntity?
    @ObservationIgnored private var ultimaPrevia: SIMD3<Float>?
    @ObservationIgnored private var ultimoRaycast: TimeInterval = 0
    @ObservationIgnored private var ultimoRotulo: TimeInterval = 0
    @ObservationIgnored private var jaIniciou = false

    var resumo: ResumoEstande {
        AvaliadorEstande.resumir(
            espacamentosCm: espacamentosCm,
            xrefCm: xrefCm,
            espacamentoEntreLinhasCm: linhaCm
        )
    }

    init(xrefCm: Double, linhaCm: Double) {
        self.xrefCm = xrefCm
        self.linhaCm = linhaCm
    }

    func anexar(_ view: SuperficieAR) {
        if arView === view, jaIniciou { return }
        arView = view

        let delegado = DelegadoCoaching()
        delegado.aoAtivar = { [weak self] in self?.coachingAtivo = true }
        delegado.aoDesativar = { [weak self] in self?.coachingAtivo = false }
        delegado.aoReiniciar = { [weak self] in self?.reiniciarRastreio() }
        delegadoCoaching = delegado
        view.coaching.delegate = delegado
        view.coaching.session = view.session
        view.coaching.goal = .horizontalPlane
        view.coaching.activatesAutomatically = true

        inscricao?.cancel()
        inscricao = view.scene.subscribe(to: SceneEvents.Update.self) { [weak self] _ in
            self?.quadroAtualizou()
        }

        guard ARWorldTrackingConfiguration.isSupported else {
            instrucao = "Este aparelho não suporta medição com a câmera."
            avaliouSensor = true
            return
        }

        let config = fazerConfiguracao()
        view.session.run(config, options: [.resetTracking, .removeExistingAnchors])
        jaIniciou = true
        aplicarMalha()
        if !pontos.isEmpty && marcadores.isEmpty {
            reconstruir()
        }
    }

    func pausar() {
        arView?.session.pause()
    }

    func retomar() {
        guard jaIniciou, let arView else { return }
        arView.session.run(fazerConfiguracao(), options: [])
        if marcadores.isEmpty && !pontos.isEmpty {
            reconstruir()
        }
    }

    func marcar() {
        guard arView != nil else { return }
        guard let ponto = buscarPonto() ?? ultimaPrevia else {
            alerta = "Sem superfície. Aponte o círculo para o solo, na base da planta, e mova o iPhone devagar."
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
            return
        }

        if let anterior = pontos.last {
            let cm = GeometriaCampo.distanciaHorizontalCm(anterior, ponto)
            if cm < 1 {
                alerta = "Ponto quase no mesmo lugar do anterior. Avance até a próxima planta."
                UINotificationFeedbackGenerator().notificationOccurred(.warning)
                return
            }
            if cm > 1_000 {
                alerta = "Esse ponto ficou a \(FormatoCampo.metros(cm / 100)) do anterior. Aproxime o iPhone da base da planta."
                UINotificationFeedbackGenerator().notificationOccurred(.warning)
                return
            }
            guard let arView else { return }
            let (linha, rotulo) = FabricaCena.linha(de: anterior, ate: ponto, distanciaCm: cm)
            arView.scene.addAnchor(linha)
            linhas.append(linha)
            rotulos.append(rotulo)
            espacamentosCm = espacamentosCm + [cm]
        }

        guard let arView else { return }
        let marcador = FabricaCena.marcador(em: ponto)
        arView.scene.addAnchor(marcador)
        marcadores.append(marcador)
        pontos.append(ponto)
        quantidadePontos = pontos.count
        alerta = nil
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    func desfazer() {
        guard !pontos.isEmpty else { return }
        if pontos.count >= 2, let linha = linhas.popLast() {
            arView?.scene.removeAnchor(linha)
            rotulos.removeLast()
            var copia = espacamentosCm
            copia.removeLast()
            espacamentosCm = copia
        }
        if let marcador = marcadores.popLast() {
            arView?.scene.removeAnchor(marcador)
        }
        pontos.removeLast()
        quantidadePontos = pontos.count
        alerta = nil
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func definirMalha(_ ligada: Bool) {
        mostrarMalha = ligada
        aplicarMalha()
    }

    func reiniciar() {
        for ancora in marcadores + linhas {
            arView?.scene.removeAnchor(ancora)
        }
        if let ancoraPrevia {
            arView?.scene.removeAnchor(ancoraPrevia)
        }
        marcadores.removeAll()
        linhas.removeAll()
        rotulos.removeAll()
        pontos.removeAll()
        ancoraPrevia = nil
        esferaPrevia = nil
        ultimaPrevia = nil
        espacamentosCm = []
        quantidadePontos = 0
        temPrevia = false
        alerta = nil
    }

    private func reiniciarRastreio() {
        reiniciar()
        guard let arView else { return }
        arView.session.run(fazerConfiguracao(), options: [.resetTracking, .removeExistingAnchors])
        alerta = "O mapeamento recomeçou. Marque as plantas outra vez."
    }

    private func quadroAtualizou() {
        let agora = CACurrentMediaTime()
        if agora - ultimoRaycast >= 0.08 {
            ultimoRaycast = agora
            if let ponto = buscarPonto() {
                ultimaPrevia = ponto
                posicionarPrevia(ponto)
                if !temPrevia { temPrevia = true }
            } else {
                ultimaPrevia = nil
                removerPrevia()
                if temPrevia { temPrevia = false }
            }
            atualizarInstrucao()
        }
        if agora - ultimoRotulo >= 0.12 {
            ultimoRotulo = agora
            atualizarRotulos()
        }
    }

    private func buscarPonto() -> SIMD3<Float>? {
        guard let arView, arView.bounds.width > 1, arView.bounds.height > 1 else { return nil }
        let centro = CGPoint(x: arView.bounds.midX, y: arView.bounds.midY)
        let tentativas: [(ARRaycastQuery.Target, ARRaycastQuery.TargetAlignment)] = [
            (.existingPlaneGeometry, .any),
            (.existingPlaneGeometry, .horizontal),
            (.estimatedPlane, .horizontal),
            (.existingPlaneInfinite, .horizontal)
        ]
        for (alvo, alinhamento) in tentativas {
            guard let consulta = arView.makeRaycastQuery(from: centro, allowing: alvo, alignment: alinhamento) else {
                continue
            }
            if let resultado = arView.session.raycast(consulta).first {
                let coluna = resultado.worldTransform.columns.3
                return SIMD3(coluna.x, coluna.y, coluna.z)
            }
        }
        return nil
    }

    private func posicionarPrevia(_ ponto: SIMD3<Float>) {
        guard let arView else { return }
        if esferaPrevia == nil {
            let (ancora, esfera) = FabricaCena.previa()
            arView.scene.addAnchor(ancora)
            ancoraPrevia = ancora
            esferaPrevia = esfera
        }
        esferaPrevia?.position = ponto
    }

    private func removerPrevia() {
        if let ancoraPrevia {
            arView?.scene.removeAnchor(ancoraPrevia)
        }
        ancoraPrevia = nil
        esferaPrevia = nil
    }

    private func atualizarRotulos() {
        guard let arView else { return }
        let camera = arView.cameraTransform.translation
        for rotulo in rotulos {
            let posicao = rotulo.position(relativeTo: nil)
            if simd_distance(camera, posicao) < 0.05 { continue }
            rotulo.look(at: camera, from: posicao, upVector: SIMD3<Float>(0, 1, 0), relativeTo: nil)
        }
    }

    private func atualizarInstrucao() {
        guard let frame = arView?.session.currentFrame else { return }
        let texto: String
        switch frame.camera.trackingState {
        case .normal:
            texto = quantidadePontos == 0
                ? "Aponte o círculo para a base da primeira planta."
                : "Aponte o círculo para a base da próxima planta."
        case .limited(let motivo):
            switch motivo {
            case .initializing:
                texto = "Mova o iPhone devagar até o solo ficar mapeado."
            case .relocalizing:
                texto = "Reencontrando o ambiente. Aponte de novo para a linha."
            case .excessiveMotion:
                texto = "Devagar. O movimento está rápido demais."
            case .insufficientFeatures:
                texto = "Pouca textura. Aponte para terra ou palha, não para um ponto liso."
            @unknown default:
                texto = "Rastreamento limitado. Continue mapeando o solo."
            }
        case .notAvailable:
            texto = "A câmera não está disponível agora."
        }
        if instrucao != texto {
            instrucao = texto
        }
    }

    private func reconstruir() {
        guard let arView else { return }
        for (indice, ponto) in pontos.enumerated() {
            let marcador = FabricaCena.marcador(em: ponto)
            arView.scene.addAnchor(marcador)
            marcadores.append(marcador)
            if indice > 0 {
                let anterior = pontos[indice - 1]
                let cm = GeometriaCampo.distanciaHorizontalCm(anterior, ponto)
                let (linha, rotulo) = FabricaCena.linha(de: anterior, ate: ponto, distanciaCm: cm)
                arView.scene.addAnchor(linha)
                linhas.append(linha)
                rotulos.append(rotulo)
            }
        }
    }

    private func fazerConfiguracao() -> ARWorldTrackingConfiguration {
        let config = ARWorldTrackingConfiguration()
        config.worldAlignment = .gravity
        config.planeDetection = [.horizontal]
        let lidar = ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh)
        if lidar {
            config.sceneReconstruction = .mesh
        }
        if possuiLiDAR != lidar { possuiLiDAR = lidar }
        if !avaliouSensor { avaliouSensor = true }
        if ARWorldTrackingConfiguration.supportsFrameSemantics(.sceneDepth) {
            config.frameSemantics = .sceneDepth
        }
        return config
    }

    private func aplicarMalha() {
        guard let arView else { return }
        var opcoes = arView.debugOptions
        if mostrarMalha && possuiLiDAR {
            opcoes.insert(.showSceneUnderstanding)
        } else {
            opcoes.remove(.showSceneUnderstanding)
        }
        arView.debugOptions = opcoes
    }
}

final class DelegadoCoaching: NSObject, ARCoachingOverlayViewDelegate {
    var aoAtivar: () -> Void = {}
    var aoDesativar: () -> Void = {}
    var aoReiniciar: () -> Void = {}

    func coachingOverlayViewWillActivate(_ coachingOverlayView: ARCoachingOverlayView) {
        aoAtivar()
    }

    func coachingOverlayViewDidDeactivate(_ coachingOverlayView: ARCoachingOverlayView) {
        aoDesativar()
    }

    func coachingOverlayViewDidRequestSessionReset(_ coachingOverlayView: ARCoachingOverlayView) {
        aoReiniciar()
    }
}

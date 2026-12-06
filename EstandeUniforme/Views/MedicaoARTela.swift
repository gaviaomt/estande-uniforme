import ARKit
import SwiftData
import SwiftUI

struct MedicaoARTela: View {
    let config: ConfiguracaoAmostra
    var aoSalvar: (UUID) -> Void

    @Environment(\.modelContext) private var contexto
    @Environment(\.dismiss) private var dismiss
    @StateObject private var localizador = ServicoLocalizacao()
    @State private var sessao: SessaoCampo
    @State private var confirmarSaida = false
    @State private var confirmarReinicio = false
    @State private var erro: String?
    @State private var salvou = false
    @State private var tarefaAlerta: Task<Void, Never>?

    init(config: ConfiguracaoAmostra, aoSalvar: @escaping (UUID) -> Void) {
        self.config = config
        self.aoSalvar = aoSalvar
        _sessao = State(initialValue: SessaoCampo(
            xrefCm: config.xrefCm,
            linhaCm: config.espacamentoEntreLinhasCm,
            quantidadeLinhas: config.quantidadeLinhas
        ))
    }

    var body: some View {
        Group {
            if ARWorldTrackingConfiguration.isSupported {
                camera
                    .toolbarColorScheme(.dark, for: .navigationBar)
                    .toolbarBackground(.hidden, for: .navigationBar)
            } else {
                semCamera
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .tabBar)
        .toolbar { barra }
        .alert("Não gravou", isPresented: erroAberto) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(erro ?? "")
        }
        .confirmationDialog("Sair sem salvar?", isPresented: $confirmarSaida, titleVisibility: .visible) {
            Button("Sair e descartar", role: .destructive) { dismiss() }
            Button("Continuar medindo", role: .cancel) {}
        } message: {
            Text("Os pontos desta linha ainda não foram salvos.")
        }
        .confirmationDialog("Apagar os pontos desta linha?", isPresented: $confirmarReinicio, titleVisibility: .visible) {
            Button("Apagar e recomeçar", role: .destructive) { sessao.reiniciar() }
            Button("Cancelar", role: .cancel) {}
        }
        .onAppear {
            sessao.retomar()
            if config.registrarLocalizacao { localizador.pedir() }
        }
        .onDisappear {
            sessao.pausar()
            tarefaAlerta?.cancel()
        }
        .onChange(of: sessao.alerta) { _, novo in
            tarefaAlerta?.cancel()
            guard let novo else { return }
            tarefaAlerta = Task {
                try? await Task.sleep(for: .seconds(3.4))
                guard !Task.isCancelled else { return }
                if sessao.alerta == novo { sessao.alerta = nil }
            }
        }
    }

    private var camera: some View {
        GeometryReader { geo in
            ZStack {
                VistaAR(sessao: sessao)
                if !sessao.coachingAtivo {
                    Retículo(ativo: sessao.temPrevia)
                        .position(x: geo.size.width / 2, y: geo.size.height / 2)
                    VStack(spacing: 10) {
                        hud
                            .padding(.top, geo.safeAreaInsets.top + 6)
                        Spacer()
                        if let alerta = sessao.alerta {
                            Text(alerta)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .multilineTextAlignment(.center)
                                .padding(12)
                                .frame(maxWidth: .infinity)
                                .background(Color.black.opacity(0.72), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        controles
                            .padding(.bottom, geo.safeAreaInsets.bottom + 8)
                    }
                    .padding(.horizontal, 12)
                }
            }
        }
        .ignoresSafeArea()
        .background(Color.black)
    }

    private var hud: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(sessao.instrucao)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
            if sessao.quantidadeLinhas > 1 {
                contagemDeLinhas
            }
            if sessao.espacamentosCm.isEmpty {
                Text("Xref \(FormatoCampo.cm(config.xrefCm)) cm · \(FormatoCampo.cm(config.espacamentoEntreLinhasCm)) entre linhas")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.85))
                if config.quantidadeLinhas > 1 {
                    Text("Toque um marcador para passá-lo à próxima linha.")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.75))
                }
                Text(TextoLimites.frase(xrefCm: config.xrefCm))
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.75))
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                hudNumeros
            }
            if sessao.avaliouSensor && !sessao.possuiLiDAR {
                Text("Este iPhone não tem LiDAR. A medida usa o plano estimado e é menos precisa.")
                    .font(.caption2)
                    .foregroundStyle(Color.yellow)
                NavigationLink {
                    MedicaoManualTela(config: config, aoSalvar: aoSalvar)
                } label: {
                    Text("Digitar na trena")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white)
                }
            }
            if config.registrarLocalizacao, let mensagem = localizador.mensagem {
                Text(mensagem)
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.8))
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.black.opacity(0.5), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var contagemDeLinhas: some View {
        HStack(spacing: 8) {
            ForEach(0..<sessao.quantidadeLinhas, id: \.self) { indice in
                let total = indice < sessao.contagemPorLinha.count ? sessao.contagemPorLinha[indice] : 0
                Text("L\(indice + 1) \(total)")
                    .font(.caption.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(CoresCampo.linha(indice), in: Capsule())
            }
        }
    }

    private var hudNumeros: some View {
        let resumo = sessao.resumo
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 12) {
                numeroHUD("Última", FormatoCampo.cm(resumo.espacamentos.last?.valorCm ?? 0))
                numeroHUD("Média", FormatoCampo.cm(resumo.mediaCm))
                numeroHUD("CV", FormatoCampo.percentual(resumo.cvPercent))
            }
            HStack(spacing: 12) {
                numeroHUD("Normais", FormatoCampo.percentual(resumo.percentualNormais))
                numeroHUD("Plantas/m", FormatoCampo.plantasPorMetro(resumo.plantasPorMetro))
                Text(resumo.qualidade.titulo)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(CoresCampo.qualidade(resumo.qualidade), in: Capsule())
            }
        }
        .foregroundStyle(.white)
    }

    private func numeroHUD(_ titulo: String, _ valor: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(titulo)
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.7))
            Text(valor)
                .font(.subheadline.weight(.bold))
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private var controles: some View {
        VStack(spacing: 12) {
            HStack(alignment: .center, spacing: 18) {
                botaoLateral(
                    titulo: "Desfazer",
                    sistema: "arrow.uturn.backward",
                    habilitado: sessao.quantidadePontos > 0
                ) {
                    sessao.desfazer()
                }
                Button {
                    sessao.marcar()
                } label: {
                    ZStack {
                        Circle()
                            .fill(sessao.temPrevia ? CoresCampo.folha : Color.gray.opacity(0.85))
                            .frame(width: 84, height: 84)
                        Circle()
                            .stroke(Color.white, lineWidth: 3)
                            .frame(width: 72, height: 72)
                        Image(systemName: "plus")
                            .font(.system(size: 30, weight: .bold))
                            .foregroundStyle(.white)
                    }
                }
                .accessibilityLabel("Marcar planta")
                botaoLateral(
                    titulo: "Reiniciar",
                    sistema: "arrow.counterclockwise",
                    habilitado: sessao.quantidadePontos > 0
                ) {
                    confirmarReinicio = true
                }
            }
            Text(rotuloContagem)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.white)
            Button {
                concluir()
            } label: {
                Text("Concluir amostra")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .tint(CoresCampo.folha)
            .disabled(sessao.espacamentosCm.isEmpty)
        }
        .padding(14)
        .background(Color.black.opacity(0.5), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var rotuloContagem: String {
        if sessao.quantidadePontos == 0 {
            return "Nenhuma planta marcada"
        }
        let plantas = sessao.quantidadePontos == 1 ? "1 planta" : "\(sessao.quantidadePontos) plantas"
        let espacos = sessao.espacamentosCm.count == 1 ? "1 espaçamento" : "\(sessao.espacamentosCm.count) espaçamentos"
        if sessao.quantidadeLinhas > 1 {
            return "\(plantas) · \(sessao.quantidadeLinhas) linhas · \(espacos)"
        }
        return "\(plantas) · \(espacos)"
    }

    private func botaoLateral(titulo: String, sistema: String, habilitado: Bool, acao: @escaping () -> Void) -> some View {
        Button(action: acao) {
            VStack(spacing: 4) {
                Image(systemName: sistema)
                    .font(.body.weight(.semibold))
                    .frame(width: 52, height: 52)
                    .background(Color.white.opacity(habilitado ? 0.92 : 0.35), in: Circle())
                    .foregroundStyle(Color.black.opacity(habilitado ? 0.85 : 0.4))
                Text(titulo)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.white.opacity(habilitado ? 1 : 0.45))
            }
        }
        .disabled(!habilitado)
        .accessibilityLabel(titulo)
    }

    @ToolbarContentBuilder
    private var barra: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button(action: pedirSaida) {
                Label("Sair", systemImage: "xmark")
            }
            .accessibilityLabel("Sair da medição")
        }
        ToolbarItem(placement: .principal) {
            Text(config.nome)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
        }
        if sessao.possuiLiDAR {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    sessao.definirMalha(!sessao.mostrarMalha)
                } label: {
                    Image(systemName: sessao.mostrarMalha ? "square.grid.3x3.fill" : "square.grid.3x3")
                }
                .accessibilityLabel(sessao.mostrarMalha ? "Ocultar malha do LiDAR" : "Mostrar malha do LiDAR")
            }
        }
    }

    private var semCamera: some View {
        VStack(spacing: 16) {
            Image(systemName: "camera.fill")
                .font(.system(size: 40))
                .foregroundStyle(CoresCampo.folha)
            Text("A medição com a câmera precisa de um iPhone.")
                .font(.title3.weight(.semibold))
                .multilineTextAlignment(.center)
            Text("No simulador, ou num aparelho sem câmera utilizável, digite os espaçamentos medidos na trena. O cálculo é o mesmo.")
                .font(.subheadline)
                .foregroundStyle(CoresCampo.tintaSuave)
                .multilineTextAlignment(.center)
            NavigationLink {
                MedicaoManualTela(config: config, aoSalvar: aoSalvar)
            } label: {
                Text("Digitar espaçamentos")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .tint(CoresCampo.folha)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(CoresCampo.fundo.ignoresSafeArea())
    }

    private var erroAberto: Binding<Bool> {
        Binding(
            get: { erro != nil },
            set: { if !$0 { erro = nil } }
        )
    }

    private func pedirSaida() {
        if sessao.quantidadePontos > 0 && !salvou {
            confirmarSaida = true
        } else {
            dismiss()
        }
    }

    private func concluir() {
        do {
            let id = try GravadorAmostra.gravar(
                config: config,
                espacamentosPorLinha: sessao.espacamentosPorLinha,
                origem: OrigemMedicao.camera,
                usouLiDAR: sessao.possuiLiDAR,
                latitude: localizador.coordenada?.latitude,
                longitude: localizador.coordenada?.longitude,
                contexto: contexto
            )
            salvou = true
            aoSalvar(id)
        } catch {
            erro = "Não foi possível gravar a amostra. \(error.localizedDescription)"
        }
    }
}

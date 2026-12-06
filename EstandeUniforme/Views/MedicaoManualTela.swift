import SwiftData
import SwiftUI

private struct ItemManual: Identifiable {
    let id = UUID()
    var cm: Double
}

struct MedicaoManualTela: View {
    let config: ConfiguracaoAmostra
    var espacamentosIniciais: [Double] = []
    var espacamentosIniciaisPorLinha: [[Double]] = []
    var aoSalvar: (UUID) -> Void

    @Environment(\.modelContext) private var contexto
    @Environment(\.dismiss) private var dismiss
    @StateObject private var localizador = ServicoLocalizacao()
    @State private var texto = ""
    @State private var linhaVisivel = 0
    @State private var itens: [[ItemManual]]
    @State private var mensagem: String?
    @State private var confirmarSaida = false
    @State private var confirmarLimpar = false
    @State private var erro: String?
    @State private var salvou = false
    @FocusState private var foco: CampoFoco?

    init(
        config: ConfiguracaoAmostra,
        espacamentosIniciais: [Double] = [],
        espacamentosIniciaisPorLinha: [[Double]] = [],
        aoSalvar: @escaping (UUID) -> Void
    ) {
        self.config = config
        self.espacamentosIniciais = espacamentosIniciais
        self.espacamentosIniciaisPorLinha = espacamentosIniciaisPorLinha
        self.aoSalvar = aoSalvar
        let quantidade = max(config.quantidadeLinhas, 1)
        var listas = Array(repeating: [ItemManual](), count: quantidade)
        let origem = espacamentosIniciaisPorLinha.isEmpty ? [espacamentosIniciais] : espacamentosIniciaisPorLinha
        for (indice, grupo) in origem.enumerated() where indice < listas.count {
            listas[indice] = grupo.map { ItemManual(cm: $0) }
        }
        _itens = State(initialValue: listas)
    }

    private var espacamentos: [Double] { itens[linhaVisivel].map(\.cm) }

    private var totalEspacamentos: Int { itens.reduce(0) { $0 + $1.count } }

    private var resumo: ResumoEstande {
        AvaliadorEstande.resumir(
            espacamentosCm: espacamentos,
            xrefCm: config.xrefCm,
            espacamentoEntreLinhasCm: config.espacamentoEntreLinhasCm
        )
    }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Alvo \(FormatoCampo.cm(config.xrefCm)) cm · linha \(FormatoCampo.cm(config.espacamentoEntreLinhasCm)) cm")
                        .font(.subheadline.weight(.semibold))
                    Text(TextoLimites.frase(xrefCm: config.xrefCm))
                        .font(.caption)
                        .foregroundStyle(CoresCampo.tintaSuave)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Digite cada espaçamento em centímetros, na ordem da linha, como na trena. Vírgula ou ponto servem.")
                        .font(.caption)
                        .foregroundStyle(CoresCampo.tintaSuave)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if itens.count > 1 {
                Section("Linha") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(itens.indices, id: \.self) { indice in
                                Button {
                                    linhaVisivel = indice
                                } label: {
                                    Text("Linha \(indice + 1)")
                                        .font(.subheadline.weight(.semibold))
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(linhaVisivel == indice ? CoresCampo.linha(indice) : CoresCampo.cartao, in: Capsule())
                                        .foregroundStyle(linhaVisivel == indice ? Color.white : Color.primary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }

            Section("Espaçamento") {
                HStack(spacing: 12) {
                    TextField("cm", text: $texto)
                        .keyboardType(.decimalPad)
                        .focused($foco, equals: .manual)
                        .font(.system(.title3, design: .rounded).weight(.semibold))
                        .monospacedDigit()
                    Button("Adicionar") { adicionar() }
                        .buttonStyle(.borderedProminent)
                        .tint(CoresCampo.folha)
                }
                if let mensagem {
                    Text(mensagem)
                        .font(.caption)
                        .foregroundStyle(CoresCampo.falha)
                }
                if config.registrarLocalizacao, let textoGPS = localizador.mensagem {
                    Text(textoGPS)
                        .font(.caption)
                        .foregroundStyle(CoresCampo.tintaSuave)
                }
            }

            if !itens[linhaVisivel].isEmpty {
                Section("Resumo") {
                    HStack {
                        SeloQualidade(qualidade: resumo.qualidade, compacto: true)
                        Spacer()
                        Text("\(itens[linhaVisivel].count) espaçamentos")
                            .font(.subheadline)
                            .foregroundStyle(CoresCampo.tintaSuave)
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Média \(FormatoCampo.cm(resumo.mediaCm)) cm · CV \(FormatoCampo.percentual(resumo.cvPercent))")
                        Text("Normais \(FormatoCampo.percentual(resumo.percentualNormais)) · duplas \(resumo.totalDuplas) · falhas \(resumo.totalFalhas)")
                        Text("\(FormatoCampo.plantasPorMetro(resumo.plantasPorMetro)) plantas/m · \(FormatoCampo.populacao(resumo.populacaoPorHectare)) /ha")
                    }
                    .font(.subheadline)
                    .monospacedDigit()
                    .fixedSize(horizontal: false, vertical: true)
                    if let aviso = AvaliadorEstande.avisoTamanho(quantidadeEspacamentos: itens[linhaVisivel].count) {
                        Text(aviso)
                            .font(.caption)
                            .foregroundStyle(CoresCampo.tintaSuave)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                Section("Na ordem da linha") {
                    ForEach(Array(itens[linhaVisivel].enumerated()), id: \.element.id) { indice, item in
                        HStack {
                            Text("\(indice + 1)")
                                .foregroundStyle(.secondary)
                                .frame(width: 28, alignment: .leading)
                                .monospacedDigit()
                            Text(FormatoCampo.cm(item.cm) + " cm")
                                .monospacedDigit()
                            Spacer()
                            SeloClasse(
                                classe: AvaliadorEstande.classificar(
                                    espacamentoCm: item.cm,
                                    xrefCm: config.xrefCm
                                )
                            )
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                itens[linhaVisivel].removeAll { $0.id == item.id }
                            } label: {
                                Label("Apagar", systemImage: "trash")
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Digitar")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .tabBar)
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            Button(action: concluir) {
                Text("Concluir amostra")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .tint(CoresCampo.folha)
            .disabled(totalEspacamentos == 0)
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .background(.ultraThinMaterial)
        }
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Sair") { pedirSaida() }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        itens[linhaVisivel].removeLast()
                    } label: {
                        Label("Desfazer último", systemImage: "arrow.uturn.backward")
                    }
                    .disabled(itens[linhaVisivel].isEmpty)
                    Button(role: .destructive) {
                        confirmarLimpar = true
                    } label: {
                        Label("Apagar todos", systemImage: "trash")
                    }
                    .disabled(itens[linhaVisivel].isEmpty)
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .accessibilityLabel("Mais ações")
            }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("OK") { foco = nil }
            }
        }
        .alert("Não gravou", isPresented: erroAberto) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(erro ?? "")
        }
        .confirmationDialog("Sair sem salvar?", isPresented: $confirmarSaida, titleVisibility: .visible) {
            Button("Sair e descartar", role: .destructive) { dismiss() }
            Button("Continuar", role: .cancel) {}
        } message: {
            Text("Os espaçamentos digitados ainda não foram salvos.")
        }
        .confirmationDialog("Apagar todos os espaçamentos?", isPresented: $confirmarLimpar, titleVisibility: .visible) {
            Button("Apagar", role: .destructive) { itens[linhaVisivel].removeAll() }
            Button("Cancelar", role: .cancel) {}
        }
        .onAppear {
            if config.registrarLocalizacao { localizador.pedir() }
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: totalEspacamentos)
    }

    private var erroAberto: Binding<Bool> {
        Binding(get: { erro != nil }, set: { if !$0 { erro = nil } })
    }

    private func adicionar() {
        guard let valor = NumeroCampo.interpretar(texto) else {
            mensagem = "Digite o espaçamento em centímetros. Vírgula ou ponto servem."
            return
        }
        guard valor > 0 else {
            mensagem = "O espaçamento precisa ser maior que zero."
            return
        }
        guard valor <= 1_000 else {
            mensagem = "Valor acima de 10 m. Confira a leitura da trena."
            return
        }
        itens[linhaVisivel].append(ItemManual(cm: valor))
        texto = ""
        mensagem = nil
    }

    private func pedirSaida() {
        if totalEspacamentos > 0 && !salvou {
            confirmarSaida = true
        } else {
            dismiss()
        }
    }

    private func concluir() {
        foco = nil
        do {
            let id = try GravadorAmostra.gravar(
                config: config,
                espacamentosPorLinha: itens.map { $0.map(\.cm) },
                origem: OrigemMedicao.manual,
                usouLiDAR: false,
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

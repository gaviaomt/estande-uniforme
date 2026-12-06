import SwiftData
import SwiftUI

struct TelaInicial: View {
    @Binding var caminho: NavigationPath
    @Query(sort: \Amostra.criadaEm, order: .reverse) private var amostras: [Amostra]

    @State private var modo = ModoAlvo.centimetros
    @State private var xrefCm = 30.0
    @State private var plantasPorMetro = 100.0 / 30.0
    @State private var linhaCm = 45.0
    @State private var nome = ""
    @State private var gps = false
    @FocusState private var foco: CampoFoco?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Text("Marque a base de cada planta na linha. O app separa espaçamento normal, dupla e falha e estima a população.")
                    .font(.subheadline)
                    .foregroundStyle(CoresCampo.tintaSuave)
                    .fixedSize(horizontal: false, vertical: true)

                presets

                VStack(alignment: .leading, spacing: 8) {
                    Text("Como informar o alvo")
                        .font(.subheadline.weight(.semibold))
                    Picker("Como informar o alvo", selection: $modo) {
                        ForEach(ModoAlvo.allCases) { item in
                            Text(item.titulo).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                if modo == .centimetros {
                    ControleNumero(
                        titulo: "Espaçamento alvo (Xref)",
                        unidade: "cm",
                        valor: $xrefCm,
                        passo: 1,
                        minimo: 1,
                        maximo: 200,
                        casas: 1,
                        foco: $foco,
                        campo: .alvo
                    )
                } else {
                    ControleNumero(
                        titulo: "Plantas por metro",
                        unidade: "pl/m",
                        valor: $plantasPorMetro,
                        passo: 0.5,
                        minimo: 0.5,
                        maximo: 40,
                        casas: 2,
                        foco: $foco,
                        campo: .alvo
                    )
                }

                ControleNumero(
                    titulo: "Espaçamento entre linhas",
                    unidade: "cm",
                    valor: $linhaCm,
                    passo: 5,
                    minimo: 15,
                    maximo: 200,
                    casas: 1,
                    foco: $foco,
                    campo: .linha
                )

                caixaAlvo

                VStack(alignment: .leading, spacing: 8) {
                    Text("Talhão ou parcela")
                        .font(.subheadline.weight(.semibold))
                    TextField("Ex.: Talhão norte, híbrido 30F53", text: $nome)
                        .textInputAutocapitalization(.words)
                        .focused($foco, equals: .nome)
                        .padding(12)
                        .background(CoresCampo.cartao, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(CoresCampo.folha.opacity(0.28), lineWidth: 1)
                        )
                }

                Toggle(isOn: $gps) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Gravar localização")
                            .font(.subheadline.weight(.semibold))
                        Text("Opcional. Serve para identificar o talhão. A medição funciona sem GPS.")
                            .font(.caption)
                            .foregroundStyle(CoresCampo.tintaSuave)
                    }
                }
                .tint(CoresCampo.folha)

                if let recente = amostras.first {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Última amostra")
                            .font(.subheadline.weight(.semibold))
                        Button {
                            caminho.append(Destino.resultado(recente.identificador))
                        } label: {
                            LinhaAmostra(amostra: recente)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(20)
        }
        .background(CoresCampo.fundo.ignoresSafeArea())
        .navigationTitle("Estande")
        .navigationBarTitleDisplayMode(.large)
        .safeAreaInset(edge: .bottom) { botoes }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink {
                    CriterioView()
                } label: {
                    Image(systemName: "info.circle")
                }
                .accessibilityLabel("Como funciona o critério")
            }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("OK") { foco = nil }
            }
        }
        .onChange(of: modo) { _, novo in
            foco = nil
            switch novo {
            case .plantasPorMetro:
                let convertido = AvaliadorEstande.plantasPorMetro(xrefCm: xrefCm) ?? 3
                plantasPorMetro = min(40, max(0.5, convertido))
            case .centimetros:
                let convertido = AvaliadorEstande.xrefCm(aPartirDePlantasPorMetro: plantasPorMetro) ?? 30
                xrefCm = min(200, max(1, convertido))
            }
        }
    }

    private var presets: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Atalhos")
                .font(.subheadline.weight(.semibold))
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(PresetCultura.todos) { preset in
                        Button {
                            aplicar(preset)
                        } label: {
                            Text(preset.nome)
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(presetAtivo(preset) ? CoresCampo.folha : CoresCampo.cartao, in: Capsule())
                                .foregroundStyle(presetAtivo(preset) ? Color.white : Color.primary)
                                .overlay(
                                    Capsule().stroke(CoresCampo.folha.opacity(presetAtivo(preset) ? 0 : 0.3), lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            Text("Os atalhos são um ponto de partida. Use o espaçamento que a plantadeira foi regulada para fazer.")
                .font(.caption)
                .foregroundStyle(CoresCampo.tintaSuave)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var caixaAlvo: some View {
        CartaoCampo {
            VStack(alignment: .leading, spacing: 6) {
                Text("Se o alvo se cumprir")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(CoresCampo.tintaSuave)
                Text("\(FormatoCampo.plantasPorMetro(ppmEfetivo)) plantas/m")
                    .font(.system(.title2, design: .rounded).weight(.bold))
                    .monospacedDigit()
                Text("\(FormatoCampo.populacao(populacaoAlvo)) plantas/ha")
                    .font(.headline)
                    .monospacedDigit()
                Text("Xref \(FormatoCampo.cm(xrefEfetivo)) cm · linha \(FormatoCampo.cm(linhaCm)) cm")
                    .font(.caption)
                    .foregroundStyle(CoresCampo.tintaSuave)
                Text(TextoLimites.frase(xrefCm: xrefEfetivo))
                    .font(.caption)
                    .foregroundStyle(CoresCampo.tintaSuave)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 4)
            }
        }
    }

    private var botoes: some View {
        VStack(spacing: 10) {
            Text("A distância usada é a horizontal, no plano do solo.")
                .font(.caption)
                .foregroundStyle(CoresCampo.tintaSuave)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button {
                caminho.append(Destino.realidadeAumentada(montar()))
            } label: {
                Label("Medir com a câmera", systemImage: "viewfinder")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .tint(CoresCampo.folha)
            .controlSize(.large)

            Button {
                caminho.append(Destino.manual(montar()))
            } label: {
                Label("Digitar espaçamentos", systemImage: "keyboard")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.bordered)
            .tint(CoresCampo.folha)
            .controlSize(.large)
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(.ultraThinMaterial)
    }

    private var xrefEfetivo: Double {
        switch modo {
        case .centimetros:
            return xrefCm
        case .plantasPorMetro:
            return AvaliadorEstande.xrefCm(aPartirDePlantasPorMetro: plantasPorMetro) ?? xrefCm
        }
    }

    private var ppmEfetivo: Double {
        AvaliadorEstande.plantasPorMetro(xrefCm: xrefEfetivo) ?? 0
    }

    private var populacaoAlvo: Double {
        AvaliadorEstande.populacaoPorHectare(
            plantasPorMetro: ppmEfetivo,
            espacamentoEntreLinhasCm: linhaCm
        )
    }

    private func presetAtivo(_ preset: PresetCultura) -> Bool {
        modo == .centimetros
            && abs(xrefCm - preset.xrefCm) < 0.05
            && abs(linhaCm - preset.linhaCm) < 0.05
    }

    private func aplicar(_ preset: PresetCultura) {
        foco = nil
        modo = .centimetros
        xrefCm = preset.xrefCm
        linhaCm = preset.linhaCm
        plantasPorMetro = AvaliadorEstande.plantasPorMetro(xrefCm: preset.xrefCm) ?? plantasPorMetro
    }

    private func montar() -> ConfiguracaoAmostra {
        foco = nil
        let nomeLimpo = nome.trimmingCharacters(in: .whitespacesAndNewlines)
        let titulo = nomeLimpo.isEmpty ? "Amostra de \(FormatoCampo.data(Date()))" : nomeLimpo
        return ConfiguracaoAmostra(
            nome: titulo,
            xrefCm: xrefEfetivo,
            espacamentoEntreLinhasCm: linhaCm,
            plantasPorMetroAlvo: modo == .plantasPorMetro ? plantasPorMetro : nil,
            registrarLocalizacao: gps
        )
    }
}

#Preview("Início") {
    PreviewDaTelaInicial()
        .modelContainer(PreviewDados.vazio)
        .environment(\.locale, Locale(identifier: "pt_BR"))
}

private struct PreviewDaTelaInicial: View {
    @State private var caminho = NavigationPath()

    var body: some View {
        NavigationStack {
            TelaInicial(caminho: $caminho)
        }
    }
}

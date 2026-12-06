import SwiftData
import SwiftUI

struct TelaInicial: View {
    @Binding var caminho: NavigationPath
    @Query(sort: \Amostra.criadaEm, order: .reverse) private var amostras: [Amostra]

    @State private var sementesPorMetro: Double
    @State private var variedade: String
    @State private var linhaCm: Double
    @State private var quantidadeLinhas: Int
    @State private var gps = false
    @FocusState private var foco: CampoFoco?

    private let atalhosLinha = [45.0, 50.0]

    init(caminho: Binding<NavigationPath>, rascunho: RascunhoMedicao = RascunhoMedicao()) {
        _caminho = caminho
        _sementesPorMetro = State(initialValue: rascunho.sementesPorMetro)
        _variedade = State(initialValue: rascunho.variedade)
        _linhaCm = State(initialValue: rascunho.linhaCm)
        _quantidadeLinhas = State(initialValue: min(8, max(1, rascunho.quantidadeLinhas)))
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Text("Informe a regulagem da plantadeira e a variedade. O app deriva o Xref e separa cada linha em espaçamento normal, dupla e falha.")
                        .font(.subheadline)
                        .foregroundStyle(CoresCampo.tintaSuave)
                        .fixedSize(horizontal: false, vertical: true)

                    ControleNumero(
                        titulo: "Sementes por metro",
                        unidade: "s/m",
                        valor: $sementesPorMetro,
                        passo: 0.5,
                        minimo: 0.5,
                        maximo: 40,
                        casas: 1,
                        foco: $foco,
                        campo: .sementes
                    )

                    campoVariedade

                    ControleNumero(
                        titulo: "Espaçamento entre linhas",
                        unidade: "cm",
                        valor: $linhaCm,
                        passo: 1,
                        minimo: 15,
                        maximo: 100,
                        casas: 1,
                        foco: $foco,
                        campo: .linha
                    )

                    atalhosDeLinha

                    seletorDeLinhas

                    if let aviso = avisoDeLargura {
                        Text(aviso)
                            .font(.caption)
                            .foregroundStyle(CoresCampo.tintaSuave)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    caixaAlvo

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
                .padding(.bottom, 12)
            }

            botoes
        }
        .background(CoresCampo.fundo.ignoresSafeArea())
        .navigationTitle("Estande")
        .navigationBarTitleDisplayMode(.large)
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
    }

    private var campoVariedade: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Variedade")
                .font(.subheadline.weight(.semibold))
            if !variedadesRecentes.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(variedadesRecentes, id: \.self) { item in
                            Button {
                                foco = nil
                                variedade = item
                            } label: {
                                Text(item)
                                    .font(.subheadline.weight(.semibold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(variedadeAtiva(item) ? CoresCampo.folha : CoresCampo.cartao, in: Capsule())
                                    .foregroundStyle(variedadeAtiva(item) ? Color.white : Color.primary)
                                    .overlay(
                                        Capsule().stroke(CoresCampo.folha.opacity(variedadeAtiva(item) ? 0 : 0.3), lineWidth: 1)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            TextField("Ex.: TMG 2383", text: $variedade)
                .textInputAutocapitalization(.characters)
                .focused($foco, equals: .variedade)
                .padding(12)
                .background(CoresCampo.cartao, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(CoresCampo.folha.opacity(0.28), lineWidth: 1)
                )
        }
    }

    private var atalhosDeLinha: some View {
        HStack(spacing: 8) {
            ForEach(atalhosLinha, id: \.self) { valor in
                Button {
                    foco = nil
                    linhaCm = valor
                } label: {
                    Text("\(FormatoCampo.editavel(valor, casas: 0)) cm")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(abs(linhaCm - valor) < 0.05 ? CoresCampo.folha : CoresCampo.cartao, in: Capsule())
                        .foregroundStyle(abs(linhaCm - valor) < 0.05 ? Color.white : Color.primary)
                }
                .buttonStyle(.plain)
            }
            Spacer(minLength: 0)
        }
    }

    private var seletorDeLinhas: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Linhas por medição")
                .font(.subheadline.weight(.semibold))
            Stepper(value: $quantidadeLinhas, in: 1...8) {
                Text("\(quantidadeLinhas) \(quantidadeLinhas == 1 ? "linha" : "linhas")")
                    .font(.body.weight(.semibold))
                    .monospacedDigit()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(CoresCampo.cartao, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }

    private var caixaAlvo: some View {
        CartaoCampo {
            VStack(alignment: .leading, spacing: 6) {
                Text("Se o alvo se cumprir")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(CoresCampo.tintaSuave)
                Text("Xref \(FormatoCampo.cm(xrefEfetivo)) cm")
                    .font(.system(.title2, design: .rounded).weight(.bold))
                    .monospacedDigit()
                Text("\(FormatoCampo.plantasPorMetro(sementesPorMetro)) plantas/m")
                    .font(.headline)
                    .monospacedDigit()
                Text("\(FormatoCampo.populacao(populacaoAlvo)) plantas/ha")
                    .font(.headline)
                    .monospacedDigit()
                Text("Linha \(FormatoCampo.cm(linhaCm)) cm · \(quantidadeLinhas) \(quantidadeLinhas == 1 ? "linha" : "linhas")")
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
            Text("A distância usada é a horizontal, ao longo de cada linha.")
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
        .background(CoresCampo.fundo)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(CoresCampo.folha.opacity(0.18))
                .frame(height: 1)
        }
    }

    private var xrefEfetivo: Double {
        AvaliadorEstande.xrefCm(aPartirDePlantasPorMetro: sementesPorMetro) ?? 0
    }

    private var populacaoAlvo: Double {
        AvaliadorEstande.populacaoPorHectare(
            plantasPorMetro: sementesPorMetro,
            espacamentoEntreLinhasCm: linhaCm
        )
    }

    /// Largura ocupada pelas linhas, em metros. Uma linha não abre faixa.
    private var larguraM: Double {
        Double(max(quantidadeLinhas - 1, 0)) * linhaCm / 100
    }

    private var avisoDeLargura: String? {
        guard larguraM > 1.5 else { return nil }
        return "Essas \(quantidadeLinhas) linhas ocupam cerca de \(FormatoCampo.metros(larguraM)). Dá para medir assim. Se não couberem na tela, segure o iPhone mais alto."
    }

    private var variedadesRecentes: [String] {
        var saida: [String] = []
        var vistas = Set<String>()
        for amostra in amostras {
            let texto = amostra.variedade.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !texto.isEmpty else { continue }
            guard vistas.insert(texto.lowercased()).inserted else { continue }
            saida.append(texto)
            if saida.count == 8 { break }
        }
        return saida
    }

    private func variedadeAtiva(_ item: String) -> Bool {
        variedade.trimmingCharacters(in: .whitespacesAndNewlines).caseInsensitiveCompare(item) == .orderedSame
    }

    private func montar() -> ConfiguracaoAmostra {
        foco = nil
        let variedadeLimpa = variedade.trimmingCharacters(in: .whitespacesAndNewlines)
        let titulo = variedadeLimpa.isEmpty ? "Amostra de \(FormatoCampo.data(Date()))" : variedadeLimpa
        let linhas = min(8, max(1, quantidadeLinhas))
        return ConfiguracaoAmostra(
            nome: titulo,
            xrefCm: xrefEfetivo,
            espacamentoEntreLinhasCm: linhaCm,
            plantasPorMetroAlvo: sementesPorMetro,
            registrarLocalizacao: gps,
            variedade: variedadeLimpa,
            sementesPorMetro: sementesPorMetro,
            quantidadeLinhas: linhas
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

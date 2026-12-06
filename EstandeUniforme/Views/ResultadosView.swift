import Charts
import SwiftData
import SwiftUI

struct ResultadosView: View {
    let amostraID: UUID

    @Query(sort: \Amostra.criadaEm, order: .reverse) private var amostras: [Amostra]
    @Environment(\.modelContext) private var contexto
    @Environment(\.dismiss) private var dismiss
    @State private var arquivo: URL?
    @State private var erroArquivo: String?
    @State private var confirmarApagar = false

    private var amostra: Amostra? {
        amostras.first { $0.identificador == amostraID }
    }

    var body: some View {
        Group {
            if let amostra {
                conteudo(amostra)
            } else {
                ProgressView("Abrindo a amostra…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(CoresCampo.fundo.ignoresSafeArea())
        .navigationTitle("Resultado")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let arquivo {
                ToolbarItem(placement: .topBarTrailing) {
                    ShareLink(item: arquivo, preview: SharePreview("CSV", image: Image(systemName: "tablecells"))) {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .accessibilityLabel("Exportar CSV")
                }
            }
        }
        .task(id: amostra?.identificador) {
            guard let amostra else { return }
            do {
                arquivo = try ExportadorCSV.gravarTemporario(amostra.dadosExportacao())
                erroArquivo = nil
            } catch {
                erroArquivo = "Não foi possível preparar o CSV."
            }
        }
        .confirmationDialog("Apagar esta amostra?", isPresented: $confirmarApagar, titleVisibility: .visible) {
            Button("Apagar", role: .destructive) {
                if let amostra {
                    contexto.delete(amostra)
                    try? contexto.save()
                }
                dismiss()
            }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("A amostra sai deste iPhone. Um CSV já exportado não é apagado.")
        }
    }

    private func conteudo(_ amostra: Amostra) -> some View {
        let resumo = amostra.resumo()
        return ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                cabecalho(amostra, resumo: resumo)
                if amostra.quantidadeLinhas > 1 || amostra.espacamentosPorLinha().count > 1 {
                    blocoLinhas(amostra)
                }
                if let aviso = AvaliadorEstande.avisoTamanho(quantidadeEspacamentos: resumo.espacamentos.count) {
                    Text(aviso)
                        .font(.footnote)
                        .foregroundStyle(CoresCampo.tintaSuave)
                        .fixedSize(horizontal: false, vertical: true)
                }
                GradeEstatisticas(resumo: resumo)
                graficoBarras(resumo)
                graficoHistograma(resumo)
                lista(resumo)
                nota
                exportar(amostra)
                Button("Apagar amostra", role: .destructive) {
                    confirmarApagar = true
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 4)
            }
            .padding(20)
        }
    }

    private func blocoLinhas(_ amostra: Amostra) -> some View {
        let grupos = amostra.espacamentosPorLinha()
        let (linhas, combinado) = AvaliadorEstande.resumosPorLinha(
            espacamentosPorLinha: grupos,
            xrefCm: amostra.xrefCm,
            espacamentoEntreLinhasCm: amostra.espacamentoEntreLinhasCm
        )
        return VStack(alignment: .leading, spacing: 10) {
            Text("Por linha")
                .font(.headline)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 10) {
                    ForEach(Array(linhas.enumerated()), id: \.offset) { indice, resumo in
                        cartaoResumo("Linha \(indice + 1)", resumo: resumo, cor: CoresCampo.linha(indice))
                    }
                }
            }
            cartaoResumo("Combinado", resumo: combinado, cor: CoresCampo.folhaEscura, largo: true)
            Text("O combinado junta os espaçamentos de todas as linhas.")
                .font(.caption2)
                .foregroundStyle(CoresCampo.tintaSuave)
        }
    }

    private func cartaoResumo(_ titulo: String, resumo: ResumoEstande, cor: Color, largo: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(titulo)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(cor)
            if resumo.espacamentos.isEmpty {
                Text("Sem espaçamento")
                    .font(.caption)
                    .foregroundStyle(CoresCampo.tintaSuave)
            } else {
                Text("CV \(FormatoCampo.percentual(resumo.cvPercent))")
                Text("Normais \(FormatoCampo.percentual(resumo.percentualNormais))")
                Text("Duplas \(resumo.totalDuplas) · falhas \(resumo.totalFalhas)")
                Text("\(FormatoCampo.plantasPorMetro(resumo.plantasPorMetro)) pl/m")
                Text("\(FormatoCampo.populacao(resumo.populacaoPorHectare)) /ha")
            }
        }
        .font(.caption.monospacedDigit())
        .padding(12)
        .frame(maxWidth: largo ? .infinity : 150, alignment: .leading)
        .frame(minWidth: largo ? nil : 132, alignment: .leading)
        .background(CoresCampo.cartao, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func cabecalho(_ amostra: Amostra, resumo: ResumoEstande) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            SeloQualidade(qualidade: resumo.qualidade)
            Text(amostra.nome)
                .font(.title2.weight(.bold))
                .fixedSize(horizontal: false, vertical: true)
            if !amostra.variedade.isEmpty, amostra.variedade.caseInsensitiveCompare(amostra.nome) != .orderedSame {
                Text(amostra.variedade)
                    .font(.headline)
                    .foregroundStyle(CoresCampo.folha)
            }
            if amostra.sementesInformadas > 0 {
                Text("\(FormatoCampo.numeroCSV(amostra.sementesInformadas, casas: 1)) sementes/m · Xref \(FormatoCampo.cm(amostra.xrefCm)) cm")
                    .font(.subheadline)
                    .monospacedDigit()
            }
            Text(FormatoCampo.data(amostra.criadaEm))
                .font(.subheadline)
                .foregroundStyle(CoresCampo.tintaSuave)
            Text(OrigemMedicao.titulo(amostra.origem, usouLiDAR: amostra.usouLiDAR))
                .font(.subheadline)
            Text(TextoLimites.frase(xrefCm: resumo.xrefCm))
                .font(.caption)
                .foregroundStyle(CoresCampo.tintaSuave)
                .fixedSize(horizontal: false, vertical: true)
            if amostra.quantidadeLinhas > 1 {
                Text("\(amostra.quantidadeLinhas) linhas · \(FormatoCampo.cm(amostra.espacamentoEntreLinhasCm)) cm entre elas")
                    .font(.subheadline)
                    .foregroundStyle(CoresCampo.tintaSuave)
            }
            if let latitude = amostra.latitude, let longitude = amostra.longitude {
                VStack(alignment: .leading, spacing: 4) {
                    Text(FormatoCampo.coordenada(latitude: latitude, longitude: longitude))
                        .font(.subheadline.monospacedDigit())
                    if let url = urlMapas(latitude: latitude, longitude: longitude, nome: amostra.nome) {
                        Link(destination: url) {
                            Label("Abrir no Mapas", systemImage: "location")
                                .font(.subheadline.weight(.semibold))
                        }
                    }
                }
            } else {
                Text("Sem coordenadas.")
                    .font(.caption)
                    .foregroundStyle(CoresCampo.tintaSuave)
            }
        }
    }

    @ViewBuilder
    private func graficoBarras(_ resumo: ResumoEstande) -> some View {
        if !resumo.espacamentos.isEmpty {
            CartaoCampo {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Ao longo da linha")
                        .font(.headline)
                    Text("Cada barra é um espaçamento, na ordem da marcação.")
                        .font(.caption)
                        .foregroundStyle(CoresCampo.tintaSuave)
                    graficoSequencia(resumo)
                    LegendaClasses()
                    Text("Linha verde tracejada: alvo. As outras duas marcam metade do alvo e uma vez e meia o alvo.")
                        .font(.caption2)
                        .foregroundStyle(CoresCampo.tintaSuave)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    @ViewBuilder
    private func graficoHistograma(_ resumo: ResumoEstande) -> some View {
        let dados = colunasDoHistograma(resumo)
        if !dados.isEmpty {
            CartaoCampo {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Distribuição")
                        .font(.headline)
                    if let faixa = resumo.faixas.first {
                        Text("Faixas de \(FormatoCampo.cm(faixa.fimCm - faixa.inicioCm)) cm. A cor é a classe de cada espaçamento.")
                            .font(.caption)
                            .foregroundStyle(CoresCampo.tintaSuave)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Chart(dados) { coluna in
                        BarMark(
                            xStart: .value("De", coluna.inicio),
                            xEnd: .value("Até", coluna.fim),
                            y: .value("Quantidade", coluna.quantidade)
                        )
                        .foregroundStyle(by: .value("Classe", coluna.classe))
                    }
                    .chartForegroundStyleScale([
                        ClasseEspacamento.normal.titulo: CoresCampo.normal,
                        ClasseEspacamento.dupla.titulo: CoresCampo.dupla,
                        ClasseEspacamento.falha.titulo: CoresCampo.falha
                    ])
                    .chartLegend(.hidden)
                    .chartXScale(domain: 0 ... max(resumo.faixas.last?.fimCm ?? 1, 1))
                    .chartXAxisLabel("cm")
                    .chartYAxisLabel("Qtde")
                    .frame(height: 220)
                    .accessibilityLabel("Histograma dos espaçamentos por classe")
                    LegendaClasses()
                }
            }
        }
    }

    private func lista(_ resumo: ResumoEstande) -> some View {
        CartaoCampo {
            VStack(alignment: .leading, spacing: 0) {
                Text("Espaçamentos")
                    .font(.headline)
                    .padding(.bottom, 8)
                ForEach(resumo.espacamentos) { item in
                    HStack {
                        Text("\(item.ordem)")
                            .frame(width: 32, alignment: .leading)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                        Text(FormatoCampo.cm(item.valorCm) + " cm")
                            .monospacedDigit()
                        Spacer()
                        SeloClasse(classe: item.classe)
                    }
                    .padding(.vertical, 8)
                    .accessibilityElement(children: .combine)
                    if item.ordem != resumo.espacamentos.last?.ordem {
                        Divider()
                    }
                }
            }
        }
    }

    private var nota: some View {
        Text("Desvio padrão amostral, igual ao DESVPAD.A do Excel. Plantas por metro é o inverso da média, para comparar com o alvo. População por hectare = plantas/m × 10.000 ÷ espaçamento entre linhas em metros.")
            .font(.caption2)
            .foregroundStyle(CoresCampo.tintaSuave)
            .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private func exportar(_ amostra: Amostra) -> some View {
        if let arquivo {
            ShareLink(
                item: arquivo,
                preview: SharePreview(amostra.nome, image: Image(systemName: "tablecells"))
            ) {
                Label("Exportar CSV", systemImage: "square.and.arrow.up")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .tint(CoresCampo.folha)
            Text("O arquivo abre no Excel em português: separador ponto e vírgula, decimal com vírgula. A primeira tabela é um espaçamento por linha. Depois vem o resumo.")
                .font(.caption2)
                .foregroundStyle(CoresCampo.tintaSuave)
                .fixedSize(horizontal: false, vertical: true)
        } else if let erroArquivo {
            Text(erroArquivo)
                .font(.footnote)
                .foregroundStyle(CoresCampo.falha)
        }
    }

    @ViewBuilder
    private func graficoSequencia(_ resumo: ResumoEstande) -> some View {
        let grafico = sequencia(resumo)
            .frame(height: 240)
            .chartYScale(domain: 0 ... topo(resumo))
            .chartYAxisLabel("cm")
            .chartXAxisLabel("ordem")
            .accessibilityLabel("Gráfico dos espaçamentos na ordem da linha")
        if resumo.espacamentos.count > 12 {
            grafico
                .chartScrollableAxes(.horizontal)
                .chartXVisibleDomain(length: 12)
        } else {
            grafico
        }
    }

    private func sequencia(_ resumo: ResumoEstande) -> some View {
        Chart {
            ForEach(resumo.espacamentos) { item in
                BarMark(
                    x: .value("Ordem", item.ordem),
                    y: .value("Centímetros", item.valorCm)
                )
                .foregroundStyle(CoresCampo.classe(item.classe))
                .cornerRadius(3)
            }
            RuleMark(y: .value("Alvo", resumo.xrefCm))
                .foregroundStyle(CoresCampo.folha)
                .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                .annotation(position: .top, alignment: .leading) {
                    Text("Alvo")
                        .font(.caption2)
                        .foregroundStyle(CoresCampo.folha)
                }
            RuleMark(y: .value("Dupla", resumo.limiteDuplaCm))
                .foregroundStyle(CoresCampo.dupla.opacity(0.95))
                .lineStyle(StrokeStyle(lineWidth: 1, dash: [2, 3]))
            RuleMark(y: .value("Falha", resumo.limiteNormalCm))
                .foregroundStyle(CoresCampo.falha.opacity(0.95))
                .lineStyle(StrokeStyle(lineWidth: 1, dash: [2, 3]))
        }
    }

    private func topo(_ resumo: ResumoEstande) -> Double {
        let maior = resumo.espacamentos.map(\.valorCm).max() ?? 0
        return max(max(maior, resumo.limiteNormalCm) * 1.12, 1)
    }

    private func colunasDoHistograma(_ resumo: ResumoEstande) -> [ColunaHistograma] {
        var saida: [ColunaHistograma] = []
        for faixa in resumo.faixas where faixa.total > 0 {
            if faixa.duplas > 0 {
                saida.append(ColunaHistograma(id: "\(faixa.indice)-d", inicio: faixa.inicioCm, fim: faixa.fimCm, quantidade: faixa.duplas, classe: ClasseEspacamento.dupla.titulo))
            }
            if faixa.normais > 0 {
                saida.append(ColunaHistograma(id: "\(faixa.indice)-n", inicio: faixa.inicioCm, fim: faixa.fimCm, quantidade: faixa.normais, classe: ClasseEspacamento.normal.titulo))
            }
            if faixa.falhas > 0 {
                saida.append(ColunaHistograma(id: "\(faixa.indice)-f", inicio: faixa.inicioCm, fim: faixa.fimCm, quantidade: faixa.falhas, classe: ClasseEspacamento.falha.titulo))
            }
        }
        return saida
    }

    private func urlMapas(latitude: Double, longitude: Double, nome: String) -> URL? {
        let lat = String(format: "%.6f", locale: Locale(identifier: "en_US_POSIX"), latitude)
        let lon = String(format: "%.6f", locale: Locale(identifier: "en_US_POSIX"), longitude)
        var componentes = URLComponents(string: "https://maps.apple.com/")
        componentes?.queryItems = [
            URLQueryItem(name: "ll", value: "\(lat),\(lon)"),
            URLQueryItem(name: "q", value: nome)
        ]
        return componentes?.url
    }
}

private struct ColunaHistograma: Identifiable {
    let id: String
    let inicio: Double
    let fim: Double
    let quantidade: Int
    let classe: String
}

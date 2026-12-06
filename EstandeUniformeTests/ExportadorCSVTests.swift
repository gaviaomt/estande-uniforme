import XCTest
@testable import EstandeUniforme

final class FormatoCampoTests: XCTestCase {
    func testNumeroCSV() {
        XCTAssertEqual(FormatoCampo.numeroCSV(18.4, casas: 1), "18,4")
        XCTAssertEqual(FormatoCampo.numeroCSV(10, casas: 1), "10,0")
        XCTAssertEqual(FormatoCampo.numeroCSV(1.26, casas: 1), "1,3")
        XCTAssertEqual(FormatoCampo.numeroCSV(-1.5, casas: 1), "-1,5")
        XCTAssertEqual(FormatoCampo.numeroCSV(74074, casas: 0), "74074")
    }

    func testEditavelTiraZeros() {
        XCTAssertEqual(FormatoCampo.editavel(45, casas: 1), "45")
        XCTAssertEqual(FormatoCampo.editavel(8.5, casas: 1), "8,5")
        XCTAssertEqual(FormatoCampo.editavel(8.25, casas: 2), "8,25")
    }

    func testInterpretar() {
        XCTAssertEqual(NumeroCampo.interpretar("45"), 45)
        XCTAssertEqual(NumeroCampo.interpretar("45,5"), 45.5)
        XCTAssertEqual(NumeroCampo.interpretar("45.5"), 45.5)
        XCTAssertEqual(NumeroCampo.interpretar("1.234,5"), 1234.5)
        XCTAssertEqual(NumeroCampo.interpretar("  12,0 "), 12)
        XCTAssertEqual(NumeroCampo.interpretar("12,"), 12)
        XCTAssertNil(NumeroCampo.interpretar(""))
        XCTAssertNil(NumeroCampo.interpretar("abc"))
    }

    func testPopulacaoAgrupada() {
        XCTAssertEqual(FormatoCampo.populacao(74074), "74.074")
    }
}

final class ExportadorCSVTests: XCTestCase {
    func testConteudoTemEspacamentosEResumo() throws {
        let resumo = AvaliadorEstande.resumir(
            espacamentosCm: [18.4, 4, 40],
            xrefCm: 20,
            espacamentoEntreLinhasCm: 45
        )
        let data = Date(timeIntervalSince1970: 1_700_000_000)
        let csv = ExportadorCSV.conteudo(
            DadosExportacao(
                nome: "Talhão \"A\"; norte",
                data: data,
                origem: "camera",
                usouLiDAR: true,
                latitude: -15.78,
                longitude: -47.93,
                resumo: resumo,
                variedade: "TMG 2383",
                sementesPorMetro: 14.5
            )
        )

        XCTAssertTrue(csv.hasPrefix("\u{FEFF}linha;ordem;espacamento_cm;classe\n"))
        XCTAssertTrue(csv.contains("1;1;18,4;normal"))
        XCTAssertTrue(csv.contains("1;2;4,0;dupla"))
        XCTAssertTrue(csv.contains("1;3;40,0;falha"))
        XCTAssertTrue(csv.contains("variedade;TMG 2383"))
        XCTAssertTrue(csv.contains("sementes_por_metro;14,5"))
        XCTAssertTrue(csv.contains("quantidade_linhas;1"))
        XCTAssertTrue(csv.contains("campo;valor"))
        XCTAssertTrue(csv.contains("nome;\"Talhão \"\"A\"\"; norte\""))
        XCTAssertTrue(csv.contains("usou_lidar;sim"))
        XCTAssertTrue(csv.contains("media_cm;"))
        XCTAssertTrue(csv.contains("populacao_por_hectare;"))
        XCTAssertTrue(csv.contains("qualidade;"))
        let criterio = try XCTUnwrap(csv.split(separator: "\n").first { $0.hasPrefix("criterio;") })
        XCTAssertTrue(criterio.hasPrefix("criterio;\""))
        XCTAssertTrue(criterio.contains(";"))
    }

    func testCSVSeparaLinhas() throws {
        let resumo = AvaliadorEstande.resumir(
            espacamentosCm: [7, 12, 7],
            xrefCm: 7,
            espacamentoEntreLinhasCm: 50
        )
        let csv = ExportadorCSV.conteudo(
            DadosExportacao(
                nome: "TMG 2383",
                variedade: "TMG 2383",
                sementesPorMetro: 14,
                quantidadeLinhas: 2,
                data: Date(timeIntervalSince1970: 1_700_000_000),
                origem: "manual",
                usouLiDAR: false,
                latitude: nil,
                longitude: nil,
                resumo: resumo,
                linhasDosEspacamentos: [1, 1, 2]
            )
        )
        XCTAssertTrue(csv.contains("1;1;7,0;"))
        XCTAssertTrue(csv.contains("1;2;12,0;"))
        XCTAssertTrue(csv.contains("2;1;7,0;"))
        XCTAssertTrue(csv.contains("quantidade_linhas;2"))
        XCTAssertTrue(csv.contains("sementes_por_metro;14,0"))
    }

    func testNomeDeArquivo() {
        let data = Date(timeIntervalSince1970: 1_700_000_000)
        let nome = ExportadorCSV.nomeArquivo(nomeAmostra: "Talhão Norte", data: data)
        XCTAssertTrue(nome.hasPrefix("estande-talhao-norte-"))
        XCTAssertTrue(nome.hasSuffix(".csv"))
        XCTAssertFalse(nome.contains(";"))
        XCTAssertFalse(nome.contains("ã"))

        let vazio = ExportadorCSV.nomeArquivo(nomeAmostra: ";;;", data: data)
        XCTAssertTrue(vazio.hasPrefix("estande-amostra-"))
    }

    func testGravaArquivoTemporario() throws {
        let resumo = AvaliadorEstande.resumir(
            espacamentosCm: [30],
            xrefCm: 30,
            espacamentoEntreLinhasCm: 45
        )
        let dados = DadosExportacao(
            nome: "Parcela 1",
            data: Date(timeIntervalSince1970: 1_700_000_000),
            origem: "manual",
            usouLiDAR: false,
            latitude: nil,
            longitude: nil,
            resumo: resumo
        )
        let url = try ExportadorCSV.gravarTemporario(dados)
        let lido = try String(contentsOf: url, encoding: .utf8)
        XCTAssertEqual(semMarcaDeOrdem(lido), semMarcaDeOrdem(ExportadorCSV.conteudo(dados)))
        XCTAssertTrue(url.lastPathComponent.hasSuffix(".csv"))
        try? FileManager.default.removeItem(at: url)
    }

    /// `String(contentsOf:)` pode omitir o BOM que o arquivo grava de propósito para o Excel.
    private func semMarcaDeOrdem(_ texto: String) -> String {
        texto.hasPrefix("\u{FEFF}") ? String(texto.dropFirst()) : texto
    }
}

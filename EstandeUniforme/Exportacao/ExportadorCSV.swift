import Foundation

struct DadosExportacao: Equatable {
    var nome: String
    var data: Date
    var origem: String
    var usouLiDAR: Bool
    var latitude: Double?
    var longitude: Double?
    var resumo: ResumoEstande
}

enum ExportadorCSV {
    static func conteudo(_ dados: DadosExportacao) -> String {
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime]
        let resumo = dados.resumo
        var linhas: [String] = []
        linhas.append("ordem;espacamento_cm;classe")
        for item in resumo.espacamentos {
            linhas.append(
                "\(item.ordem);\(FormatoCampo.numeroCSV(item.valorCm, casas: 1));\(item.classe.rawValue)"
            )
        }
        linhas.append("")
        linhas.append("campo;valor")
        let pares: [(String, String)] = [
            ("nome", dados.nome),
            ("data", iso.string(from: dados.data)),
            ("origem", dados.origem),
            ("usou_lidar", dados.usouLiDAR ? "sim" : "nao"),
            ("xref_cm", FormatoCampo.numeroCSV(resumo.xrefCm, casas: 1)),
            ("limite_dupla_cm", FormatoCampo.numeroCSV(resumo.limiteDuplaCm, casas: 1)),
            ("limite_normal_cm", FormatoCampo.numeroCSV(resumo.limiteNormalCm, casas: 1)),
            ("espacamento_linhas_cm", FormatoCampo.numeroCSV(resumo.espacamentoEntreLinhasCm, casas: 1)),
            ("quantidade_espacamentos", "\(resumo.espacamentos.count)"),
            ("quantidade_plantas", "\(resumo.numeroPlantas)"),
            ("comprimento_total_m", FormatoCampo.numeroCSV(resumo.comprimentoTotalM, casas: 2)),
            ("media_cm", FormatoCampo.numeroCSV(resumo.mediaCm, casas: 1)),
            ("desvio_padrao_cm", FormatoCampo.numeroCSV(resumo.desvioPadraoCm, casas: 1)),
            ("cv_percent", FormatoCampo.numeroCSV(resumo.cvPercent, casas: 1)),
            ("normais", "\(resumo.totalNormais)"),
            ("duplas", "\(resumo.totalDuplas)"),
            ("falhas", "\(resumo.totalFalhas)"),
            ("percentual_normais", FormatoCampo.numeroCSV(resumo.percentualNormais, casas: 1)),
            ("percentual_duplas", FormatoCampo.numeroCSV(resumo.percentualDuplas, casas: 1)),
            ("percentual_falhas", FormatoCampo.numeroCSV(resumo.percentualFalhas, casas: 1)),
            ("plantas_por_metro", FormatoCampo.numeroCSV(resumo.plantasPorMetro, casas: 2)),
            ("populacao_por_hectare", FormatoCampo.numeroCSV(resumo.populacaoPorHectare, casas: 0)),
            ("qualidade", resumo.qualidade.titulo),
            ("latitude", dados.latitude.map { FormatoCampo.numeroCSV($0, casas: 6) } ?? ""),
            ("longitude", dados.longitude.map { FormatoCampo.numeroCSV($0, casas: 6) } ?? ""),
            (
                "criterio",
                "normal quando 0,5*Xref < x <= 1,5*Xref; dupla quando x <= 0,5*Xref; falha quando x > 1,5*Xref; plantas/m = 100/media_cm; populacao/ha = plantas/m * 10000 / linhas_m"
            )
        ]
        for (campo, valor) in pares {
            linhas.append("\(campo);\(escapar(valor))")
        }
        return "\u{FEFF}" + linhas.joined(separator: "\n") + "\n"
    }

    static func nomeArquivo(nomeAmostra: String, data: Date) -> String {
        let formato = DateFormatter()
        formato.locale = Locale(identifier: "en_US_POSIX")
        formato.calendar = Calendar(identifier: .gregorian)
        formato.timeZone = TimeZone.current
        formato.dateFormat = "yyyy-MM-dd"
        let dia = formato.string(from: data)
        let base = nomeSeguro(nomeAmostra)
        return "estande-\(base)-\(dia).csv"
    }

    static func gravarTemporario(_ dados: DadosExportacao) throws -> URL {
        let nome = nomeArquivo(nomeAmostra: dados.nome, data: dados.data)
        let pasta = FileManager.default.temporaryDirectory
            .appendingPathComponent("estande-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: pasta, withIntermediateDirectories: true)
        let url = pasta.appendingPathComponent(nome)
        let texto = conteudo(dados)
        guard let bytes = texto.data(using: .utf8) else {
            throw ErroExportacao.codificacao
        }
        // A gravação atômica no diretório temporário do simulador pode estourar
        // o tempo da coordenação de arquivos. O arquivo completo já está em memória.
        do {
            try bytes.write(to: url, options: .atomic)
        } catch {
            try bytes.write(to: url)
        }
        return url
    }

    static func escapar(_ valor: String) -> String {
        let precisa = valor.contains(";") || valor.contains("\"") || valor.contains("\n") || valor.contains("\r")
        guard precisa else { return valor }
        return "\"" + valor.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }

    private static func nomeSeguro(_ nome: String) -> String {
        let dobrado = nome.folding(options: .diacriticInsensitive, locale: FormatoCampo.localidade)
        var saida = ""
        var ultimoFoiTraco = false
        for caractere in dobrado.lowercased() {
            if caractere.isLetter || caractere.isNumber {
                saida.append(caractere)
                ultimoFoiTraco = false
            } else if !ultimoFoiTraco && !saida.isEmpty {
                saida.append("-")
                ultimoFoiTraco = true
            }
            if saida.count >= 40 { break }
        }
        while saida.last == "-" {
            saida.removeLast()
        }
        return saida.isEmpty ? "amostra" : saida
    }
}

enum ErroExportacao: Error {
    case codificacao
}

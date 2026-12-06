import Foundation

enum FormatoCampo {
    static let localidade = Locale(identifier: "pt_BR")

    /// Número com vírgula decimal e sem separador de milhar, para CSV e rótulos curtos.
    static func numeroCSV(_ valor: Double, casas: Int) -> String {
        let casasSeguras = min(max(casas, 0), 6)
        let texto = String(
            format: "%.*f",
            locale: Locale(identifier: "en_US_POSIX"),
            casasSeguras,
            valor
        )
        return texto.replacingOccurrences(of: ".", with: ",")
    }

    /// Texto editável: tira zeros à direita depois da vírgula.
    static func editavel(_ valor: Double, casas: Int) -> String {
        var texto = numeroCSV(valor, casas: casas)
        guard texto.contains(",") else { return texto }
        while texto.last == "0" {
            texto.removeLast()
        }
        if texto.last == "," {
            texto.removeLast()
        }
        return texto
    }

    static func cm(_ valor: Double) -> String {
        valor.formatted(.number.precision(.fractionLength(1)).locale(localidade))
    }

    static func percentual(_ valor: Double) -> String {
        valor.formatted(.number.precision(.fractionLength(1)).locale(localidade)) + "%"
    }

    static func plantasPorMetro(_ valor: Double) -> String {
        valor.formatted(.number.precision(.fractionLength(2)).locale(localidade))
    }

    static func populacao(_ valor: Double) -> String {
        Int(valor.rounded()).formatted(.number.grouping(.automatic).locale(localidade))
    }

    static func metros(_ valor: Double) -> String {
        valor.formatted(.number.precision(.fractionLength(2)).locale(localidade)) + " m"
    }

    static func data(_ data: Date) -> String {
        data.formatted(
            Date.FormatStyle(date: .long, time: .shortened).locale(localidade)
        )
    }

    static func coordenada(latitude: Double, longitude: Double) -> String {
        let ns = latitude >= 0 ? "N" : "S"
        let lo = longitude >= 0 ? "L" : "O"
        return "\(numeroCSV(abs(latitude), casas: 5))° \(ns), \(numeroCSV(abs(longitude), casas: 5))° \(lo)"
    }
}

enum NumeroCampo {
    static func interpretar(_ texto: String) -> Double? {
        var limpo = texto.trimmingCharacters(in: .whitespacesAndNewlines)
        if limpo.isEmpty { return nil }
        limpo = limpo.replacingOccurrences(of: " ", with: "")
        if limpo.contains(",") && limpo.contains(".") {
            limpo = limpo.replacingOccurrences(of: ".", with: "")
            limpo = limpo.replacingOccurrences(of: ",", with: ".")
        } else if limpo.contains(",") {
            limpo = limpo.replacingOccurrences(of: ",", with: ".")
        }
        if limpo.hasSuffix(".") {
            limpo.removeLast()
        }
        guard !limpo.isEmpty else { return nil }
        return Double(limpo)
    }
}

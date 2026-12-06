import SwiftUI

struct CartaoCampo<Conteudo: View>: View {
    @ViewBuilder var conteudo: () -> Conteudo

    var body: some View {
        conteudo()
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(CoresCampo.cartao, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

struct ControleNumero<F: Hashable>: View {
    let titulo: String
    let unidade: String
    @Binding var valor: Double
    let passo: Double
    let minimo: Double
    let maximo: Double
    let casas: Int
    var foco: FocusState<F?>.Binding
    var campo: F

    @State private var texto = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(titulo)
                .font(.subheadline.weight(.semibold))
            HStack(spacing: 12) {
                botao(sistema: "minus", incremento: -passo)
                TextField("0", text: $texto)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.center)
                    .font(.system(.title2, design: .rounded).weight(.bold))
                    .monospacedDigit()
                    .focused(foco, equals: campo)
                    .padding(.vertical, 10)
                    .background(CoresCampo.cartao, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(CoresCampo.folha.opacity(0.28), lineWidth: 1)
                    )
                botao(sistema: "plus", incremento: passo)
                Text(unidade)
                    .font(.headline)
                    .foregroundStyle(CoresCampo.tintaSuave)
                    .frame(minWidth: 36, alignment: .leading)
            }
        }
        .onAppear { sincronizar(forcar: true) }
        .onChange(of: valor) { _, _ in sincronizar(forcar: false) }
        .onChange(of: foco.wrappedValue) { _, novo in
            if novo != campo { aplicar() }
        }
        .accessibilityElement(children: .contain)
    }

    private func botao(sistema: String, incremento: Double) -> some View {
        Button {
            let fator = 10_000.0
            let bruto = ((valor + incremento) * fator).rounded() / fator
            valor = min(maximo, max(minimo, bruto))
            texto = FormatoCampo.editavel(valor, casas: casas)
        } label: {
            Image(systemName: sistema)
                .font(.title3.weight(.bold))
                .frame(width: 52, height: 52)
                .background(CoresCampo.folha.opacity(0.16), in: Circle())
                .foregroundStyle(CoresCampo.folha)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(incremento > 0 ? "Aumentar \(titulo)" : "Diminuir \(titulo)")
    }

    private func aplicar() {
        guard let lido = NumeroCampo.interpretar(texto) else {
            sincronizar(forcar: true)
            return
        }
        valor = min(maximo, max(minimo, lido))
        texto = FormatoCampo.editavel(valor, casas: casas)
    }

    private func sincronizar(forcar: Bool) {
        if !forcar, foco.wrappedValue == campo { return }
        let mostrado = NumeroCampo.interpretar(texto)
        if forcar || mostrado == nil || abs((mostrado ?? 0) - valor) > 0.0001 {
            texto = FormatoCampo.editavel(valor, casas: casas)
        }
    }
}

struct Metrica: View {
    let titulo: String
    let valor: String
    var detalhe: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(titulo)
                .font(.caption)
                .foregroundStyle(CoresCampo.tintaSuave)
            Text(valor)
                .font(.system(.title3, design: .rounded).weight(.semibold))
                .monospacedDigit()
                .minimumScaleFactor(0.7)
                .lineLimit(1)
            if let detalhe {
                Text(detalhe)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(CoresCampo.cartao, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

struct SeloQualidade: View {
    let qualidade: QualidadeEstande
    var compacto = false

    var body: some View {
        Text(qualidade.titulo)
            .font(compacto ? .caption.weight(.bold) : .headline)
            .foregroundStyle(.white)
            .padding(.horizontal, compacto ? 8 : 14)
            .padding(.vertical, compacto ? 4 : 8)
            .background(CoresCampo.qualidade(qualidade), in: Capsule())
            .accessibilityLabel("Leitura do estande: \(qualidade.titulo)")
    }
}

struct SeloClasse: View {
    let classe: ClasseEspacamento

    var body: some View {
        Text(classe.titulo)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .foregroundStyle(CoresCampo.classe(classe))
            .background(CoresCampo.classe(classe).opacity(0.14), in: Capsule())
    }
}

struct LegendaClasses: View {
    var body: some View {
        HStack(spacing: 14) {
            ForEach(ClasseEspacamento.allCases, id: \.rawValue) { classe in
                HStack(spacing: 6) {
                    Circle()
                        .fill(CoresCampo.classe(classe))
                        .frame(width: 8, height: 8)
                    Text(classe.titulo)
                        .font(.caption)
                        .foregroundStyle(CoresCampo.tintaSuave)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

struct Retículo: View {
    var ativo: Bool

    var body: some View {
        ZStack {
            Circle()
                .stroke(ativo ? Color.white : Color.orange, lineWidth: 2)
                .frame(width: 68, height: 68)
            Circle()
                .fill(ativo ? Color.white : Color.orange)
                .frame(width: 7, height: 7)
            Rectangle()
                .fill(ativo ? Color.white : Color.orange)
                .frame(width: 18, height: 1.5)
                .offset(x: -28)
            Rectangle()
                .fill(ativo ? Color.white : Color.orange)
                .frame(width: 18, height: 1.5)
                .offset(x: 28)
            Rectangle()
                .fill(ativo ? Color.white : Color.orange)
                .frame(width: 1.5, height: 18)
                .offset(y: -28)
            Rectangle()
                .fill(ativo ? Color.white : Color.orange)
                .frame(width: 1.5, height: 18)
                .offset(y: 28)
        }
        .shadow(color: .black.opacity(0.45), radius: 2, y: 1)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

enum TextoLimites {
    static func frase(xrefCm: Double) -> String {
        let dupla = FormatoCampo.cm(xrefCm * 0.5)
        let normal = FormatoCampo.cm(xrefCm * 1.5)
        return "Dupla até \(dupla) cm · normal acima de \(dupla) até \(normal) cm · falha acima de \(normal) cm"
    }
}

struct GradeEstatisticas: View {
    let resumo: ResumoEstande

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            Metrica(titulo: "Média", valor: FormatoCampo.cm(resumo.mediaCm) + " cm")
            Metrica(titulo: "Desvio padrão", valor: FormatoCampo.cm(resumo.desvioPadraoCm) + " cm")
            Metrica(titulo: "CV", valor: FormatoCampo.percentual(resumo.cvPercent))
            Metrica(titulo: "Comprimento", valor: FormatoCampo.metros(resumo.comprimentoTotalM))
            Metrica(titulo: "Plantas/m", valor: FormatoCampo.plantasPorMetro(resumo.plantasPorMetro), detalhe: "1 dividido pela média")
            Metrica(
                titulo: "População/ha",
                valor: FormatoCampo.populacao(resumo.populacaoPorHectare),
                detalhe: "plantas por hectare"
            )
            Metrica(
                titulo: "Normais",
                valor: FormatoCampo.percentual(resumo.percentualNormais),
                detalhe: "\(resumo.totalNormais) de \(resumo.espacamentos.count)"
            )
            Metrica(
                titulo: "Duplas",
                valor: FormatoCampo.percentual(resumo.percentualDuplas),
                detalhe: "\(resumo.totalDuplas) de \(resumo.espacamentos.count)"
            )
            Metrica(
                titulo: "Falhas",
                valor: FormatoCampo.percentual(resumo.percentualFalhas),
                detalhe: "\(resumo.totalFalhas) de \(resumo.espacamentos.count)"
            )
            Metrica(titulo: "Plantas", valor: "\(resumo.numeroPlantas)")
        }
    }
}

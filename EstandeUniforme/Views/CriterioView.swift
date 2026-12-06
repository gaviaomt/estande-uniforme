import SwiftUI

struct CriterioView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                bloco(
                    "O que se mede",
                    "Cada toque marca a base de uma planta. O espaçamento é a distância horizontal até a planta anterior, projetada no plano do solo. A altura do toque, se a câmera pegar um pouco de folha, não estica a medida."
                )
                bloco(
                    "Classes",
                    "Xref é o espaçamento alvo. Dupla ou múltipla: até metade do Xref. Normal: acima da metade e até uma vez e meia o Xref. Falha: acima de uma vez e meia. É o critério de Kurachi e colaboradores, usado na avaliação de semeadoras."
                )
                bloco(
                    "Leitura do estande",
                    "A leitura usa a porcentagem de espaçamentos normais, arredondada em uma casa. Acima de 90%: ótimo. De 75% a 90%: bom. De 50% até menos de 75%: regular. Abaixo de 50%: insatisfatório."
                )
                bloco(
                    "População",
                    "Plantas por metro = 100 dividido pela média em centímetros. É o inverso da média, o mesmo jeito de contar do alvo em plantas por metro. População por hectare = plantas por metro × 10.000, dividido pelo espaçamento entre linhas em metros."
                )
                bloco(
                    "No talhão",
                    "Caminhe ao lado da linha, devagar. No começo, mova o iPhone até a tela de orientação terminar: ela pede um plano do solo. Aponte o círculo para a terra na base do colmo, não para a folha. Toque no mais para cada planta. Se errar, desfazer. Vinte e cinco espaçamentos ou mais deixam o CV mais estável. Não cubra o LiDAR, os pontos pretos ao lado das câmeras."
                )
                bloco(
                    "Sem LiDAR",
                    "Dá para digitar os centímetros da trena. O cálculo é o mesmo. Num iPhone sem LiDAR a câmera ainda tenta um plano estimado, mas a trena é mais segura."
                )
            }
            .padding(20)
        }
        .background(CoresCampo.fundo.ignoresSafeArea())
        .navigationTitle("Critério")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func bloco(_ titulo: String, _ texto: String) -> some View {
        CartaoCampo {
            VStack(alignment: .leading, spacing: 6) {
                Text(titulo)
                    .font(.headline)
                Text(texto)
                    .font(.subheadline)
                    .foregroundStyle(CoresCampo.tintaSuave)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

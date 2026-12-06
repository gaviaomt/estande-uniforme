import SwiftUI
import UIKit

enum CoresCampo {
    static let folha = Color(red: 0.122, green: 0.478, blue: 0.227)
    static let folhaEscura = Color(red: 0.075, green: 0.302, blue: 0.145)
    static let dupla = Color(red: 0.761, green: 0.255, blue: 0.047)
    static let falha = Color(red: 0.706, green: 0.137, blue: 0.094)
    static let normal = folha

    static let fundo = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.07, green: 0.09, blue: 0.075, alpha: 1)
            : UIColor(red: 0.953, green: 0.941, blue: 0.906, alpha: 1)
    })

    static let cartao = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.13, green: 0.16, blue: 0.14, alpha: 1)
            : UIColor(red: 1, green: 0.992, blue: 0.973, alpha: 1)
    })

    static let tintaSuave = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(white: 0.74, alpha: 1)
            : UIColor(red: 0.29, green: 0.33, blue: 0.27, alpha: 1)
    })

    static func classe(_ classe: ClasseEspacamento) -> Color {
        switch classe {
        case .normal: return normal
        case .dupla: return dupla
        case .falha: return falha
        }
    }

    static func qualidade(_ qualidade: QualidadeEstande) -> Color {
        switch qualidade {
        case .otimo: return Color(red: 0.09, green: 0.45, blue: 0.22)
        case .bom: return Color(red: 0.18, green: 0.52, blue: 0.28)
        case .regular: return Color(red: 0.72, green: 0.43, blue: 0.05)
        case .insatisfatorio: return falha
        case .semDados: return Color.secondary
        }
    }
}

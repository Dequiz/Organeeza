//
//  Route.swift
//  Organeeza
//
//  Created by Agatha Barbosa Marinho dos Santos on 28/11/26.
//

import Foundation

/// Identifica um destino da pilha de navegação.
///
/// Ao selecionar uma pasta, envie `.themeDetail(theme)` para `coordinator.push(_:)`. A aba usa o tema
/// associado para construir o detalhe.
enum Route: Hashable {
    /// Detalhe de um tema, com abas e Cronometro
    case themeDetail(Theme)
}

/// Identifica a apresentação modal solicitada ao coordenador.
///
/// Use `coordinator.present(.newTheme)` para cadastrar ou `coordinator.present(.editTheme(theme))` para
/// editar. A raiz observa a propriedade `sheet` para apresentar o formulário.
enum Sheet: Identifiable {
    /// Tempo disponível
    case availableTime
    
    /// Formulário de criação de tema
    case newTheme
    
    /// Edição de um tema existente
    case editTheme(Theme)
    
    /// Registro manual de tempo de estudo
    case manualTime(Theme)
    
    case editProfile

    /// Formulário de criação de demanda
    case newDemand(Date = .now)
    
    var id: String {
        switch self {
        case .availableTime: "availableTime"
        case .newTheme: "newTheme"
        case .editTheme: "editTheme"
        case .manualTime: "manualTime"
        case .editProfile: "editProfile"
        case .newDemand: "newDemand"
        }
    }
}

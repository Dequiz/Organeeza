//
//  Coordinator.swift
//  Organeeza
//
//  Created by Agatha Barbosa Marinho dos Santos on 28/11/26.
//

import SwiftUI

/// Guarda a pilha de navegação e a sheet apresentada em um fluxo.
///
/// A tela raiz mantém uma instância em `@State`. Nos cards, use `coordinator.push(.themeDetail(theme))`
/// para abrir o detalhe ou `coordinator.present(.editTheme(theme))` para editar.
@Observable
final class Coordinator {
    /// Pilha de telas da "NavigationStack"
    var path = NavigationPath()
    
    /// Sheet aberta no momento
    var sheet: Sheet?
    
    // MARK: - Navegação
    /// Abre uma nova tela por cima da atual
    func push(_ route: Route) {
        path.append(route)
    }
    
    /// Remove a última rota da pilha.
    ///
    /// - Precondition: A pilha deve conter pelo menos uma rota.
    func pop(){
        path.removeLast()
    }
    
    /// Volta direto para a primeira tela
    func popToRoot() {
        path = NavigationPath()
    }
    
    // MARK: - Sheets
    /// Abre uma sheet
    func present(_ sheet: Sheet) {
        self.sheet = sheet
    }
    
    /// Fecha sheet aberta
    func dismissSheet() {
        sheet = nil
    }
    
    // MARK: - Construção das telas

    /// Devolve a tela de cada sheet
    @ViewBuilder
    func view(for sheet: Sheet, repository: ThemeRepository) -> some View {
        switch sheet {
        case .newTheme:
            let viewModel = ThemeFormViewModel(repository: repository)
            ThemeFormView(formViewModel: viewModel)

        case .editTheme(let theme):
            let viewModel = ThemeFormViewModel(repository: repository, theme: theme)
            ThemeFormView(formViewModel: viewModel)

        case .availableTime:
            Text("Tempo disponível")

        case .manualTime:
            Text("Tempo manual")

        case .editProfile:
            Text("Editar perfil")

        case .newDemand(let initialDate):
            let today = Calendar.current.startOfDay(for: .now)
            let startDate = max(initialDate, today)
            let viewModel = DemandFormViewModel(repository: repository, initialDate: startDate)
            DemandFormSheet(formViewModel: viewModel)
        }
    }
    
    
    /// Devolve a tela de cada rota.
    @ViewBuilder
    func view(for route: Route, repository: ThemeRepository, recommendedMinutes: Int = 0) -> some View {
        switch route {
        case .themeDetail(let theme):
            let form = ThemeFormViewModel(
                repository: repository,
                theme: theme
            )
            ThemeDetailView(
                formViewModel: form, theme: theme, recommendedMinutes: recommendedMinutes,
                saveTimerState: { accumulatedTime, startedAt in
                    try repository.saveTimerState(
                        for: theme, accumulatedTime: accumulatedTime, startedAt: startedAt
                    )
                    if startedAt == nil && accumulatedTime == 0 {
                        StudyTimerLiveActivity.end(themeID: theme.id)
                    }
                },
                saveStudySession: { duration, source in
                    try repository.addStudySession(to: theme, duration: duration, source: source)
                    if source == .timer {
                        StudyTimerLiveActivity.end(themeID: theme.id)
                    }
                }
            )
        }
    }
    
}

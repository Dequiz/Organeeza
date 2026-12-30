//
//  AppTabView.swift
//  Organeeza
//
//  Created by Agatha Barbosa Marinho dos Santos on 25/11/26.
//

import SwiftUI
import SwiftData

/// Reúne as abas Temas e Meu Ritmo e mantém as recomendações e as atividades do cronômetro sincronizadas
/// com os dados do SwiftData.
///
/// A raiz apresenta `AppTabView()` depois do cadastro. O contêiner de modelos deve estar disponível no
/// ambiente das duas abas.
struct AppTabView: View {
    @Environment(\.modelContext) private var modelContext
    
    @Query private var users: [User]
    @Query private var themes: [Theme]

    private var recommendedMinutes: [UUID: Int] {
        let plan = users.first.flatMap { GenerateStudyPlanUseCase().execute(user: $0, themes: themes) }
        return Dictionary(uniqueKeysWithValues: (plan?.themes ?? []).map { ($0.id, $0.recommendedMinutes) })
    }

    var body: some View {
        let minutes = recommendedMinutes
        let timers = themes.reduce(into: [UUID: StudyTimerAttributes.ContentState]()) { states, theme in
            states[theme.id] = StudyTimerLiveActivity.state(for: theme, recommendedMinutes: minutes[theme.id] ?? 0)
        }

        let running = themes.reduce(into: [UUID: String]()) { result, theme in
            if theme.timerStartedAt != nil { result[theme.id] = theme.title }
        }

        TabView {
            Tab("Temas", systemImage: "list.clipboard.fill"){
                ThemeCoordinatorView(recommendedMinutes: minutes)
            }
            Tab("Demandas",systemImage: "checklist"){
                DemandsView()
            }
            Tab("Meu ritmo", systemImage: "waveform.path.ecg") {
                MyRhythmView(
                    recommendedMinutes: minutes,
                    viewModel: MyRhythmViewModel(
                        userRepository: UserRepository(context: modelContext),
                        themeRepository: ThemeRepository(context: modelContext)
                    )
                )
            }
        }
        .tint(Color("ButtonColor"))
        .onChange(of: minutes, initial: true) { previous, recommendations in
            for theme in themes {
                if let minutes = recommendations[theme.id] {
                    theme.updateTimerGoal(from: previous[theme.id], to: minutes)
                }
            }
        }
        .onChange(of: running, initial: true) { _, current in
            StudyTimerNotifications.sync(running: current)
        }
        .onChange(of: timers, initial: true) { previous, current in
            let initialSync = previous == current
            for (id, state) in current where initialSync || previous[id] != state {
                let start = state.phase.startedAt
                let beganRunning = start != nil && start != previous[id]?.phase.startedAt
                StudyTimerLiveActivity.sync(themeID: id, state: state, canStart: beganRunning)
            }
            // Reiniciar e salvar encerram a atividade no próprio toque. Aqui tratamos a exclusão do tema.
            for id in previous.keys where current[id] == nil && !themes.contains(where: { $0.id == id }) {
                StudyTimerLiveActivity.end(themeID: id)
            }
        }
    }
}

#Preview {
    AppTabView()
}

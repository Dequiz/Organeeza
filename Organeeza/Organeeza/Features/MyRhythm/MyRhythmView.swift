//
//  MyRhythmView.swift
//  Organeeza
//
//  Created by Pedro Canute on 27/11/26.
//

import SwiftUI
import SwiftData

/// Tela da aba Meu Ritmo. Reúne o resumo do perfil e os cards dos temas, com filtros de conclusão e
/// opções de ordenação.
///
/// Em `AppTabView`, use `MyRhythmView(recommendedMinutes: minutes, viewModel: model)`. O modelo carrega
/// o resumo e a lista. O dicionário fornece a sugestão em minutos ao abrir o detalhe de um tema.
struct MyRhythmView: View {
    @Environment(\.modelContext) private var modelContext
    var recommendedMinutes: [UUID: Int] = [:]
    @State var viewModel: MyRhythmViewModel
    @State private var coordinator = Coordinator()
    /// Controla a sheet "Editar meu Ritmo".
    @State private var isShowingEditProfile = false
    @State private var themeToDelete: Theme?
    @State private var showsDeleteError = false
    
    var body: some View {
        NavigationStack(path: $coordinator.path) {
            dashboard
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .themeDetail(let theme):
                        coordinator.view(for: route, repository: ThemeRepository(context: modelContext),
                                         recommendedMinutes: recommendedMinutes[theme.id] ?? 0)
                    }
                }
        }
    }
    
    private var dashboard: some View {
        let studied = viewModel.totalStudiedMinutes
        let goal = viewModel.totalMinutes
        let extra = studied - goal
        let themes = viewModel.visibleThemes
        let hasVisibleThemes = !viewModel.themes.isEmpty && !themes.isEmpty

        return List {
            VStack(alignment: .leading, spacing: 24) {
                // Header
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Meu Ritmo")
                            .font(.system(size: 34, weight: .bold))
                            .foregroundStyle(Color("ViewTitleColor"))
                        
                        Spacer()
                        
                        TipsButton(tips: ScreenTip.rhythmTips)
                    }
                    
                    Text("Acompanhe seu ritmo de estudo")
                        .font(.system(size: 15))
                        .foregroundStyle(Color("ViewSubtitleColor"))
                }
                
                RhythmSummaryCard(
                    userName: viewModel.userName,
                    avatar: viewModel.user?.avatar ?? .lightTerracota,
                    days: viewModel.studyDayCount,
                    studiedText: StudyTimeFormatter.format(extra > 0 ? extra : studied),
                    goalText: extra > 0
                        ? "além das \(StudyTimeFormatter.format(goal))"
                        : "de \(StudyTimeFormatter.format(goal))",
                    progress: viewModel.totalProgress
                ) {
                    isShowingEditProfile = true
                }
                
                if viewModel.themes.isEmpty {
                    EmptyStateView(
                        title: "Nenhum tema para acompanhar",
                        message: "Adicione temas na aba Temas para ver aqui quanto estudar em cada um."
                    )
                    .padding(.top, 40)
                } else {
                    // Título da lista + filtro
                    HStack {
                        Text(viewModel.completionFilter == .all ? "Por \(viewModel.sortOrder.lowercased())" : "Temas \(viewModel.completionFilter.rawValue.lowercased())")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(Color("LabelColor"))
                        
                        Spacer()
                        
                        Menu {
                            Picker("Mostrar temas", selection: $viewModel.completionFilter) {
                                ForEach(MyRhythmViewModel.CompletionFilter.allCases, id: \.self) { filter in
                                    Text(filter.rawValue).tag(filter)
                                }
                            }
                            Divider()
                            Picker("Ordenar por", selection: $viewModel.sortOrder) {
                                Text("Prioridade").tag("Prioridade")
                                Text("Nome").tag("Nome")
                                Text("Data da prova").tag("Data da prova")
                            }
                        } label: {
                            Image(systemName: "line.3.horizontal.decrease")
                                .font(.system(size: 20))
                                .foregroundStyle(Color("LabelColor"))
                                .frame(width: 44, height: 44)
                        }
                        .glassEffect(.regular.interactive(), in: .circle)
                        .accessibilityLabel("Filtrar e ordenar temas")
                    }
                    
                    if themes.isEmpty {
                        if viewModel.completionFilter == .incomplete {
                            EmptyStateView(
                                title: "Todos os temas concluídos",
                                message: "Você atingiu a sugestão de estudo de cada tema."
                            )
                        } else {
                            EmptyStateView(
                                title: "Nenhum tema concluído",
                                message: "Os temas aparecem aqui quando o tempo registrado atinge a sugestão de estudo."
                            )
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .buttonStyle(.plain)
            .listRowInsets(EdgeInsets(
                top: 18,
                leading: 24,
                bottom: hasVisibleThemes ? 8 : 24,
                trailing: 24
            ))
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)

            if !viewModel.themes.isEmpty {
                ForEach(themes) { theme in
                    let studiedTime = viewModel.formatted(viewModel.studiedMinutes(for: theme))
                    let suggestedTime = viewModel.formatted(viewModel.suggestedMinutes(for: theme))

                    ThemeActionsMenu(theme: theme, coordinator: coordinator) {
                        themeToDelete = theme
                    } label: {
                        ThemeProgressCard(
                            title: theme.title,
                            subtitle: viewModel.subtitle(for: theme),
                            studied: studiedTime,
                            suggested: suggestedTime,
                            progress: viewModel.progress(for: theme),
                            helpLevel: theme.helpLevel
                        )
                    }
                    .frame(maxWidth: .infinity)
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button("Excluir", systemImage: "trash") {
                            themeToDelete = theme
                        }
                        .tint(.red)

                        Button("Editar", systemImage: "pencil") {
                            coordinator.present(.editTheme(theme))
                        }
                    }
                    .listRowInsets(EdgeInsets(top: 0, leading: 24, bottom: 0, trailing: 24))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                }
            }
        }
        .listStyle(.plain)
        .listRowSpacing(16)
        .contentMargins(.bottom, hasVisibleThemes ? 24 : 0, for: .scrollContent)
        .scrollContentBackground(.hidden)
        .background(Color("BackgroundColorView"))
        .onAppear {
            try? viewModel.load()
        }
        .sheet(item: $coordinator.sheet, onDismiss: {
            try? viewModel.load()
        }) { sheet in
            coordinator.view(for: sheet, repository: ThemeRepository(context: modelContext))
        }
        .alert(item: $themeToDelete) { theme in
            Alert(
                title: Text("Excluir \(theme.title)?"),
                message: Text("As avaliações e as sessões de estudo deste tema também serão excluídas."),
                primaryButton: .destructive(Text("Excluir")) {
                    do {
                        try withAnimation {
                            try viewModel.delete(theme: theme)
                        }
                    } catch {
                        showsDeleteError = true
                    }
                },
                secondaryButton: .cancel(Text("Cancelar"))
            )
        }
        .alert("Não foi possível excluir o tema.", isPresented: $showsDeleteError) {
            Button("OK", role: .cancel) {}
        }
        .sheet(isPresented: $isShowingEditProfile, onDismiss: {
            try? viewModel.load()
        }) {
            EditProfileSheet(
                viewModel: EditProfileViewModel(
                    repository: UserRepository(context: modelContext)
                )
            )
        }
    }
}

#Preview {
    let container = try! ModelContainer(
        for: User.self, Theme.self, Exam.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )
    let context = container.mainContext
    
    return MyRhythmView(
        viewModel: MyRhythmViewModel(
            userRepository: UserRepository(context: context),
            themeRepository: ThemeRepository(context: context)
        )
    )
    .modelContainer(container)
}


//
//  DemandsView.swift
//  Organeeza
//
//  Created by Andre on 26/12/26.
//

import SwiftUI
import SwiftData

struct DemandsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var themes: [Theme]

    @State private var viewModel = DemandsViewModel()
    @State private var coordinator = Coordinator()
    @State private var isShowingMonthYearPicker = false

    var body: some View {
        let repository = ThemeRepository(context: modelContext)
        let sections = viewModel.groupedDemands(from: themes)

        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header: Título + botões circulares Agrupar e +
                HStack {
                    Text("Demandas")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundStyle(Color("ViewTitleColor"))

                    Spacer()

                    HStack(spacing: 12) {
                        filterMenuButton

                        Button {
                            coordinator.present(.newDemand(viewModel.selectedDate ?? .now))
                        } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 20, weight: .medium))
                                .foregroundStyle(Color("LabelColor"))
                                .frame(width: 44, height: 44)
                        }
                        .glassEffect(.regular.interactive(), in: .circle)
                        .accessibilityLabel("Inserir demanda")
                    }
                }

                // Seletor de Mês e Ano + Barra Semanal
                VStack(alignment: .leading, spacing: 14) {
                    Button {
                        isShowingMonthYearPicker = true
                    } label: {
                        HStack(spacing: 8) {
                            Text(viewModel.title(for: viewModel.selectedMonth))
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundStyle(Color("ButtonColor"))

                            Image(systemName: "chevron.up.chevron.down")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Color("LabelColor"))
                                .frame(width: 20, height: 26)
                                .glassEffect(.regular, in: .capsule)
                        }
                    }
                    .buttonStyle(.plain)
                    .sheet(isPresented: $isShowingMonthYearPicker) {
                        MonthYearPickerSheet(
                            years: viewModel.availableYears,
                            initialMonth: viewModel.selectedMonth
                        ) { newMonth in
                            withAnimation(.snappy(duration: 0.22)) {
                                viewModel.selectedMonth = newMonth
                            }
                        }
                    }

                    DemandsWeekCalendarView(
                        days: viewModel.currentWeekDays,
                        weekdayTitle: { viewModel.weekdayShortTitle(for: $0) },
                        dayNumberTitle: { viewModel.dayNumberTitle(for: $0) },
                        isSelected: { viewModel.isSelectedDay($0) },
                        onSelectDay: { viewModel.selectDay($0) },
                        onPreviousWeek: {
                            withAnimation(.snappy(duration: 0.22)) {
                                viewModel.shiftWeek(by: -1)
                            }
                        },
                        onNextWeek: {
                            withAnimation(.snappy(duration: 0.22)) {
                                viewModel.shiftWeek(by: 1)
                            }
                        }
                    )
                }

                // Segmented Control: A fazer | Concluídas
                DemandsSegmentedControl(selection: $viewModel.selectedTab)

                // Lista agrupada de demandas
                if sections.isEmpty {
                    EmptyStateView(
                        title: viewModel.selectedTab == .toDo
                            ? "Nenhuma demanda a fazer"
                            : "Nenhuma demanda concluída",
                        message: viewModel.selectedTab == .toDo
                            ? "Toque no + para inserir uma nova demanda ou selecione outra data."
                            : "Marque uma demanda como concluída para vê-la aqui."
                    )
                    .padding(.top, 28)
                } else {
                    VStack(alignment: .leading, spacing: 20) {
                        ForEach(sections) { section in
                            VStack(alignment: .leading, spacing: 10) {
                                sectionHeader(for: section)

                                VStack(spacing: 12) {
                                    ForEach(section.items) { item in
                                        DemandCard(
                                            demandName: item.exam.title,
                                            demandTheme: item.theme.title,
                                            colorKey: item.theme.colorKey,
                                            isCompleted: item.exam.isCompleted
                                        ) {
                                            withAnimation(.snappy(duration: 0.22)) {
                                                try? repository.toggleExamCompletion(item.exam)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 24)
            .padding(.top, 18)
            .padding(.bottom, 24)
        }
        .background {
            HoneycombBackground()
        }
        .sheet(item: $coordinator.sheet) { sheet in
            coordinator.view(for: sheet, repository: repository)
        }
    }

    @ViewBuilder
    private func sectionHeader(for section: DemandSection) -> some View {
        HStack(spacing: 8) {
            if let systemImage = section.systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color("ButtonColor"))
            } else if let colorKey = section.colorKey {
                Circle()
                    .fill(colorKey.isEmpty ? Color("ButtonColor") : Color(colorKey))
                    .frame(width: 12, height: 12)
            }

            Text(section.title)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Color("LabelColor"))
        }
        .padding(.horizontal, 4)
    }

    private var filterMenuButton: some View {
        Menu {
            Picker("Agrupar por", selection: $viewModel.groupingOption) {
                ForEach(DemandGroupingOption.allCases) { option in
                    Text(option.title)
                        .tag(option)
                }
            }
            .pickerStyle(.inline)
            .labelsVisibility(.visible)
        } label: {
            Image(systemName: "line.3.horizontal.decrease")
                .font(.system(size: 20))
                .foregroundStyle(Color("LabelColor"))
                .frame(width: 44, height: 44)
        }
        .glassEffect(.regular.interactive(), in: .circle)
        .accessibilityLabel("Agrupar demandas")
    }
}

#Preview("Com demandas (Mock)") {
    DemandsView()
        .modelContainer(DemandsPreviewMock.makeContainer())
}

#Preview("Sem demandas") {
    DemandsView()
        .modelContainer(for: [User.self, Theme.self, Exam.self, StudySession.self], inMemory: true)
}

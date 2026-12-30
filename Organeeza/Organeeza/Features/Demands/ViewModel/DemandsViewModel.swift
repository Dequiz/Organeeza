//
//  DemandsViewModel.swift
//  Organeeza
//
//  Created by Andre on 26/12/26.
//

import Foundation
import Observation
import SwiftData

struct MonthYear: Hashable, Identifiable, Comparable, Sendable {
    let year: Int
    let month: Int

    var id: String { "\(year)-\(month)" }

    init(year: Int, month: Int) {
        self.year = year
        self.month = month
    }

    init(date: Date, calendar: Calendar = .current) {
        let components = calendar.dateComponents([.year, .month], from: date)
        self.year = components.year ?? 2026
        self.month = components.month ?? 1
    }

    static func < (lhs: MonthYear, rhs: MonthYear) -> Bool {
        if lhs.year != rhs.year {
            return lhs.year < rhs.year
        }
        return lhs.month < rhs.month
    }

    func startDate(using calendar: Calendar = .current) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: 1)) ?? .now
    }

    func title(using calendar: Calendar = .current) -> String {
        let ptBR = Locale(identifier: "pt_BR")
        let monthName = startDate(using: calendar)
            .formatted(.dateTime.month(.wide).locale(ptBR))
            .capitalized(with: ptBR)
        return "\(monthName) \(year)"
    }

    /// Lista fixa dos 12 meses do ano (1 = Janeiro ... 12 = Dezembro) em português.
    static let allMonths: [(number: Int, name: String)] = {
        let ptBR = Locale(identifier: "pt_BR")
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = ptBR
        return calendar.standaloneMonthSymbols.enumerated().map { index, symbol in
            (number: index + 1, name: symbol.capitalized(with: ptBR))
        }
    }()
}

/// Aba de status selecionada na tela de Demandas.
enum DemandStatusTab: String, CaseIterable, Identifiable, Sendable {
    case toDo = "A fazer"
    case completed = "Concluídas"

    var id: String { rawValue }
}

/// Opção de agrupamento das demandas no menu de filtro.
enum DemandGroupingOption: String, CaseIterable, Identifiable, Sendable {
    case category = "Categoria"
    case theme = "Tema"

    var id: String { rawValue }
    var title: String { rawValue }
}

/// Par `(Theme, Exam)` exibido na lista de demandas.
struct DemandItem: Identifiable {
    let theme: Theme
    let exam: Exam

    var id: PersistentIdentifier {
        exam.persistentModelID
    }
}

/// Seção agrupada (por categoria ou por tema) exibida na lista de Demandas.
struct DemandSection: Identifiable {
    let id: String
    let title: String
    let systemImage: String?
    let colorKey: String?
    let items: [DemandItem]
}

@MainActor
@Observable
final class DemandsViewModel {
    private static let weekdayLabels = ["Seg", "Ter", "Qua", "Qui", "Sex", "Sáb", "Dom"]

    private let calendar: Calendar
    private let referenceDate: Date
    private var isSyncingMonthFromWeek = false

    var selectedMonth: MonthYear {
        didSet {
            guard selectedMonth != oldValue, !isSyncingMonthFromWeek else { return }
            let targetDate: Date
            if MonthYear(date: referenceDate, calendar: calendar) == selectedMonth {
                targetDate = calendar.startOfDay(for: referenceDate)
            } else {
                targetDate = selectedMonth.startDate(using: calendar)
            }
            weekReferenceDate = targetDate
            selectedDate = targetDate
        }
    }

    /// Data de referência da semana visível na barra horizontal.
    var weekReferenceDate: Date

    /// Dia selecionado na barra semanal. Se `nil`, mostra todas as demandas do `selectedMonth`.
    var selectedDate: Date?

    var selectedTab: DemandStatusTab = .toDo
    var groupingOption: DemandGroupingOption = .category

    var yearSpan: Int = 10

    init(
        date: Date = .now,
        calendar: Calendar = .current
    ) {
        self.calendar = calendar
        let startOfToday = calendar.startOfDay(for: date)
        self.referenceDate = startOfToday
        self.weekReferenceDate = startOfToday
        self.selectedDate = startOfToday
        self.selectedMonth = MonthYear(date: startOfToday, calendar: calendar)
    }

    /// Anos exibidos na roleta: do ano atual até `anoAtual + 10` (incluindo o ano selecionado caso tenha voltado pela semana).
    var availableYears: [Int] {
        let currentYear = calendar.component(.year, from: referenceDate)
        let startYear = min(currentYear, selectedMonth.year)
        let endYear = max(currentYear + yearSpan, selectedMonth.year)
        return Array(startYear...endYear)
    }

    func title(for month: MonthYear) -> String {
        month.title(using: calendar)
    }

    // MARK: - Calendário semanal (Seg a Dom)

    var currentWeekDays: [Date] {
        let start = startOfWeekMonday(for: weekReferenceDate)
        return (0..<7).compactMap { dayOffset in
            calendar.date(byAdding: .day, value: dayOffset, to: start)
        }
    }

    func weekdayShortTitle(for date: Date) -> String {
        let weekday = calendar.component(.weekday, from: date)
        let mondayBasedIndex = (weekday + 5) % 7
        return Self.weekdayLabels[mondayBasedIndex]
    }

    func dayNumberTitle(for date: Date) -> String {
        let day = calendar.component(.day, from: date)
        return String(format: "%02d", day)
    }

    func isSelectedDay(_ date: Date) -> Bool {
        guard let selectedDate else { return false }
        return calendar.isDate(date, inSameDayAs: selectedDate)
    }

    func selectDay(_ date: Date) {
        let normalized = calendar.startOfDay(for: date)
        if let selectedDate, calendar.isDate(selectedDate, inSameDayAs: normalized) {
            // Tocar novamente no dia ativo remove o filtro diário e exibe o mês todo
            self.selectedDate = nil
        } else {
            self.selectedDate = normalized
            syncMonthFromDate(normalized)
        }
    }

    func shiftWeek(by weeks: Int) {
        guard let shifted = calendar.date(byAdding: .day, value: weeks * 7, to: weekReferenceDate) else {
            return
        }
        let normalized = calendar.startOfDay(for: shifted)
        weekReferenceDate = normalized

        if let currentSelected = selectedDate,
           let shiftedSelected = calendar.date(byAdding: .day, value: weeks * 7, to: currentSelected) {
            let normalizedSelected = calendar.startOfDay(for: shiftedSelected)
            selectedDate = normalizedSelected
            syncMonthFromDate(normalizedSelected)
        } else {
            syncMonthFromDate(normalized)
        }
    }

    private func startOfWeekMonday(for date: Date) -> Date {
        let normalized = calendar.startOfDay(for: date)
        let weekday = calendar.component(.weekday, from: normalized)
        let offsetToMonday = (weekday + 5) % 7
        return calendar.date(byAdding: .day, value: -offsetToMonday, to: normalized) ?? normalized
    }

    private func syncMonthFromDate(_ date: Date) {
        let targetMonth = MonthYear(date: date, calendar: calendar)
        guard targetMonth != selectedMonth else { return }
        isSyncingMonthFromWeek = true
        selectedMonth = targetMonth
        isSyncingMonthFromWeek = false
    }

    // MARK: - Filtragem e Agrupamento (Categoria ou Tema)

    func groupedDemands(from themes: [Theme]) -> [DemandSection] {
        let filteredItems = themes
            .flatMap { theme in
                theme.exams.map { exam in
                    DemandItem(theme: theme, exam: exam)
                }
            }
            .filter { item in
                switch selectedTab {
                case .toDo:
                    guard !item.exam.isCompleted else { return false }
                case .completed:
                    guard item.exam.isCompleted else { return false }
                }

                if let selectedDate {
                    return calendar.isDate(item.exam.date, inSameDayAs: selectedDate)
                } else {
                    return MonthYear(date: item.exam.date, calendar: calendar) == selectedMonth
                }
            }

        guard !filteredItems.isEmpty else { return [] }

        switch groupingOption {
        case .category:
            return DemandCategory.groupingOrder.compactMap { category in
                let items = filteredItems
                    .filter { $0.exam.category == category }
                    .sorted(by: sortItemsByDateAndTitle)

                guard !items.isEmpty else { return nil }
                return DemandSection(
                    id: "category-\(category.id)",
                    title: category.title,
                    systemImage: category.systemImage,
                    colorKey: nil,
                    items: items
                )
            }

        case .theme:
            let sortedThemes = themes.sorted {
                $0.title.localizedStandardCompare($1.title) == .orderedAscending
            }

            return sortedThemes.compactMap { theme in
                let items = filteredItems
                    .filter { $0.theme.id == theme.id }
                    .sorted(by: sortItemsByDateAndTitle)

                guard !items.isEmpty else { return nil }
                return DemandSection(
                    id: "theme-\(theme.id.uuidString)",
                    title: theme.title,
                    systemImage: nil,
                    colorKey: theme.colorKey,
                    items: items
                )
            }
        }
    }

    private func sortItemsByDateAndTitle(_ lhs: DemandItem, _ rhs: DemandItem) -> Bool {
        if lhs.exam.date != rhs.exam.date {
            return lhs.exam.date < rhs.exam.date
        }
        return lhs.exam.title.localizedStandardCompare(rhs.exam.title) == .orderedAscending
    }
}

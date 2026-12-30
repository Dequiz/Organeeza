//
//  DemandFormViewModel.swift
//  Organeeza
//
//  Created by Andre on 26/12/26.
//

import Foundation
import Observation

enum DemandFormError: LocalizedError {
    case invalidTitle
    case titleTooLong
    case missingTheme
    case pastDate
    case missingCategory

    var errorDescription: String? {
        switch self {
        case .invalidTitle:
            "Informe o nome da demanda."
        case .titleTooLong:
            "Use até \(Theme.maxTitleLength) caracteres no nome da demanda."
        case .missingTheme:
            "Crie um tema na aba Temas antes de inserir uma demanda."
        case .pastDate:
            "Escolha a data de hoje ou uma data futura para a demanda."
        case .missingCategory:
            "Informe a categoria da sua demanda."
        }
    }
}

@MainActor
@Observable
final class DemandFormViewModel {
    private let repository: ThemeRepository

    var title: String = ""
    var selectedThemeID: UUID?
    var date: Date
    var repeatOption: DemandRepeatOption = .once
    var selectedCategory: DemandCategory?

    init(repository: ThemeRepository, initialDate: Date = .now) {
        self.repository = repository
        self.date = initialDate
        if let firstTheme = (try? repository.fetchAll())?.sorted(by: {
            $0.title.localizedStandardCompare($1.title) == .orderedAscending
        }).first {
            self.selectedThemeID = firstTheme.id
        }
    }

    func ensureDefaultThemeSelection(from themes: [Theme]) {
        guard !themes.isEmpty else {
            selectedThemeID = nil
            return
        }
        if let selectedThemeID, themes.contains(where: { $0.id == selectedThemeID }) {
            return
        }
        selectedThemeID = themes.first?.id
    }

    func save(in themes: [Theme]) async throws {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else {
            throw DemandFormError.invalidTitle
        }
        guard trimmedTitle.count <= Theme.maxTitleLength else {
            throw DemandFormError.titleTooLong
        }
        guard let selectedThemeID,
              let theme = themes.first(where: { $0.id == selectedThemeID }) else {
            throw DemandFormError.missingTheme
        }

        let today = Calendar.current.startOfDay(for: .now)
        guard Calendar.current.startOfDay(for: date) >= today else {
            throw DemandFormError.pastDate
        }

        guard let category = selectedCategory else {
            throw DemandFormError.missingCategory
        }

        let exam = Exam(
            title: trimmedTitle,
            date: date,
            category: category,
            repeatOption: repeatOption
        )

        try repository.addExam(exam, to: theme)

        if theme.syncWithCalendar {
            try? await CalendarManager().adicionarEvento(titulo: exam.title, inicio: exam.date)
        }
    }
}

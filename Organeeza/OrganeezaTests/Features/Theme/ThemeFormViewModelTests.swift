import Foundation
import SwiftData
import Testing
@testable import Organeeza

@MainActor
struct ThemeFormViewModelTests {
    let container: ModelContainer
    let repository: ThemeRepository
    
    init() throws {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: Theme.self, Exam.self, configurations: configuration)
        self.container = container
        repository = ThemeRepository(context: ModelContext(container))
    }
    
    @Test func deletesSavedThemeAndItsExamsWithAnInvalidDraft() throws {
        let exam = Exam(title: "P1", date: .now)
        let theme = try Theme(title: "Física", helpLevel: 2, colorKey: "LightCyan", exams: [exam])
        try repository.add(theme)
        let form = ThemeFormViewModel(repository: repository, theme: theme)
        form.title = ""
        
        #expect(form.savedTitle == "Física")
        #expect(!form.canSave)
        try form.delete()
        
        let reader = ModelContext(container)
        #expect(try reader.fetchCount(FetchDescriptor<Theme>()) == 0)
        #expect(try reader.fetchCount(FetchDescriptor<Exam>()) == 0)
        #expect(!form.isEditing)
    }
    
    //    @Test func savedPriorityChangesTheRankAndDiscardRestoresTheToggle() throws {
    //        let form = ThemeFormViewModel(repository: repository)
    //        form.title = "Física"
    //        form.colorKey = "LightCyan"
    //        form.helpLevel = 3
    //        #expect(!form.isPriority)
    //        form.isPriority = true
    //        try form.save()
    //
    //        let other = try Theme(title: "Cálculo", helpLevel: 4, colorKey: "LightGreen")
    //        try repository.add(other)
    //        let reader = ThemeRepository(context: ModelContext(container))
    //        let themes = try reader.fetchAll()
    //        let physics = try #require(themes.first { $0.title == "Física" })
    //        let editor = ThemeFormViewModel(repository: reader, theme: physics)
    //        let user = try User(name: "Pedro", studyDayCount: 1, availableMinutesPerDay: 60)
    //        let planner = GenerateStudyPlanUseCase()
    //
    //        editor.isPriority = false
    //        editor.reloadSavedTheme()
    //        #expect(editor.isPriority)
    //        let prioritized = try #require(planner.execute(user: user, themes: themes)?.themes.first)
    //        #expect(prioritized.id == physics.id)
    //        #expect(prioritized.priorityScore == 1.875)
    //
    //        editor.isPriority = false
    //        try editor.save()
    //        let updated = try #require(planner.execute(user: user, themes: themes))
    //        #expect(updated.themes.first?.id == other.id)
    //        #expect(updated.themes.last?.priorityScore == 1.5)
    //    }
    //
    //    @Test func invalidTitleLeavesStoreEmpty() throws {
    //        let form = ThemeFormViewModel(repository: repository)
    //        form.title = "   "
    //        form.colorKey = "red"
    //        #expect(throws: ThemeError.invalidTitle) { try form.save() }
    //        let reader = ModelContext(container)
    //        let saved = try reader.fetch(FetchDescriptor<Theme>())
    //        #expect(saved.isEmpty)
    //    }
    //
    //    @Test func incompleteExamPreventsSaving() throws {
    //        let form = ThemeFormViewModel(repository: repository)
    //        form.title = "Física"
    //        form.colorKey = "red"
    //        form.setIncludesExams(true)
    //
    //        #expect(form.examsList.count == 1)
    //        #expect(!form.canSave)
    //        #expect(throws: ThemeFormError.missingExamTitle) { try form.save() }
    //        let themes = try repository.fetchAll()
    //        #expect(themes.isEmpty)
    //    }
    //
    //    @Test func requiresANameBeforeAddingAnotherExam() async throws {
    //        let form = ThemeFormViewModel(repository: repository)
    //        form.title = "Física"
    //        form.setIncludesExams(true)
    //        let first = try #require(form.examsList.last)
    //        for blank in ["", "  \n "] {
    //            first.title = blank
    //            #expect(!form.canAddExam)
    //            form.addExam()
    //            #expect(form.examsList.count == 1)
    //            #expect(throws: ThemeFormError.missingExamTitle) { try form.save() }
    //        }
    //
    //        first.title = " P1 "
    //        #expect(form.canAddExam)
    //        form.addExam()
    //        #expect(form.examsList.count == 2)
    //        #expect(!form.canAddExam)
    //        form.examsList[1].title = "P2"
    //        #expect(throws: ThemeFormError.missingColor) { try form.save() }
    //        form.colorKey = "LightCyan"
    //        try form.save()
    //        #expect(Set(form.examsList.map(\.title)) == ["P1", "P2"])
    //    }
    //
    //    @Test func rejectsYesterdayAndAcceptsStartOfToday() throws {
    //        let today = Calendar.current.startOfDay(for: .now)
    //        let form = ThemeFormViewModel(repository: repository)
    //        form.title = "Física"
    //        form.colorKey = "LightCyan"
    //        form.setIncludesExams(true)
    //        let exam = try #require(form.examsList.first)
    //        exam.title = "P1"
    //        exam.date = today.addingTimeInterval(-1)
    //        #expect(!form.canSave)
    //        #expect(throws: ThemeFormError.pastExamDate) { try form.save() }
    //
    //        exam.date = today
    //        try form.save()
    //        #expect(try repository.fetchAll().first?.exams.first?.date == today)
    //    }
    //
    //    @Test func editsThemeWithoutRewritingHistoricalData() throws {
    //        let yesterday = Calendar.current.startOfDay(for: .now).addingTimeInterval(-1)
    //        let exam = Exam(title: "P1", date: yesterday)
    //        let theme = try Theme(title: "Física", helpLevel: 1, colorKey: "LightCyan", exams: [exam])
    //        let legacyTitle = String(repeating: "x", count: 80)
    //        theme.title = legacyTitle
    //        try repository.add(theme)
    //        let form = ThemeFormViewModel(repository: repository, theme: theme)
    //        form.helpLevel = 4
    //        try form.save()
    //        #expect(theme.title == legacyTitle)
    //        #expect(exam.date == yesterday)
    //
    //        let row = try #require(form.examsList.first)
    //        row.date = yesterday.addingTimeInterval(-86400)
    //        #expect(throws: ThemeFormError.pastExamDate) { try form.save() }
    //        row.date = yesterday
    //        form.title = String(repeating: "y", count: 61)
    //        #expect(throws: ThemeError.titleTooLong) { try form.save() }
    //    }
    //
    //    @Test func toggleRetainsDraftAndOnlySavesEnabledExams() throws {
    //        let form = ThemeFormViewModel(repository: repository)
    //
    //        form.title = "  Estudar Física  "
    //        form.colorKey = "red"
    //        form.setIncludesExams(true)
    //
    //        try #require(form.examsList.count == 1)
    //        form.examsList[0].title = " P1 "
    //        form.setIncludesExams(false)
    //        form.setIncludesExams(true)
    //
    //        #expect(form.examsList.map(\.title) == [" P1 "])
    //        #expect(form.canSave)
    //
    //        try form.save()
    //
    //        let savedThemes = try repository.fetchAll()
    //        let saved = try #require(savedThemes.first)
    //
    //        #expect(saved.title == "Estudar Física")
    //        #expect(saved.exams.map(\.title) == ["P1"])
    //
    //        form.setIncludesExams(false)
    //
    //        try form.save()
    //
    //        let reader = ModelContext(container)
    //        let themes = try reader.fetch(FetchDescriptor<Theme>())
    //        let exams = try reader.fetch(FetchDescriptor<Exam>())
    //
    //        #expect(themes.count == 1)
    //        #expect(themes.first?.exams.isEmpty == true)
    //        #expect(exams.isEmpty)
    //    }
    //
    //    @Test func removingLastExamCanBeDiscardedOrSaved() throws {
    //        let exam = Exam(title: "P1", date: .now)
    //        let theme = try Theme(title: "Física", helpLevel: 2, colorKey: "LightCyan", exams: [exam])
    //        try repository.add(theme)
    //        let form = ThemeFormViewModel(repository: repository, theme: theme)
    //
    //        form.removeExam(try #require(form.examsList.first))
    //        #expect(!form.includesExams)
    //        #expect(theme.exams.first?.title == "P1")
    //
    //        form.reloadSavedTheme()
    //        #expect(form.includesExams)
    //        let restored = try #require(form.examsList.first)
    //        #expect(restored.title == "P1")
    //
    //        form.removeExam(restored)
    //        try form.save()
    //        let reader = ModelContext(container)
    //        let saved = try #require(reader.fetch(FetchDescriptor<Theme>()).first)
    //        #expect(!saved.hasExam)
    //        #expect(try reader.fetchCount(FetchDescriptor<Exam>()) == 0)
    //    }
    //
    //    @Test func editsStayInDraftUntilSaved() throws {
    //        let firstExam = Exam(title: "P1", date: .now)
    //        let theme = try Theme(title: "Física", helpLevel: 3, colorKey: "red", exams: [firstExam])
    //        try repository.add(theme)
    //        let firstID = firstExam.persistentModelID
    //        let form = ThemeFormViewModel(repository: repository, theme: theme)
    //
    //        try #require(form.examsList.count == 1)
    //        form.examsList[0].title = "Recuperação"
    //        form.title = "Física II"
    //        #expect(firstExam.title == "P1")
    //        #expect(theme.title == "Física")
    //
    //        form.addExam()
    //        try #require(form.examsList.count == 2)
    //        form.examsList[1].title = "P2"
    //        try form.save()
    //        let reader = ModelContext(container)
    //        let themes = try reader.fetch(FetchDescriptor<Theme>())
    //        #expect(themes.count == 1)
    //        let edited = try #require(themes.first)
    //        #expect(edited.title == "Física II")
    //        #expect(Set(edited.exams.map(\.title)) == ["Recuperação", "P2"])
    //        #expect(edited.exams.first { $0.persistentModelID == firstID }?.title == "Recuperação")
    //    }
    //}
}

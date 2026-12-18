//  ThemeFormViewModel.swift
//  Organeeza
//
//  Created by Pedro Canute on 01/12/26.
//

import Foundation
import Observation

/// Dados que ainda faltam para concluir o formulário.
///
/// O formulário apresenta a descrição localizada ao tentar salvar uma cor ou avaliação inválida. Esses
/// casos complementam a validação de título e dificuldade feita por `Theme`.
enum ThemeFormError: LocalizedError {
    case missingColor
    case missingExam
    case missingExamTitle
    case pastExamDate

    var errorDescription: String? {
        switch self {
        case .missingColor: "Escolha uma cor para o tema."
        case .missingExam: "Adicione uma avaliação ou desative “Possui avaliações ou demandas”."
        case .missingExamTitle: "Preencha o nome da avaliação ou demanda que está em branco."
        case .pastExamDate: "Escolha a data de hoje ou uma data futura para a avaliação."
        }
    }
}

/// Guarda os campos da tela de criação e edição de um tema.
///
/// A View altera os campos enquanto a pessoa digita. Ao confirmar, chama
/// ``save()``. Para cancelar, basta fechar a tela.
///
/// Use `ThemeFormViewModel(repository: repository, theme: theme)` para editar o tema selecionado. Omita
/// `theme` na criação.
@MainActor
@Observable
final class ThemeFormViewModel {
    private let repository: ThemeRepository
    private var theme: Theme?

    // Cada cópia editável aponta para a avaliação que deve atualizar ao salvar.
    private var originals: [Exam: Exam] = [:]

    var title = ""
    var helpLevel = 1
    var isPriority = false
    var colorKey = ""
    var willSaveInCalendar = false
    private(set) var includesExams = false
    private(set) var examsList: [Exam] = []

    var isEditing: Bool { theme != nil }
    var savedTitle: String? { theme?.title }

    var titleCharacterCount: Int {
        title.trimmingCharacters(in: .whitespacesAndNewlines).count
    }
    
    

    /// Indica se o botão de salvar pode ser habilitado com os valores atuais.
    var canSave: Bool { (try? validate()) != nil }

    var canAddExam: Bool {
        guard let lastExam = examsList.last else { return true }
        return !lastExam.trimmedTitle.isEmpty
    }

    /// Sem um tema, abre um formulário vazio. Com um tema, carrega os campos para edição.
    init(repository: ThemeRepository, theme: Theme? = nil) {
        self.repository = repository
        self.theme = theme

        reloadSavedTheme()
    }

    /// Recria o rascunho a partir do tema salvo, inclusive as cópias das avaliações.
    func reloadSavedTheme() {
        guard let theme else { return }
        title = theme.title
        helpLevel = theme.helpLevel
        isPriority = theme.isPriority
        colorKey = theme.colorKey
        includesExams = theme.hasExam
        willSaveInCalendar = theme.syncWithCalendar
        loadExams(from: theme)
    }

    /// Ao ligar o toggle, abre a primeira linha. Ao desligar, mantém o que foi digitado
    /// para que a pessoa possa ligar novamente enquanto preenche o formulário.
    func setIncludesExams(_ enabled: Bool) {
        includesExams = enabled
        if enabled && examsList.isEmpty {
            addExam()
        }
    }

    /// Abre uma linha em branco. O campo de texto preenche o título e o seletor altera a data.
    func addExam() {
        guard canAddExam else { return }
        sortExams()
        examsList.append(Exam(title: "", date: .now))
    }

    /// Retira a linha do formulário. A exclusão no banco acontece ao salvar.
    func removeExam(_ exam: Exam) {
        sortExams()
        examsList.removeAll { $0 == exam }
        originals[exam] = nil
        if examsList.isEmpty {
            setIncludesExams(false)
        }
    }

    func delete() throws {
        guard let theme else { return }
        try repository.delete(theme: theme)
        self.theme = nil
    }

    /// Cria o tema ou atualiza o que foi aberto. Com o toggle desligado, salva sem avaliações.
    /// - Throws: Um erro de validação ou de gravação. A View pode manter a tela aberta para correção.
    func save() async throws {
        let name = try validate()
        let savedTheme: Theme

        if let theme {
            try repository.update(theme) {
                theme.title = name
                theme.helpLevel = helpLevel
                theme.isPriority = isPriority
                theme.colorKey = colorKey
                theme.exams = examsForSaving()
                theme.syncWithCalendar = includesExams && willSaveInCalendar
            }
            savedTheme = theme
        } else {
            savedTheme = try Theme(
                title: name,
                helpLevel: helpLevel,
                colorKey: colorKey,
                exams: examsForSaving(),
                isPriority: isPriority,
                syncWithCalendar: includesExams && willSaveInCalendar
            )
            try repository.add(savedTheme)
            theme = savedTheme
        }
        title = name
        if savedTheme.syncWithCalendar {
            await saveExamsInCalendar(exams: savedTheme.exams)
        }
        loadExams(from: savedTheme)
    }
    
    func saveExamsInCalendar(exams: [Exam]) async {
       let calendar = CalendarManager()
        for exam in exams{
            do{
                try await calendar.adicionarEvento(titulo: exam.title, inicio: exam.date)
            }catch{
               print(error.localizedDescription)
            }
        }
    }

    /// Valida o rascunho antes de alterar os objetos persistidos.
    ///
    /// Uma avaliação nova ou reagendada deve ter data a partir do início do dia local. Uma avaliação já salva pode manter sua data original, mesmo que ela tenha passado.
    private func validate() throws -> String {
        let name = try Theme.validate(title: title, helpLevel: helpLevel, existingTitle: theme?.title)

        if includesExams {
            if examsList.isEmpty { throw ThemeFormError.missingExam }
            let today = Calendar.current.startOfDay(for: .now)
            for exam in examsList {
                if exam.trimmedTitle.isEmpty {
                    throw ThemeFormError.missingExamTitle
                }
                if exam.date < today && exam.date != originals[exam]?.date {
                    throw ThemeFormError.pastExamDate
                }
            }
        }
        if colorKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            throw ThemeFormError.missingColor
        }
        return name
    }
    
    func sortExams(){
        examsList.sort{$0.date < $1.date}
    }

    /// Cria cópias editáveis das avaliações e guarda a correspondência com os objetos persistidos. Assim, cancelar descarta o rascunho e salvar atualiza as avaliações existentes com a mesma identidade.
    private func loadExams(from theme: Theme) {
        examsList = []
        originals = [:]
        
        for original in theme.exams {
            let copy = Exam(title: original.title, date: original.date)
            examsList.append(copy)
            originals[copy] = original
        }
    }

    private func examsForSaving() -> [Exam] {
        guard includesExams else { return [] }

        var exams: [Exam] = []
        
        for row in examsList {
            let exam = originals[row] ?? row
            exam.title = row.trimmedTitle
            exam.date = row.date
            exams.append(exam)
        }
        return exams
    }
}

/// Oferece ao formulário o título da avaliação sem espaços nem quebras de linha nas extremidades.
///
/// A validação e o salvamento consultam `trimmedTitle` para usar a mesma versão do nome.
private extension Exam {
    var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

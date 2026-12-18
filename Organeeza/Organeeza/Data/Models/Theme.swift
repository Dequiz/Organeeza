//
//  Theme.swift
//  Organeeza
//
//  Created by Pedro Canute on 27/11/26.
//

import SwiftData
import Foundation

/// Falhas de validação do título ou do nível de ajuda de um tema.
///
/// A criação e a edição podem lançar esses erros. O formulário usa a descrição localizada para orientar
/// a correção do campo.
enum ThemeError: LocalizedError {
    case invalidTitle
    case titleTooLong
    case invalidHelpLevel

    var errorDescription: String? {
        switch self {
        case .invalidTitle: "Informe o nome do tema."
        case .titleTooLong: "Use até \(Theme.maxTitleLength) caracteres no nome do tema."
        case .invalidHelpLevel: "Escolha uma dificuldade de 1 a 5."
        }
    }
}

/// Uma matéria ou tarefa para a qual o estudante deseja se preparar.
///
/// O estudante pode cadastrar um tema sem avaliações e adicionar
/// instâncias de ``Exam`` conforme as datas forem definidas.
///
/// Para cadastrar, crie `try Theme(title: "Física", helpLevel: 3, colorKey: "LightCyan")` e passe o
/// resultado a `ThemeRepository.add(_:)`. O detalhe usa o mesmo modelo para acessar as avaliações, o
/// histórico e o estado do cronômetro.
@Model
final class Theme {
    nonisolated static let maxTitleLength = 60

    var id: UUID
    var title: String
    var helpLevel: Int
    var colorKey: String
    var isPriority: Bool
    var syncWithCalendar: Bool = false
    
    // MARK: - Estado do cronômetro
    /// Tempo acumulado antes das pausas, em segundos.
    var timerAccumulatedTime: TimeInterval? = 0

    /// Data e horário em que o trecho atual começou. Se for nil, o cronômetro está pausado.
    var timerStartedAt: Date?

    /// Saldo gravado pelas versões anteriores do cronômetro.
    var timerPlannedDuration: TimeInterval?
    
    /// Total estudado em que o cronômetro passa de regressivo para progressivo, em segundos.
    var timerGoalDuration: TimeInterval?

    /// A lista de avaliações vinculadas ao tema.
    ///
    /// Excluir o tema também exclui essas avaliações.
    @Relationship(deleteRule: .cascade)
    var exams: [Exam] = []
    
    @Relationship(deleteRule: .cascade)
    var studySessions: [StudySession] = []
    
    var recordedStudyTime: TimeInterval {
        studySessions.reduce(0) { $0 + $1.duration }
    }

    func elapsedTimerTime(at date: Date) -> TimeInterval {
        let accumulated = timerAccumulatedTime ?? 0
        guard let start = timerStartedAt else { return accumulated }
        return accumulated + date.timeIntervalSince(start)
    }

    /// Durante a regressiva, acompanha o plano. Se uma redução alcançar o tempo já estudado,
    /// o excedente começa em zero naquele instante. Após a virada, a meta do relógio fica fixa.
    func updateTimerGoal(from previousMinutes: Int?, to minutes: Int, at date: Date = .now) {
        let recommendation = TimeInterval(minutes) * 60
        if timerGoalDuration == nil {
            timerGoalDuration = TimeInterval(previousMinutes ?? minutes) * 60
        }
        guard let previousGoal = timerGoalDuration, previousGoal != recommendation else { return }

        let studied = recordedStudyTime + elapsedTimerTime(at: date)
        guard studied == 0 || studied < previousGoal else { return }
        timerGoalDuration = max(recommendation, studied)
    }

    /// Saldo da recomendação em segundos, antes de descontar o trecho ainda em andamento.
    func remainingStudyBudget(recommendedMinutes: Int) -> TimeInterval {
        max(0, TimeInterval(recommendedMinutes) * 60 - recordedStudyTime)
    }

    /// Uma propriedade calculada que retorna se o ``Theme`` possui ou não uma avaliação, verificando se a lista de avaliações não esta vazia
    var hasExam: Bool {
        return !exams.isEmpty
    }
    
    /// Cria um Tema com título, nível de ajuda necessária, código da cor escolhida e a lista de avaliações.
    ///
    ///  - Parameters:
    ///  - title: Título do tema escolhido pelo estudante
    ///  - helpLevel: Nível de ajuda que o estudante precisa num tema de 1 a 5.
    ///  > Important: O nível de ajuda aceita qualquer valor inteiro, mas a regra impõe que seu valor deve ser entre 1 e 5.
    ///  - colorKey: Nome da cor escolhida pelo usuário para o tema
    ///  - exams: Lista de avaliações, caso o usuário não tenha avaliações a lista fica vazia. []
    init(id: UUID = UUID(), title: String, helpLevel: Int, colorKey: String, exams: [Exam] = [], isPriority: Bool = false, syncWithCalendar: Bool = false) throws {
        self.id = id
        self.title = try Self.validate(title: title, helpLevel: helpLevel)
        self.helpLevel = helpLevel
        self.colorKey = colorKey
        self.exams = exams
        self.isPriority = isPriority
        self.syncWithCalendar = syncWithCalendar
    }

    /// Valida o título e o nível de ajuda e devolve o título sem espaços ou quebras de linha nas pontas.
    ///
    /// - Parameters:
    ///   - title: Nome digitado no formulário, antes de remover espaços nas extremidades.
    ///   - helpLevel: Nível de ajuda selecionado, de 1 a 5.
    ///   - existingTitle: Nome já salvo. Se coincidir com o título normalizado, a edição preserva um
    ///     nome antigo acima de ``maxTitleLength``. Títulos novos ou renomeados seguem o limite atual.
    static func validate(title: String, helpLevel: Int, existingTitle: String? = nil) throws -> String {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else {
            throw ThemeError.invalidTitle
        }
        guard trimmedTitle.count <= maxTitleLength || trimmedTitle == existingTitle else {
            throw ThemeError.titleTooLong
        }
        
        guard (1...5).contains(helpLevel) else {
            throw ThemeError.invalidHelpLevel
        }
        return trimmedTitle
    }
}

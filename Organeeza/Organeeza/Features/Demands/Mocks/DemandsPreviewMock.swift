//
//  DemandsPreviewMock.swift
//  Organeeza
//
//  Created by Andre on 26/12/26.
//

import Foundation
import SwiftData

@MainActor
enum DemandsPreviewMock {
    /// Cria um `ModelContainer` em memória populado com perfil, temas, demandas (`Exam`) e sessões de estudo
    /// respeitando todas as validações de `User`, `Theme`, `Exam` e `ThemeRepository`.
    static func makeContainer(
        referenceDate: Date = .now,
        calendar: Calendar = .current
    ) -> ModelContainer {
        let schema = Schema([
            User.self,
            Theme.self,
            Exam.self,
            StudySession.self
        ])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)

        do {
            let container = try ModelContainer(for: schema, configurations: [configuration])
            let context = container.mainContext

            let userRepository = UserRepository(context: context)
            let themeRepository = ThemeRepository(context: context)

            // 1. Perfil do estudante
            try userRepository.create(
                name: "André",
                studyDayCount: 5,
                availableMinutesPerDay: 120
            )

            let today = calendar.startOfDay(for: referenceDate)
            func daysFromNow(_ days: Int) -> Date {
                calendar.date(byAdding: .day, value: days, to: today) ?? today
            }
            func monthsFromNow(_ months: Int, plusDays days: Int = 0) -> Date {
                let monthShifted = calendar.date(byAdding: .month, value: months, to: today) ?? today
                return calendar.date(byAdding: .day, value: days, to: monthShifted) ?? monthShifted
            }

            // 2. Tema Cálculo com demandas hoje (Prova + Atividade + Lembrete concluído)
            let calculo = try Theme(
                title: "Cálculo",
                helpLevel: 4,
                colorKey: "LightTerracota",
                exams: [
                    Exam(
                        title: "Prova Cálculo I",
                        date: today,
                        category: .exam,
                        repeatOption: .once
                    ),
                    Exam(
                        title: "Atividade pré-prova",
                        date: today,
                        category: .activity,
                        repeatOption: .once
                    ),
                    Exam(
                        title: "Revisar limites e derivadas",
                        date: today,
                        category: .reminder,
                        repeatOption: .weekly,
                        isCompleted: true
                    )
                ],
                isPriority: true,
                syncWithCalendar: false
            )
            try themeRepository.add(calculo)
            try themeRepository.addStudySession(to: calculo, duration: 50 * 60, source: .manual)

            // 3. Tema Sistemas operacionais com demandas hoje e amanhã
            let sistemas = try Theme(
                title: "Sistemas operacionais",
                helpLevel: 3,
                colorKey: "LightYellow",
                exams: [
                    Exam(
                        title: "Atividade sistemas",
                        date: today,
                        category: .activity,
                        repeatOption: .once
                    ),
                    Exam(
                        title: "Laboratório de processos",
                        date: daysFromNow(1),
                        category: .activity,
                        repeatOption: .once
                    )
                ],
                isPriority: false,
                syncWithCalendar: false
            )
            try themeRepository.add(sistemas)

            // 4. Tema Estrutura de Dados com lembrete hoje e prova no próximo mês
            let estruturaDados = try Theme(
                title: "Estrutura de Dados",
                helpLevel: 5,
                colorKey: "LightCyan",
                exams: [
                    Exam(
                        title: "Lembrete entrega parcial",
                        date: today,
                        category: .reminder,
                        repeatOption: .once
                    ),
                    Exam(
                        title: "Projeto de Árvores",
                        date: monthsFromNow(1, plusDays: 4),
                        category: .exam,
                        repeatOption: .once
                    )
                ],
                isPriority: true,
                syncWithCalendar: false
            )
            try themeRepository.add(estruturaDados)

            // 5. Tema Física sem demandas (valida que temas com exams vazio aparecem no Picker da sheet sem quebrar a lista)
            let fisica = try Theme(
                title: "Física",
                helpLevel: 2,
                colorKey: "LightGreen",
                exams: [],
                isPriority: false,
                syncWithCalendar: false
            )
            try themeRepository.add(fisica)

            return container
        } catch {
            fatalError("Falha ao criar o container mock de Demandas: \(error)")
        }
    }
}

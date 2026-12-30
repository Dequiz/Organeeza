//
//  Exam.swift
//  Organeeza
//
//  Created by Pedro Canute on 27/11/26.
//

import SwiftData
import Foundation

/// Categoria associada a uma demanda ou avaliação.
enum DemandCategory: String, CaseIterable, Identifiable, Codable, Sendable {
    case activity = "Atividade"
    case exam = "Prova"
    case reminder = "Lembrete"

    /// Ordem de exibição ao agrupar demandas por categoria.
    static let groupingOrder: [DemandCategory] = [.exam, .activity, .reminder]

    var id: String { rawValue }
    var title: String { rawValue }

    var systemImage: String {
        switch self {
        case .activity: "paperclip"
        case .exam: "tag.fill"
        case .reminder: "bell.fill"
        }
    }
}

/// Frequência de repetição configurada para uma demanda.
enum DemandRepeatOption: String, CaseIterable, Identifiable, Codable, Sendable {
    case once = "Uma vez"
    case daily = "Diariamente"
    case weekly = "Semanalmente"
    case monthly = "Mensalmente"

    var id: String { rawValue }
    var title: String { rawValue }
}

/// Uma avaliação ou demanda prevista para um tema de estudo.
///
/// Um ``Theme`` pode reunir várias avaliações e demandas, como a P1, atividades e lembretes
/// de Matemática Discreta.
///
/// No formulário, crie `Exam(title: "P1", date: examDate)` e associe a avaliação ao tema. O planejamento
/// consulta essas datas para determinar a urgência.
@Model
final class Exam {
    var id: UUID = UUID()
    var title: String
    var date: Date
    var categoryKey: String = DemandCategory.activity.rawValue
    var repeatKey: String = DemandRepeatOption.once.rawValue
    var isCompleted: Bool = false

    var category: DemandCategory {
        get { DemandCategory(rawValue: categoryKey) ?? .activity }
        set { categoryKey = newValue.rawValue }
    }

    var repeatOption: DemandRepeatOption {
        get { DemandRepeatOption(rawValue: repeatKey) ?? .once }
        set { repeatKey = newValue.rawValue }
    }

    /// Cria uma avaliação ou demanda com nome, data e metadados opcionais.
    init(
        id: UUID = UUID(),
        title: String,
        date: Date,
        category: DemandCategory = .activity,
        repeatOption: DemandRepeatOption = .once,
        isCompleted: Bool = false
    ) {
        self.id = id
        self.title = title
        self.date = date
        self.categoryKey = category.rawValue
        self.repeatKey = repeatOption.rawValue
        self.isCompleted = isCompleted
    }
}

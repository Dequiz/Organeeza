//
//  FormExamsCard.swift
//  Organeeza
//
//  Created by Agatha Barbosa Marinho dos Santos on 02/12/26.
//


import SwiftUI
import SwiftData

/// Parte do formulário de tema que permite cadastrar, editar e remover avaliações com nome e data.
///
/// Use `FormExamsCard(formViewModel: formViewModel)` dentro dos campos do tema. Compartilhe o rascunho
/// do formulário para que as alterações sejam gravadas ao salvar.
struct FormExamsCard: View {
    let formViewModel: ThemeFormViewModel
    @Environment(\.formStyle) private var formStyle
    @ScaledMetric(relativeTo: .body) private var dateFieldWidth = 100.0

    @State private var examToRemove: Exam?
    @FocusState private var examFieldIsFocused : Bool

    static let shortDate = Date.VerbatimFormatStyle(
        format: "\(day: .twoDigits)/\(month: .twoDigits)/\(year: .twoDigits)",
        locale: Locale(identifier: "pt_BR"),
        timeZone: .autoupdatingCurrent,
        calendar: Calendar(identifier: .gregorian)
    )

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Toggle
            Toggle("Possui avaliações ou demandas", isOn: Binding(
                get: { formViewModel.includesExams },
                set: { formViewModel.setIncludesExams($0) }
            ))
                .font(.callout.weight(.semibold))
                .foregroundStyle(Color("LabelColor"))
                .tint(Color("ToggleActiveColor"))

            // Lista (só aparece com o toggle ligado)
            if formViewModel.includesExams {
                ForEach(formViewModel.examsList) { exam in
                    @Bindable var row = exam

                    HStack {
                        Button {
                            examToRemove = exam
                        } label: {
                            Image(systemName: "minus")
                                .foregroundStyle(.white)
                                .font(.footnote)
                                .fontWeight(.semibold)

                                .frame(width: 22, height: 22)
                                .background(Color("ToggleActiveColor"), in: Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Remover avaliação")
                        .accessibilityValue(row.title)

                        TextField(
                            "",
                            text: $row.title,
                            prompt: Text("Insira o nome")
                                .foregroundStyle(Color("InsertAvaliationPlaceholder"))
                                .font(.callout)
                                .fontWeight(.medium)
                        )
                        .focused($examFieldIsFocused)
                        .onChange(of: examFieldIsFocused, {
                            formViewModel.sortExams()
                        })
                        .foregroundStyle(Color("AvaliationTextColor"))
                        .font(.callout)
                        .fontWeight(.semibold)
                        
                        
                        let today = Calendar.current.startOfDay(for: .now)
                        if row.date < today {
                            VStack(alignment: .trailing) {
                                Text(row.date.formatted(Self.shortDate))
                                
                                Text("Expirou")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .font(.caption)
                        } else {
                            DatePicker("Data da avaliação", selection: $row.date, in: today..., displayedComponents: .date)
                                .datePickerStyle(.compact)
                                .labelsHidden()
                                .tint(Color("ToggleActiveColor"))
                                .frame(width: dateFieldWidth)
                                .overlay {
                                    // O toque passa pelo texto e chega ao seletor nativo.
                                    Text(row.date.formatted(Self.shortDate))
                                        .monospacedDigit()
                                        .foregroundStyle(Color("LabelColor"))
                                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                                        .background(Color("DatePickerColor"))
                                        .background(formStyle.fieldColor)
                                        .background(Color("BackgroundColorView"))
                                        .accessibilityHidden(true)
                                        .allowsHitTesting(false)
                                }
                                .clipShape(Capsule())
                                .contentShape(Rectangle())
                        }
                        
                    }
                }

                // Adicionar nova avaliação
                Button {
                    formViewModel.addExam()
                } label: {
                    Label("Adicionar avaliação ou demanda", systemImage: "plus")
                        .font(.callout)
                        .fontWeight(.medium)
                }
                .tint(Color("ButtonColor"))
                .disabled(!formViewModel.canAddExam)
            }
        }
    
        .alert(item: $examToRemove) { exam in
            let name = exam.title.trimmingCharacters(in: .whitespacesAndNewlines)
            return Alert(
                title: Text(name.isEmpty ? "Remover esta avaliação?" : "Remover “\(name)”?"),
                message: Text("A remoção será aplicada ao salvar o tema."),
                primaryButton: .destructive(Text("Remover")) { formViewModel.removeExam(exam) },
                secondaryButton: .cancel(Text("Cancelar"))
            )
        }
        .environment(\.locale, Locale(identifier: "pt_BR"))
        .padding(.horizontal, 16)
        .padding(.vertical, formViewModel.includesExams ? 16 : 0)
        .frame(minHeight: 40)
        .background(formStyle.fieldColor)
        .clipShape(.rect(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(formStyle.borderColor, lineWidth: 1)
                .allowsHitTesting(false)
        )
        .animation(.default, value: formViewModel.includesExams)
    }
}

#Preview("Avaliação expirada e avaliação de hoje") {
    let container = try! ModelContainer(for: Theme.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    let today = Calendar.current.startOfDay(for: .now)
    let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: today)!
    let theme = try! Theme(title: "Cálculo", helpLevel: 3, colorKey: "LightGreen", exams: [
        Exam(title: "Prova 1", date: yesterday),
        Exam(title: "Prova 2", date: today)
    ])
    let form = ThemeFormViewModel(repository: ThemeRepository(context: container.mainContext), theme: theme)

    return FormExamsCard(formViewModel: form)
        .padding()
        .background(Color("BackgroundColorView"))
        .modelContainer(container)
}

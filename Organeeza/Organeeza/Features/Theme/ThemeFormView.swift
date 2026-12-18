//
//  ThemeFormView.swift
//  Organeeza
//
//  Created by Agatha Barbosa Marinho dos Santos on 28/11/26.
//

import SwiftUI
import SwiftData
import UIKit

/// Formulário de criação ou edição de um tema.
///
/// O coordenador apresenta `ThemeFormView(formViewModel: model)` em uma sheet. Crie a view model com o
/// tema existente para editar ou apenas com o repositório para cadastrar.
struct ThemeFormView: View {
    @State var formViewModel: ThemeFormViewModel
    @State var showConfirmationCalendarAlert = false
    @State private var showCalendarSettingsAlert = false

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    @State private var confirmsThemeDeletion = false
    @State private var errorTitle = ""
    @State private var showsError = false
    @State private var errorMessage = ""

    // MARK: - Tela

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    ThemeFormFields(formViewModel: formViewModel)
                   
                    if let title = formViewModel.savedTitle {
                        Button(role: .destructive) {
                            confirmsThemeDeletion = true
                        } label: {
                            Label("Excluir tema", systemImage: "trash")
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.bordered)
                        .tint(Color("ToggleActiveColor"))
                        .alert("Excluir “\(title)”?", isPresented: $confirmsThemeDeletion) {
                            Button("Cancelar", role: .cancel) {}
                            Button("Excluir tema", role: .destructive) {
                                do {
                                    try formViewModel.delete()
                                    dismiss()
                                } catch {
                                    errorTitle = "Não foi possível excluir o tema"
                                    errorMessage = "Tente excluir o tema novamente."
                                    showsError = true
                                }
                            }
                        } message: {
                            Text("As avaliações e o histórico de estudo deste tema também serão excluídos. Essa ação é permanente.")
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 16)
            }
            .background(Color("BackgroundColorSheet"))
            .navigationTitle(formViewModel.isEditing ? "Editar tema" : "Inserir tema")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                // Fechar (X em vidro)
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) {
                        dismiss()
                    }
                    .tint(.primary)
                }
                
                // Salvar (check em vidro preenchido)
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salvar", systemImage: "checkmark") {
                        Task {
                            do {
                                try await formViewModel.save()
                                dismiss()
                            } catch {
                                errorMessage = (error as? LocalizedError)?.errorDescription
                                    ?? "Tente salvar o tema novamente."
                                errorTitle = "Não foi possível salvar o tema"
                                showsError = true
                            }
                        }
                    }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.glassProminent)
                    .tint(Color("ButtonColor"))
                }
            }
        }
        .onChange(of: formViewModel.includesExams) { _, isEnabled in
            if isEnabled {
                showConfirmationCalendarAlert = true
            } else {
                formViewModel.willSaveInCalendar = false
            }
        }
        .overlay {
            if showConfirmationCalendarAlert {
                ZStack {
                    Color.black.opacity(0.28)
                        .ignoresSafeArea()

                    VStack(alignment: .leading, spacing: 20) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Adicionar ao calendário?")
                                .font(.headline)
                                .foregroundStyle(.primary)

                            Text("As datas das avaliações e demandas deste tema serão adicionadas ao seu Calendário.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.leading)
                        }
                        .padding(.horizontal, 8)
                        .padding(.top, 8)

                        HStack(spacing: 12) {
                            Button {
                                formViewModel.willSaveInCalendar = false
                                showConfirmationCalendarAlert = false
                            } label: {
                                Text("Cancelar")
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(.primary)
                                    .frame(maxWidth: .infinity, minHeight: 36)
                            }
                            .buttonStyle(.bordered)
                            .buttonBorderShape(.capsule)
                            .tint(.primary)

                            Button {
                                showConfirmationCalendarAlert = false
                                if CalendarManager.isPermissionDenied {
                                    formViewModel.willSaveInCalendar = true
                                    showCalendarSettingsAlert = true
                                } else {
                                    Task {
                                        let granted = await CalendarManager().requestAccess()
                                        formViewModel.willSaveInCalendar = granted
                                    }
                                }
                            } label: {
                                Text("Confirmar")
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(Color("TitleCard"))
                                    .frame(maxWidth: .infinity, minHeight: 36)
                            }
                            .buttonStyle(.glassProminent)
                            .buttonBorderShape(.capsule)
                            .tint(Color("MyRhythmVCardBackground"))
                        }
                    }
                    .padding(16)
                    .frame(maxWidth: 300)
                    .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 34, style: .continuous))
                    .shadow(color: .black.opacity(0.18), radius: 24, y: 12)
                    .padding(.horizontal, 32)
                }
                .transition(.opacity.combined(with: .scale(scale: 0.94)))
            }
        }
        .animation(.spring(response: 0.28, dampingFraction: 0.88), value: showConfirmationCalendarAlert)
        .alert(errorTitle, isPresented: $showsError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage)
        }
        .alert("Acesso ao Calendário desativado", isPresented: $showCalendarSettingsAlert) {
            Button("Agora não", role: .cancel) {
                formViewModel.willSaveInCalendar = false
            }
            Button("Abrir Ajustes") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    openURL(url)
                }
            }
        } message: {
            Text("Para adicionar avaliações ao seu Calendário, ative a permissão em Ajustes > Organeeza > Calendários.")
        }
    }
}

/// Campos usados no cadastro e na edição do tema selecionado.
///
/// Dentro de `ThemeFormView`, use `ThemeFormFields(formViewModel: formViewModel)`. Os campos escrevem no
/// mesmo rascunho que a tela valida ao salvar.
struct ThemeFormFields: View {
    @Bindable var formViewModel: ThemeFormViewModel
    @Environment(\.formStyle) private var formStyle

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .trailing, spacing: 4) {
                FormTextField(
                    label: "Nome do tema",
                    placeholder: "Insira o nome do seu tema",
                    text: $formViewModel.title
                )
                Text("\(formViewModel.titleCharacterCount)/\(Theme.maxTitleLength) caracteres")
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(formViewModel.titleCharacterCount > Theme.maxTitleLength ? Color.red : .secondary)
            }

            FormExamsCard(formViewModel: formViewModel)
            VStack(alignment: .leading, spacing: 4) {
                Toggle("Priorizar este tema", isOn: $formViewModel.isPriority)
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(Color("LabelColor"))
                    .tint(Color("ToggleActiveColor"))
                    .padding(.horizontal, 16)
                    .frame(minHeight: 40)
                    .background(formStyle.fieldColor, in: .rect(cornerRadius: 20))
                    .overlay {
                        RoundedRectangle(cornerRadius: 20)
                            .strokeBorder(formStyle.borderColor)
                            .allowsHitTesting(false)
                    }
                Text("O tema pode aparecer mais acima na lista de prioridades.")
                    .font(.caption)
                    .foregroundStyle(Color("InputSubtitle"))
            }

            // Dificuldade
            VStack(alignment: .leading, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Dificuldade")
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(Color("LabelColor"))
                    Text("Informe a dificuldade que acredita ter nesse tema")
                        .font(.caption)
                        .foregroundStyle(Color("InputSubtitle"))
                }

                DifficultyPicker(selection: Binding(
                    get: { formViewModel.helpLevel },
                    set: { formViewModel.helpLevel = $0 ?? 1 }
                ))
            }

            // Cor
            VStack(alignment: .leading, spacing: 8) {
                Text("Cor do tema")
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(Color("LabelColor"))

                ThemeColorPicker(selection: $formViewModel.colorKey)
            }
        }
    }
}

#Preview {
    let container = try! ModelContainer(for: Theme.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    let repository = ThemeRepository(context: container.mainContext)
    return ThemeFormView(formViewModel: ThemeFormViewModel(repository: repository))
}

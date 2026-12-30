//
//  DemandFormSheet.swift
//  Organeeza
//
//  Created by Andre on 26/12/26.
//

import SwiftUI
import SwiftData

/// Formulário modal de criação de uma nova demanda vinculada a um tema existente.
struct DemandFormSheet: View {
    @State var formViewModel: DemandFormViewModel
    @Query(sort: \Theme.title) private var themes: [Theme]

    @Environment(\.dismiss) private var dismiss

    @State private var showsError = false
    @State private var errorMessage = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                DemandFormFields(
                    formViewModel: formViewModel,
                    themes: themes
                )
                .padding(.horizontal, 24)
                .padding(.vertical, 16)
                .environment(\.formStyle, .sheet)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color("BackgroundColorSheet"))
            .navigationTitle("Inserir demanda")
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
                                try await formViewModel.save(in: themes)
                                dismiss()
                            } catch {
                                errorMessage = (error as? LocalizedError)?.errorDescription
                                    ?? "Tente salvar a demanda novamente."
                                showsError = true
                            }
                        }
                    }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.glassProminent)
                    .tint(Color("ButtonColor"))
                }
            }
            .onAppear {
                formViewModel.ensureDefaultThemeSelection(from: themes)
            }
            .onChange(of: themes) { _, updatedThemes in
                formViewModel.ensureDefaultThemeSelection(from: updatedThemes)
            }
            .alert("Não foi possível salvar a demanda", isPresented: $showsError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
        }
    }
}

private struct DemandFormFields: View {
    @Bindable var formViewModel: DemandFormViewModel
    let themes: [Theme]

    @Environment(\.formStyle) private var formStyle
    @ScaledMetric(relativeTo: .body) private var dateFieldWidth = 100.0

    private var selectedThemeTitle: String {
        if let id = formViewModel.selectedThemeID,
           let theme = themes.first(where: { $0.id == id }) {
            return theme.title
        }
        return themes.first?.title ?? "Selecione"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Nome da demanda
            FormTextField(
                label: "Nome da demanda",
                placeholder: "Insira o nome da sua demanda",
                text: $formViewModel.title
            )

            // Tema (Picker menu com todos os temas criados)
            HStack {
                Text("Tema")
                    .font(.callout)
                    .foregroundStyle(Color("LabelColor"))

                Spacer()

                if themes.isEmpty {
                    Text("Nenhum tema criado")
                        .font(.callout)
                        .foregroundStyle(Color("PlaceholderColor"))
                } else {
                    Menu {
                        Picker("Tema", selection: $formViewModel.selectedThemeID) {
                            ForEach(themes) { theme in
                                Text(theme.title)
                                    .tag(Optional(theme.id))
                            }
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Text(selectedThemeTitle)
                                .font(.callout)
                                .lineLimit(1)
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.footnote)
                        }
                        .foregroundStyle(Color("PlaceholderColor"))
                    }
                }
            }
            .padding(.horizontal, 16)
            .frame(height: 44)
            .background(formStyle.fieldColor, in: .capsule)
            .overlay {
                Capsule()
                    .strokeBorder(formStyle.borderColor, lineWidth: 1)
                    .allowsHitTesting(false)
            }

            // Data e Repetir
            VStack(spacing: 0) {
                HStack {
                    Text("Data")
                        .font(.callout)
                        .foregroundStyle(Color("LabelColor"))

                    Spacer()

                    let today = Calendar.current.startOfDay(for: .now)
                    DatePicker(
                        "Data da demanda",
                        selection: $formViewModel.date,
                        in: today...,
                        displayedComponents: .date
                    )
                    .datePickerStyle(.compact)
                    .labelsHidden()
                    .tint(Color("ToggleActiveColor"))
                    .frame(width: dateFieldWidth, height: 34)
                    .overlay {
                        Text(formViewModel.date.formatted(FormExamsCard.shortDate))
                            .font(.callout)
                            .monospacedDigit()
                            .foregroundStyle(Color("LabelColor"))
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(Color("DatePickerColor"))
                            .background(formStyle.fieldColor)
                            .background(Color("BackgroundColorSheet"))
                            .accessibilityHidden(true)
                            .allowsHitTesting(false)
                    }
                    .clipShape(.capsule)
                    .contentShape(.rect)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)

                Divider()
                    .overlay(formStyle.borderColor)
                    .padding(.horizontal, 16)

                HStack {
                    Text("Repetir")
                        .font(.callout)
                        .foregroundStyle(Color("PlaceholderColor"))

                    Spacer()

                    Menu {
                        Picker("Repetir", selection: $formViewModel.repeatOption) {
                            ForEach(DemandRepeatOption.allCases) { option in
                                Text(option.title)
                                    .tag(option)
                            }
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Text(formViewModel.repeatOption.title)
                                .font(.callout)
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.footnote)
                        }
                        .foregroundStyle(Color("PlaceholderColor"))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .environment(\.locale, Locale(identifier: "pt_BR"))
            .background(formStyle.fieldColor, in: .rect(cornerRadius: 20))
            .overlay {
                RoundedRectangle(cornerRadius: 20)
                    .strokeBorder(formStyle.borderColor, lineWidth: 1)
                    .allowsHitTesting(false)
            }

            // Categoria
            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Categoria")
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(Color("LabelColor"))

                    Text("Informe a categoria da sua demanda.")
                        .font(.caption)
                        .foregroundStyle(Color("InputSubtitle"))
                }

                VStack(spacing: 0) {
                    ForEach(Array(DemandCategory.allCases.enumerated()), id: \.element.id) { index, category in
                        Button {
                            formViewModel.selectedCategory = category
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: category.systemImage)
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(Color("LabelColor"))
                                    .frame(width: 22)

                                Text(category.title)
                                    .font(.callout)
                                    .foregroundStyle(Color("LabelColor"))

                                Spacer()

                                let isSelected = formViewModel.selectedCategory == category
                                Circle()
                                    .fill(isSelected ? Color("ButtonColor") : Color("BackgroundColorView"))
                                    .frame(width: 24, height: 24)
                                    .overlay {
                                        if isSelected {
                                            Image(systemName: "checkmark")
                                                .font(.system(size: 11, weight: .bold))
                                                .foregroundStyle(Color("ButtonTextColor"))
                                        } else {
                                            Circle()
                                                .strokeBorder(formStyle.borderColor, lineWidth: 1)
                                        }
                                    }
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 14)
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)

                        if index < DemandCategory.allCases.count - 1 {
                            Divider()
                                .overlay(formStyle.borderColor)
                                .padding(.horizontal, 16)
                        }
                    }
                }
                .background(formStyle.fieldColor, in: .rect(cornerRadius: 20))
                .overlay {
                    RoundedRectangle(cornerRadius: 20)
                        .strokeBorder(formStyle.borderColor, lineWidth: 1)
                        .allowsHitTesting(false)
                }
            }
        }
    }
}

#Preview {
    let container = DemandsPreviewMock.makeContainer()
    let repository = ThemeRepository(context: container.mainContext)

    return Text("Demandas")
        .sheet(isPresented: .constant(true)) {
            DemandFormSheet(formViewModel: DemandFormViewModel(repository: repository))
        }
        .modelContainer(container)
}

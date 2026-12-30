//
//  DemandCard.swift
//  Organeeza
//
//  Created by Andre on 26/12/26.
//

import SwiftUI

struct DemandCard: View {
    var demandName: String = ""
    var demandTheme: String = ""
    var colorKey: String = ""
    var isCompleted: Bool = false
    var onToggleComplete: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 14) {
            Button {
                onToggleComplete?()
            } label: {
                Circle()
                    .fill(isCompleted ? Color("ButtonColor") : Color("BackgroundColorView"))
                    .frame(width: 26, height: 26)
                    .overlay {
                        if isCompleted {
                            Image(systemName: "checkmark")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(Color("ButtonTextColor"))
                        } else {
                            Circle()
                                .strokeBorder(Color("TextFieldBorderColorView"), lineWidth: 1)
                        }
                    }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isCompleted ? "Marcar \(demandName) como pendente" : "Concluir \(demandName)")

            VStack(alignment: .leading, spacing: 4) {
                Text(demandName)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color("LabelColor"))
                    .strikethrough(isCompleted, color: Color("ViewSubtitleColor"))
                    .lineLimit(1)

                HStack(spacing: 6) {
                    Circle()
                        .fill(colorKey.isEmpty ? Color("ButtonColor") : Color(colorKey))
                        .frame(width: 11, height: 11)

                    Text(demandTheme)
                        .font(.system(size: 14))
                        .foregroundStyle(Color("ViewSubtitleColor"))
                        .lineLimit(1)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color("TextFieldColorView"), in: .rect(cornerRadius: 22))
        .overlay {
            RoundedRectangle(cornerRadius: 22)
                .strokeBorder(Color("ManualInsertButtonBorderColor"), lineWidth: 1)
        }
    }
}

#Preview {
    VStack(spacing: 12) {
        DemandCard(
            demandName: "Prova Cálculo I",
            demandTheme: "Cálculo",
            colorKey: "LightTerracota"
        )

        DemandCard(
            demandName: "Atividade pré-prova",
            demandTheme: "Cálculo",
            colorKey: "LightTerracota"
        )

        DemandCard(
            demandName: "Atividade sistemas",
            demandTheme: "Sistemas operacionais",
            colorKey: "LightYellow"
        )
    }
    .padding(.horizontal, 24)
    .padding(.vertical, 32)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color("BackgroundColorView"))
}

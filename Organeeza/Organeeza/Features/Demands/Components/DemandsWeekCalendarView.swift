//
//  DemandsWeekCalendarView.swift
//  Organeeza
//
//  Created by Andre on 26/12/26.
//

import SwiftUI

/// Barra semanal de Segunda a Domingo com setas para avançar ou retroceder semanas.
struct DemandsWeekCalendarView: View {
    let days: [Date]
    let weekdayTitle: (Date) -> String
    let dayNumberTitle: (Date) -> String
    let isSelected: (Date) -> Bool
    let onSelectDay: (Date) -> Void
    let onPreviousWeek: () -> Void
    let onNextWeek: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            Button(action: onPreviousWeek) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color("ViewSubtitleColor"))
                    .frame(width: 20, height: 44)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Semana anterior")

            HStack(spacing: 4) {
                ForEach(days, id: \.self) { day in
                    let selected = isSelected(day)

                    Button {
                        withAnimation(.snappy(duration: 0.2)) {
                            onSelectDay(day)
                        }
                    } label: {
                        VStack(spacing: 4) {
                            Text(weekdayTitle(day))
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(
                                    selected
                                        ? Color("ButtonColor").opacity(0.75)
                                        : Color("ViewSubtitleColor")
                                )

                            Text(dayNumberTitle(day))
                                .font(.system(size: 15, weight: .bold))
                                .monospacedDigit()
                                .foregroundStyle(
                                    selected
                                        ? Color("ButtonColor")
                                        : Color("LabelColor")
                                )
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background {
                            if selected {
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color("TextFieldColorView"))
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 12)
                                            .strokeBorder(Color("ManualInsertButtonBorderColor"), lineWidth: 1)
                                    }
                            }
                        }
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                }
            }

            Button(action: onNextWeek) {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color("ViewSubtitleColor"))
                    .frame(width: 20, height: 44)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Próxima semana")
        }
    }
}

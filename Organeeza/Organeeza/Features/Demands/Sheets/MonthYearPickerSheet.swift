//
//  MonthYearPickerSheet.swift
//  Organeeza
//
//  Created by Andre on 29/12/26.
//

import SwiftUI

/// Seletor modal com duas roletas independentes: Mês (Janeiro a Dezembro) e Ano (ano atual + 10 anos).
struct MonthYearPickerSheet: View {
    let months: [(number: Int, name: String)]
    let years: [Int]
    let initialMonth: MonthYear
    let onConfirm: (MonthYear) -> Void

    @State private var selectedMonthNumber: Int
    @State private var selectedYear: Int

    @Environment(\.dismiss) private var dismiss

    init(
        months: [(number: Int, name: String)] = MonthYear.allMonths,
        years: [Int],
        initialMonth: MonthYear,
        onConfirm: @escaping (MonthYear) -> Void
    ) {
        self.months = months
        self.years = years
        self.initialMonth = initialMonth
        self.onConfirm = onConfirm
        self._selectedMonthNumber = State(initialValue: initialMonth.month)
        self._selectedYear = State(initialValue: initialMonth.year)
    }

    var body: some View {
        NavigationStack {
            HStack(spacing: 0) {
                Picker("Mês", selection: $selectedMonthNumber) {
                    ForEach(months, id: \.number) { month in
                        Text(month.name)
                            .foregroundStyle(Color("LabelColor"))
                            .tag(month.number)
                    }
                }
                .pickerStyle(.wheel)

                Picker("Ano", selection: $selectedYear) {
                    ForEach(years, id: \.self) { year in
                        Text(verbatim: "\(year)")
                            .foregroundStyle(Color("LabelColor"))
                            .tag(year)
                    }
                }
                .pickerStyle(.wheel)
            }
            .padding(.horizontal, 16)
            .navigationTitle("Mês e ano")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) {
                        dismiss()
                    }
                    .tint(.primary)
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm) {
                        onConfirm(MonthYear(year: selectedYear, month: selectedMonthNumber))
                        dismiss()
                    }
                    .tint(Color("ButtonColor"))
                }
            }
        }
        .presentationDetents([.height(280)])
        .presentationBackground(Color("BackgroundColorView"))
    }
}

#Preview {
    Text("Demandas")
        .sheet(isPresented: .constant(true)) {
            MonthYearPickerSheet(
                years: Array(2026...2036),
                initialMonth: MonthYear(year: 2026, month: 12)
            ) { _ in }
        }
}

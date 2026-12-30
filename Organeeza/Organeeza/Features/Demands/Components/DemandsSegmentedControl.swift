//
//  DemandsSegmentedControl.swift
//  Organeeza
//
//  Created by Andre on 26/12/26.
//

import SwiftUI

/// Seletor em cápsula para alternar entre demandas "A fazer" e "Concluídas".
struct DemandsSegmentedControl: View {
    @Binding var selection: DemandStatusTab
    @Namespace private var animationNamespace

    var body: some View {
        HStack(spacing: 0) {
            ForEach(DemandStatusTab.allCases) { tab in
                let isSelected = selection == tab

                Button {
                    withAnimation(.snappy(duration: 0.22)) {
                        selection = tab
                    }
                } label: {
                    Text(tab.rawValue)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color("LabelColor"))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background {
                            if isSelected {
                                Capsule()
                                    .fill(Color("SegmentedControlActiveColor"))
                                    .shadow(color: .black.opacity(0.05), radius: 2, y: 1)
                                    .matchedGeometryEffect(id: "activeSegment", in: animationNamespace)
                            }
                        }
                        .contentShape(.capsule)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(3)
        .background(Color("SegmentedControlInactiveColor"), in: .capsule)
    }
}

//
//  liveTimerLiveActivity.swift
//  liveTimer
//
//  Created by Pedro Canute on 08/12/26.
//

import ActivityKit
import WidgetKit
import SwiftUI

/// Componente da Live Activity que desenha o relógio em execução, pausado ou além da meta.
///
/// Nas apresentações da extensão, use
/// `TimerReadout(phase: context.state.phase, isStale: context.isStale)`. O sinal de excedente acompanha
/// a fase recebida.
private struct TimerReadout: View {
    let phase: StudyTimerAttributes.Phase
    let isStale: Bool

    var body: some View {
        switch phase {
        case let .running(_, endsAt):
            let isOvertime = isStale || Date.now.timeIntervalSince(endsAt) >= 1
            let timer = Text(endsAt, style: .timer)
            if isOvertime {
                Text("+\(timer)").monospacedDigit()
            } else {
                timer.monospacedDigit()
            }

        case let .paused(balance):
            let seconds = balance.rounded(.up)
            let duration = Duration.seconds(abs(seconds)).formatted(
                .time(pattern: abs(seconds) >= 3600 ? .hourMinuteSecond : .minuteSecond)
            )
            Text((seconds < 0 ? "+" : "") + duration)
                .monospacedDigit()
        }
    }
}

/// Logo do Organeeza para a Dynamic Island. A imagem fica no catálogo de assets da extensão.
private struct LogoIcon: View {
    var height: CGFloat = 14

    var body: some View {
        Image("LogoOrganeeza")
            .resizable()
            .scaledToFit()
            .frame(height: height)
    }
}

/// Configuração da Live Activity que apresenta o cronômetro do tema na tela bloqueada e na Dynamic
/// Island.
///
/// Registre `liveTimerLiveActivity()` no bundle da extensão. O WidgetKit associa a configuração às
/// atividades criadas com `StudyTimerAttributes`.
struct liveTimerLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: StudyTimerAttributes.self) { context in
            // Lock screen/banner UI goes here
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 5) {
                    Label("Organeeza", systemImage: "timer")
                        .font(.caption.weight(.semibold))

                    Text(context.state.themeTitle)
                        .font(.headline)
                        .lineLimit(2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .trailing, spacing: 5) {
                    Text("Cronômetro")
                        .font(.caption)

                    TimerReadout(phase: context.state.phase, isStale: context.isStale)
                        .font(.title2.weight(.semibold))
                        .multilineTextAlignment(.trailing)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .frame(width: 115, alignment: .trailing)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .activityBackgroundTint(context.state.colorKey.map { Color($0) })
            .activitySystemActionForegroundColor(Color.black)

        } dynamicIsland: { context in
            DynamicIsland {
                // Expanded UI goes here.  Compose the expanded UI through
                // various regions, like leading/trailing/center/bottom
                DynamicIslandExpandedRegion(.leading) {
                    LogoIcon(height: 28)
                        .frame(height: 36)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    TimerReadout(phase: context.state.phase, isStale: context.isStale)
                        .font(.title2.weight(.semibold))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity, minHeight: 36, alignment: .trailing)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(context.state.themeTitle)
                        .font(.headline)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .center)
                }
            } compactLeading: {
                LogoIcon()
            } compactTrailing: {
                TimerReadout(phase: context.state.phase, isStale: context.isStale)
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .multilineTextAlignment(.trailing)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                    .frame(width: 60, alignment: .trailing)
            } minimal: {
                LogoIcon()
            }
            .keylineTint(Color.red)
        }
    }
}

#Preview(
    "Cronômetro de estudo",
    as: .content,
    using: StudyTimerAttributes(themeID: UUID())
) {
    liveTimerLiveActivity()
} contentStates: {
    StudyTimerAttributes.ContentState(
        themeTitle: "Cálculo",
        colorKey: "LightGreen",
        phase: .running(
            startedAt: .now,
            endsAt: .now.addingTimeInterval(18 * 60)
        )
    )

    StudyTimerAttributes.ContentState(
        themeTitle: "Cálculo",
        colorKey: "LightGreen",
        phase: .paused(remainingSeconds: 5 * 60)
    )
}

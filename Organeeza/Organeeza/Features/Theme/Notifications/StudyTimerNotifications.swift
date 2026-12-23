//
//  StudyTimerNotifications.swift
//  Organeeza
//
//  Created by Guilherme Alves de Souza on 23/12/26.
//

import UserNotifications

/// Avisa de 5 em 5 minutos que o cronômetro de um tema continua rodando.
///
/// O iOS não mostra notificações locais com o app aberto (não há `UNUserNotificationCenterDelegate`),
/// então o aviso só aparece quando a pessoa sai do app. Chame `sync(running:)` sempre que o conjunto de
/// cronômetros em andamento mudar.
@MainActor
enum StudyTimerNotifications {
    private static let prefix = "study-timer-"
    private static let interval: TimeInterval = 15 * 60
    private static var lastChange: Task<Void, Never>?

    /// Deixa agendado exatamente um aviso recorrente para cada tema em andamento.
    /// - Parameter running: títulos dos temas com cronômetro rodando, por id.
    static func sync(running: [UUID: String]) {
        let previous = lastChange
        lastChange = Task {
            await previous?.value
            await apply(running: running)
        }
    }

    private static func apply(running: [UUID: String]) async {
        let center = UNUserNotificationCenter.current()
        let wanted = Dictionary(uniqueKeysWithValues: running.map { (prefix + $0.key.uuidString, $0.value) })

        // Remove avisos de cronômetros pausados, reiniciados, salvos ou de temas excluídos.
        let pending = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(prefix) }
        let delivered = await center.deliveredNotifications().map(\.request.identifier).filter { $0.hasPrefix(prefix) }
        let stale = Set(pending + delivered).filter { wanted[$0] == nil }
        center.removePendingNotificationRequests(withIdentifiers: Array(stale))
        center.removeDeliveredNotifications(withIdentifiers: Array(stale))

        let missing = wanted.filter { !pending.contains($0.key) }
        guard !missing.isEmpty, await NotificationPermission.requestIfNeeded() else { return }

        for (id, title) in missing {
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = "Seu cronômetro de estudo continua ativo."
            content.sound = .default

            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: true)
            try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
        }
    }
}

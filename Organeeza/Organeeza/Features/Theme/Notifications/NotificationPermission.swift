//
//  NotificationPermission.swift
//  Organeeza
//
//  Created by Guilherme Alves de Souza on 23/12/26.
//

import UserNotifications

/// Pede a permissão de notificação usada pelo cronômetro de estudo.
enum NotificationPermission {
    /// Mostra o alerta do sistema apenas se a pessoa ainda não tiver respondido.
    /// Retorna `true` quando o app pode enviar notificações.
    @discardableResult
    static func requestIfNeeded() async -> Bool {
        let center = UNUserNotificationCenter.current()

        switch await center.notificationSettings().authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        case .notDetermined:
            return (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        case .denied:
            return false
        @unknown default:
            return false
        }
    }
}

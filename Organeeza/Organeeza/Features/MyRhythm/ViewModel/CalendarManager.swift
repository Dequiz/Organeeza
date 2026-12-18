//
//  CalendarManager.swift
//  Organeeza
//
//  Created by Andre on 18/12/26.
//

import EventKit
import Foundation

@Observable
class CalendarManager {
    private let eventStore = EKEventStore()

    static var isPermissionDenied: Bool {
        let status = EKEventStore.authorizationStatus(for: .event)
        return status == .denied || status == .restricted
    }

    func requestAccess() async -> Bool {
        (try? await eventStore.requestFullAccessToEvents()) ?? false
    }

    func adicionarEvento(titulo: String, inicio: Date) async throws {
        let autorizado = try await eventStore.requestFullAccessToEvents()
        guard autorizado else {
            throw NSError(domain: "CalendarError", code: 1, userInfo: [NSLocalizedDescriptionKey: "Permissão negada para acessar o calendário."])
        }

        let calendar = Calendar.current
        let inicioDoDia = calendar.startOfDay(for: inicio)
        guard let fimDoDia = calendar.date(byAdding: .day, value: 1, to: inicioDoDia) else { return }

        let predicate = eventStore.predicateForEvents(
            withStart: inicioDoDia,
            end: fimDoDia,
            calendars: eventStore.defaultCalendarForNewEvents.map { [$0] }
        )

        let eventosDoDia = eventStore.events(matching: predicate)
        let jaExiste = eventosDoDia.contains { evento in
            evento.title == titulo && calendar.isDate(evento.startDate, inSameDayAs: inicio)
        }

        guard !jaExiste else { return }

        let evento = EKEvent(eventStore: eventStore)
        evento.title = titulo
        evento.startDate = inicio
        evento.endDate = inicio
        evento.calendar = eventStore.defaultCalendarForNewEvents
        try eventStore.save(evento, span: .thisEvent)
    }
}

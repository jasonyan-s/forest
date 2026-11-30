import EventKit
import Foundation

/// Puts booked chats into the phone's own calendar. That is Apple Calendar, and it is also Google Calendar
/// (or Outlook) when that account is added to the phone, because iOS shows them all through one calendar store.
/// Forest asks only to add events: it never reads what is already in the calendar, so it cannot move or remove
/// an event later. Cancelling a chat in Forest leaves the calendar event for you to delete.
enum PhoneCalendar {
    /// Adds one event per chat. Returns a line to show under the list: where they went, or why they did not.
    @MainActor
    static func add(_ chats: [Chat], in store: ForestStore) async -> String {
        guard !chats.isEmpty else { return "" }
        let events = EKEventStore()
        do {
            guard try await events.requestWriteOnlyAccessToEvents() else {
                return "Not added to your phone's calendar. Allow Forest in Settings, under Calendars."
            }
        } catch {
            return "Not added to your phone's calendar."
        }
        guard let calendar = events.defaultCalendarForNewEvents else {
            return "Not added to your phone's calendar: it has no calendar to add to."
        }
        var added = 0
        for chat in chats {
            guard let person = store.person(chat.personID) else { continue }
            let event = EKEvent(eventStore: events)
            event.calendar = calendar
            event.title = "\(chat.kind) with \(person.name)"
            event.startDate = chat.date
            event.endDate = chat.date.addingTimeInterval(45 * 60)
            if !chat.place.isEmpty { event.location = chat.place }
            // What to open with, so the reminder itself carries it.
            if let opener = store.opener(for: person) { event.notes = opener.text }
            if (try? events.save(event, span: .thisEvent)) != nil { added += 1 }
        }
        if added == 0 { return "Not added to your phone's calendar." }
        return "Also in your phone's calendar (\(calendar.title))."
    }
}

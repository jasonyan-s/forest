import EventKit
import Foundation

/// Puts booked chats into the phone's own calendar, and moves them there when you reschedule. That is Apple Calendar,
/// and it is also Google Calendar (or Outlook) when that account is added to the phone, because iOS shows them all
/// through one calendar store.
///
/// Moving an event means finding it again, which iOS only allows with full access to the calendar. Forest asks for
/// that; it looks up only the events it made, by the id it kept. If you allow adding only, chats are still added,
/// and a rescheduled chat moves in Forest but has to be moved in the calendar by hand.
/// Cancelling a chat in Forest leaves the calendar event for you to delete.
enum PhoneCalendar {
    private enum Access { case full, addOnly, none }

    @MainActor
    private static func access(_ events: EKEventStore) async -> Access {
        if (try? await events.requestFullAccessToEvents()) == true { return .full }
        if (try? await events.requestWriteOnlyAccessToEvents()) == true { return .addOnly }
        return .none
    }

    /// Adds one event per chat. Returns a line to show under the list: where they went, or why they did not.
    @MainActor
    static func add(_ chats: [Chat], in store: ForestStore) async -> String {
        guard !chats.isEmpty else { return "" }
        let events = EKEventStore()
        guard await access(events) != .none else {
            return "Not added to your phone's calendar. Allow Forest in Settings, under Calendars."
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
            if (try? events.save(event, span: .thisEvent)) != nil {
                added += 1
                if let id = event.eventIdentifier { store.setEvent(id, for: chat.id) }
            }
        }
        if added == 0 { return "Not added to your phone's calendar." }
        return "Also in your phone's calendar (\(calendar.title))."
    }

    /// What happened to the calendar when a chat was rescheduled.
    enum Moved {
        /// The event in the phone's calendar moved too.
        case moved
        /// Forest never put this chat in the calendar, so there was nothing to move.
        case notInCalendar
        /// There is an event, but Forest could not reach it (access is add-only or off, or the event was deleted).
        case byHand
    }

    /// Moves a chat's calendar event to its new time, keeping its length.
    @MainActor
    static func move(_ chat: Chat, to date: Date) async -> Moved {
        guard let id = chat.eventID else { return .notInCalendar }
        let events = EKEventStore()
        guard await access(events) == .full, let event = events.event(withIdentifier: id) else { return .byHand }
        let length = max(event.endDate.timeIntervalSince(event.startDate), 15 * 60)
        event.startDate = date
        event.endDate = date.addingTimeInterval(length)
        return (try? events.save(event, span: .thisEvent)) != nil ? .moved : .byHand
    }
}

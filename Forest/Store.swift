import Foundation
import Observation

/// Everything the app knows, kept in one JSON file in Documents.
/// (The team's requirements list names SwiftData; this is the simplest thing that works for now.)
@Observable
final class ForestStore {
    var islands: [Island] = []
    var people: [Person] = []
    var chats: [Chat] = []

    private struct Snapshot: Codable {
        var islands: [Island]
        var people: [Person]
        var chats: [Chat]
    }

    @ObservationIgnored private let fileURL: URL

    init(fileName: String = "forest.json") {
        fileURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent(fileName)
        if let data = try? Data(contentsOf: fileURL), let snap = try? JSONDecoder().decode(Snapshot.self, from: data) {
            islands = snap.islands; people = snap.people; chats = snap.chats
        } else {
            reset()
        }
    }

    func save() {
        let snap = Snapshot(islands: islands, people: people, chats: chats)
        if let data = try? JSONEncoder().encode(snap) { try? data.write(to: fileURL, options: .atomic) }
    }

    func reset() {
        let sample = SampleData.make()
        islands = sample.islands; people = sample.people; chats = sample.chats
        save()
    }

    // MARK: Lookups

    func person(_ id: UUID) -> Person? { people.first { $0.id == id } }
    func island(_ id: UUID) -> Island? { islands.first { $0.id == id } }
    func people(on island: Island) -> [Person] { people.filter { $0.islandID == island.id } }

    func chats(with person: Person) -> [Chat] {
        chats.filter { $0.personID == person.id }.sorted { $0.date < $1.date }
    }

    func lastChat(with person: Person) -> Chat? {
        chats(with: person).last { $0.debriefed }
    }

    // MARK: Health model
    // A tree is healthy until one check-in cadence has passed since the last debriefed chat,
    // thirsty until two have passed, and withering after that. No chats yet means a sapling.

    func health(of person: Person, at now: Date = .now) -> Health {
        guard let last = lastChat(with: person) else { return .sapling }
        let days = now.timeIntervalSince(last.date) / 86_400
        let ratio = days / Double(max(person.cadenceDays, 1))
        if ratio <= 1 { return .healthy }
        return ratio <= 2 ? .thirsty : .withering
    }

    func weeksQuiet(_ person: Person, at now: Date = .now) -> Int {
        guard let last = lastChat(with: person) else { return 0 }
        return Int(now.timeIntervalSince(last.date) / (7 * 86_400))
    }

    /// People whose trees need water, quietest first.
    var needWater: [Person] {
        people.filter { health(of: $0).needsWater }.sorted { weeksQuiet($0) > weeksQuiet($1) }
    }

    /// Something concrete to open with: the oldest thing you said you'd do, else their newest leaf.
    func opener(for person: Person) -> (category: LeafCategory, text: String)? {
        for leaf in person.leaves.sorted(by: { $0.date > $1.date }) {
            if let todo = leaf.todos.first(where: { !$0.done }) { return (leaf.category, todo.text) }
        }
        guard let leaf = person.leaves.max(by: { $0.date < $1.date }) else { return nil }
        return (leaf.category, "Ask about \(leaf.topic.lowercased())")
    }

    var chatsToDebrief: [Chat] { chats.filter { !$0.debriefed && $0.date <= .now }.sorted { $0.date > $1.date } }
    var chatsComingUp: [Chat] { chats.filter { $0.date > .now }.sorted { $0.date < $1.date } }
    var chatsEarlier: [Chat] { chats.filter { $0.debriefed }.sorted { $0.date > $1.date } }

    // MARK: Changes

    func saveDebrief(for personID: UUID, chatID: UUID?, transcript: String, result: DebriefResult, closeness: Closeness, cadenceDays: Int) {
        guard let p = people.firstIndex(where: { $0.id == personID }) else { return }
        let hasLeaf = !result.advice.trimmingCharacters(in: .whitespaces).isEmpty
        if hasLeaf {
            people[p].leaves.append(Leaf(category: result.category, topic: result.topic, text: result.advice, date: .now, todos: result.nextSteps))
        }
        people[p].closeness = closeness
        people[p].cadenceDays = cadenceDays
        if let chatID, let c = chats.firstIndex(where: { $0.id == chatID }) {
            chats[c].debriefed = true
            chats[c].transcript = transcript
            chats[c].leafCount = hasLeaf ? 1 : 0
        } else {
            chats.append(Chat(personID: personID, date: .now, kind: "Chat", debriefed: true, transcript: transcript, leafCount: hasLeaf ? 1 : 0))
        }
        save()
    }

    func plant(_ person: Person, firstLeaf: Leaf?) {
        var person = person
        if let firstLeaf {
            person.leaves.append(firstLeaf)
            chats.append(Chat(personID: person.id, date: .now, kind: "Met", place: person.met, debriefed: true, leafCount: 1))
        }
        people.append(person)
        save()
    }

    func addIsland(named name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        islands.append(Island(name: trimmed))
        save()
    }

    func toggleTodo(_ todoID: UUID, leaf leafID: UUID, person personID: UUID) {
        guard let p = people.firstIndex(where: { $0.id == personID }),
              let l = people[p].leaves.firstIndex(where: { $0.id == leafID }),
              let t = people[p].leaves[l].todos.firstIndex(where: { $0.id == todoID }) else { return }
        people[p].leaves[l].todos[t].done.toggle()
        save()
    }

    func setBringUp(_ on: Bool, leaf leafID: UUID, person personID: UUID) {
        guard let p = people.firstIndex(where: { $0.id == personID }),
              let l = people[p].leaves.firstIndex(where: { $0.id == leafID }) else { return }
        people[p].leaves[l].bringUp = on
        save()
    }

    /// Puts a catch-up with each person on the in-app calendar, one a day from tomorrow at noon.
    @discardableResult
    func schedule(_ personIDs: [UUID]) -> [Chat] {
        let cal = Calendar.current
        var made: [Chat] = []
        for (offset, id) in personIDs.enumerated() {
            let day = cal.date(byAdding: .day, value: offset + 1, to: .now) ?? .now
            let date = cal.date(bySettingHour: 12, minute: 0, second: 0, of: day) ?? day
            made.append(Chat(personID: id, date: date, kind: "Coffee"))
        }
        chats.append(contentsOf: made)
        save()
        return made
    }
}

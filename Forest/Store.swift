import Foundation
import Observation

/// Everything the app knows, kept in one JSON file in Documents.
/// (The team's requirements list names SwiftData; this is the simplest thing that works for now.)
@Observable
final class ForestStore {
    var islands: [Island] = []
    var people: [Person] = []
    var chats: [Chat] = []
    /// People you put on this week's watering list yourself, whatever state their tree is in.
    var extraWater: Set<UUID> = []

    private struct Snapshot: Codable {
        var islands: [Island]
        var people: [Person]
        var chats: [Chat]
        var version: Int?
        var extraWater: [UUID]?
    }

    /// 2 = the sample people say who introduced them, which is what Paths draws.
    /// 3 = islands have a kind (friends, school, work), which the withering formula uses.
    /// 4, 5 = the sample people's roles read as phrases ("Software Engineer at Stripe, New York"), not a dotted list.
    private static let dataVersion = 5

    @ObservationIgnored private let fileURL: URL
    /// False for the made-up forest the 150-tree test runs on, which is never written to disk.
    @ObservationIgnored private let persists: Bool

    /// Days the withering test has moved the date forward. Never saved; 0 on every launch.
    var dayShift = 0
    /// "Now" for anything about tree health, so the test can show trees withering without changing the phone's date.
    var today: Date { Date().addingTimeInterval(Double(dayShift) * 86_400) }

    init(fileName: String = "forest.json") {
        fileURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent(fileName)
        persists = true
        if let data = try? Data(contentsOf: fileURL), let snap = try? JSONDecoder().decode(Snapshot.self, from: data) {
            islands = snap.islands; people = snap.people; chats = snap.chats
            extraWater = Set(snap.extraWater ?? [])
            let saved = snap.version ?? 1
            if saved < 2 { addSampleIntroductions() }
            if saved < 3 { addSampleKinds() }
            if saved < 5 { rephraseSampleRoles() }
            if saved < Self.dataVersion { save() }
        } else {
            reset()
        }
    }

    /// A forest that lives only in memory, for the frame-rate test.
    init(islands: [Island], people: [Person], chats: [Chat]) {
        fileURL = FileManager.default.temporaryDirectory.appendingPathComponent("forest-test.json")
        persists = false
        self.islands = islands; self.people = people; self.chats = chats
    }

    /// True for the frame-rate test's made-up forest, which is never saved. Its pages are for looking, so they
    /// leave out the controls that would write to the real forest.
    var isScratch: Bool { !persists }

    func save() {
        guard persists else { return }
        let snap = Snapshot(islands: islands, people: people, chats: chats, version: Self.dataVersion, extraWater: Array(extraWater))
        if let data = try? JSONEncoder().encode(snap) { try? data.write(to: fileURL, options: .atomic) }
    }

    /// A forest saved before version 2 keeps everything in it and only gains the sample
    /// introductions, matched by name, so nothing you added is thrown away.
    private func addSampleIntroductions() {
        let sample = SampleData.make().people
        for i in people.indices where people[i].introducedBy.isEmpty {
            if let match = sample.first(where: { $0.name == people[i].name }) { people[i].introducedBy = match.introducedBy }
        }
    }

    /// Islands saved before version 3 take the sample island's kind when the name matches; the rest stay "school".
    private func addSampleKinds() {
        let sample = SampleData.make().islands
        for i in islands.indices {
            if let match = sample.first(where: { $0.name == islands[i].name }) { islands[i].kind = match.kind }
        }
    }

    /// The sample people take the sample's current wording for their role. Anyone you planted keeps theirs,
    /// with any dot separator turned into a comma.
    private func rephraseSampleRoles() {
        let sample = SampleData.make().people
        for i in people.indices {
            if let match = sample.first(where: { $0.name == people[i].name }) { people[i].role = match.role }
            else { people[i].role = people[i].role.replacingOccurrences(of: " · ", with: ", ") }
        }
    }

    /// How an island, or any group of people, is doing for water, as a phrase: "2 of 6 need water", "All 6 watered".
    func waterLine(for group: [Person]) -> String {
        let thirsty = group.filter { health(of: $0).needsWater }.count
        switch (group.count, thirsty) {
        case (0, _): return "No one here yet"
        case (1, 0): return "Watered"
        case (1, _): return "Needs water"
        case (let all, 0): return "All \(all) watered"
        case (let all, let dry): return "\(dry) of \(all) \(dry == 1 ? "needs" : "need") water"
        }
    }

    func reset() {
        dayShift = 0
        let sample = SampleData.make()
        islands = sample.islands; people = sample.people; chats = sample.chats
        extraWater = []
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

    /// Every leaf of one kind across the forest, newest first, with whose tree it hangs on.
    func leaves(in category: LeafCategory) -> [(person: Person, leaf: Leaf)] {
        people.flatMap { person in person.leaves.filter { $0.category == category }.map { (person: person, leaf: $0) } }
            .sorted { $0.leaf.date > $1.leaf.date }
    }

    /// The categories that have leaves, fullest first.
    var leafCounts: [(category: LeafCategory, count: Int)] {
        LeafCategory.allCases.map { c in (category: c, count: people.reduce(0) { $0 + $1.leaves.filter { $0.category == c }.count }) }
            .filter { $0.count > 0 }
            .sorted { $0.count > $1.count }
    }

    // MARK: Health model
    // The formula is `Withering` in Models.swift. No chats yet means a sapling.

    func withering(for person: Person) -> Withering {
        Withering(frequencyDays: person.cadenceDays, closeness: person.closeness, kind: island(person.islandID)?.kind ?? .school)
    }

    /// Days since the last debriefed chat, or nil if there has not been one.
    func daysQuiet(_ person: Person) -> Double? {
        lastChat(with: person).map { today.timeIntervalSince($0.date) / 86_400 }
    }

    func health(of person: Person) -> Health {
        guard let days = daysQuiet(person) else { return .sapling }
        return withering(for: person).health(daysQuiet: days)
    }

    func weeksQuiet(_ person: Person) -> Int {
        Int((daysQuiet(person) ?? 0) / 7)
    }

    /// How long since you last spoke, short enough for the far end of a row: "7 wks", "This week", "New".
    func quietValue(_ person: Person) -> String {
        guard let days = daysQuiet(person) else { return "New" }
        let weeks = Int(days / 7)
        return weeks <= 0 ? "This week" : weeks == 1 ? "1 wk" : "\(weeks) wks"
    }

    /// The same, as the big number on a person's page, with the plain words that go under it.
    func quietHero(_ person: Person) -> (number: String, label: String)? {
        guard let days = daysQuiet(person) else { return nil }
        let whole = max(Int(days), 0)
        if whole == 0 { return ("Today", "you last spoke") }
        if whole < 14 { return ("\(whole) \(whole == 1 ? "day" : "days")", "since you spoke") }
        return ("\(whole / 7) weeks", "since you spoke")
    }

    /// People to water this week, quietest first: everyone whose tree needs it, plus anyone you added yourself.
    var needWater: [Person] {
        people.filter { health(of: $0).needsWater || extraWater.contains($0.id) }.sorted { weeksQuiet($0) > weeksQuiet($1) }
    }

    /// Everyone not on this week's list, by name: who you can add to it.
    var canAddToWater: [Person] {
        people.filter { !health(of: $0).needsWater && !extraWater.contains($0.id) }.sorted { $0.name < $1.name }
    }

    func addToWater(_ ids: Set<UUID>) { extraWater.formUnion(ids); save() }
    func removeFromWater(_ id: UUID) { extraWater.remove(id); save() }

    /// Something concrete to open with: an open to-do from their newest leaf that has one, else their newest leaf.
    func opener(for person: Person) -> (category: LeafCategory, text: String)? {
        for leaf in person.leaves.sorted(by: { $0.date > $1.date }) {
            if let todo = leaf.todos.first(where: { !$0.done }) { return (leaf.category, todo.text) }
        }
        guard let leaf = person.leaves.max(by: { $0.date < $1.date }) else { return nil }
        return (leaf.category, "Ask about \(leaf.topic.lowercased())")
    }

    // "Now" here is `today`, so these follow the withering test's date like everything else.
    var chatsToDebrief: [Chat] { chats.filter { !$0.debriefed && $0.date <= today }.sorted { $0.date > $1.date } }
    var chatsComingUp: [Chat] { chats.filter { !$0.debriefed && $0.date > today }.sorted { $0.date < $1.date } }
    var chatsEarlier: [Chat] { chats.filter { $0.debriefed }.sorted { $0.date > $1.date } }

    // MARK: Changes

    func saveDebrief(for personID: UUID, chatID: UUID?, transcript: String, result: DebriefResult, closeness: Closeness, cadenceDays: Int) {
        guard let p = people.firstIndex(where: { $0.id == personID }) else { return }
        let kept = result.leaves.filter { !$0.text.trimmingCharacters(in: .whitespaces).isEmpty }
        for (i, leaf) in kept.enumerated() {
            // The next steps belong to the chat as a whole, so they sit on its first leaf.
            people[p].leaves.append(Leaf(category: leaf.category, topic: leaf.topic, text: leaf.text, date: today, todos: i == 0 ? result.nextSteps : []))
        }
        people[p].closeness = closeness
        people[p].cadenceDays = cadenceDays
        // The chat has happened: its talking points are used up, and a tree you added to this week by hand is watered.
        people[p].talkingPoints = nil
        extraWater.remove(personID)
        if let chatID, let c = chats.firstIndex(where: { $0.id == chatID }) {
            chats[c].debriefed = true
            // A chat debriefed while the test date is moved forward counts as held on that date.
            if dayShift != 0 { chats[c].date = today }
            chats[c].transcript = transcript
            chats[c].leafCount = kept.count
        } else {
            chats.append(Chat(personID: personID, date: today, kind: "Chat", debriefed: true, transcript: transcript, leafCount: kept.count))
        }
        save()
    }

    func plant(_ person: Person, firstLeaf: Leaf?) {
        var person = person
        if let firstLeaf {
            person.leaves.append(firstLeaf)
            chats.append(Chat(personID: person.id, date: today, kind: "Met", place: person.met, debriefed: true, leafCount: 1))
        }
        people.append(person)
        save()
    }

    func addIsland(named name: String, kind: IslandKind = .school) {
        let trimmed = name.tidied
        guard !trimmed.isEmpty else { return }
        islands.append(Island(name: trimmed, kind: kind))
        save()
    }

    /// Keeps an island where you dropped it on the map.
    func moveIsland(_ id: UUID, toX x: Double, y: Double) {
        guard let i = islands.firstIndex(where: { $0.id == id }) else { return }
        islands[i].spotX = min(max(x, 0.1), 0.9)
        islands[i].spotY = min(max(y, 0.12), 0.88)
        save()
    }

    // MARK: Putting things right

    /// The whole forest as it is now, to go back to.
    struct Moment {
        fileprivate var islands: [Island]
        fileprivate var people: [Person]
        fileprivate var chats: [Chat]
        fileprivate var extraWater: Set<UUID>
    }

    func moment() -> Moment { Moment(islands: islands, people: people, chats: chats, extraWater: extraWater) }

    /// Puts the forest back to an earlier moment. This is what Undo does.
    func restore(_ moment: Moment) {
        islands = moment.islands; people = moment.people; chats = moment.chats; extraWater = moment.extraWater
        save()
    }

    /// Saves changes to someone already in the forest. A new name is carried over to the trees they introduced.
    func update(_ person: Person) {
        guard let p = people.firstIndex(where: { $0.id == person.id }) else { return }
        let old = people[p].name
        people[p] = person
        if old != person.name {
            for i in people.indices where people[i].introducedBy.caseInsensitiveCompare(old) == .orderedSame { people[i].introducedBy = person.name }
        }
        save()
    }

    /// Removes someone, with their leaves and every chat with them.
    func deletePerson(_ id: UUID) {
        people.removeAll { $0.id == id }
        chats.removeAll { $0.personID == id }
        extraWater.remove(id)
        save()
    }

    func update(_ leaf: Leaf, person personID: UUID) {
        guard let p = people.firstIndex(where: { $0.id == personID }),
              let l = people[p].leaves.firstIndex(where: { $0.id == leaf.id }) else { return }
        people[p].leaves[l] = leaf
        save()
    }

    func deleteLeaf(_ leafID: UUID, person personID: UUID) {
        guard let p = people.firstIndex(where: { $0.id == personID }) else { return }
        people[p].leaves.removeAll { $0.id == leafID }
        save()
    }

    func renameIsland(_ id: UUID, to name: String) {
        let trimmed = name.tidied
        guard !trimmed.isEmpty, let i = islands.firstIndex(where: { $0.id == id }) else { return }
        islands[i].name = trimmed
        save()
    }

    /// Removes an island and everyone on it.
    func deleteIsland(_ id: UUID) {
        let gone = Set(people.filter { $0.islandID == id }.map(\.id))
        people.removeAll { gone.contains($0.id) }
        chats.removeAll { gone.contains($0.personID) }
        islands.removeAll { $0.id == id }
        save()
    }

    /// Cancels a chat that is coming up, or removes one from the record. Leaves it grew stay.
    /// Books one chat with someone at a time you chose.
    @discardableResult
    func book(_ personID: UUID, at date: Date, kind: String = "Coffee") -> Chat {
        let chat = Chat(personID: personID, date: date, kind: kind)
        chats.append(chat)
        save()
        return chat
    }

    /// Moves a booked chat to another day or time.
    func reschedule(_ id: UUID, to date: Date) {
        guard let i = chats.firstIndex(where: { $0.id == id }) else { return }
        chats[i].date = date
        save()
    }

    /// Remembers which calendar event belongs to a chat.
    func setEvent(_ eventID: String, for id: UUID) {
        guard let i = chats.firstIndex(where: { $0.id == id }) else { return }
        chats[i].eventID = eventID
        save()
    }

    func deleteChat(_ id: UUID) {
        chats.removeAll { $0.id == id }
        save()
    }

    func toggleTodo(_ todoID: UUID, leaf leafID: UUID, person personID: UUID) {
        guard let p = people.firstIndex(where: { $0.id == personID }),
              let l = people[p].leaves.firstIndex(where: { $0.id == leafID }),
              let t = people[p].leaves[l].todos.firstIndex(where: { $0.id == todoID }) else { return }
        people[p].leaves[l].todos[t].done.toggle()
        save()
    }

    /// Puts a leaf on the list for the next chat, or takes it off.
    func setBringUp(_ on: Bool, leaf leafID: UUID, person personID: UUID) {
        guard let p = people.firstIndex(where: { $0.id == personID }),
              let leaf = people[p].leaves.first(where: { $0.id == leafID }) else { return }
        var points = people[p].talking.filter { $0.leafID != leafID }
        if on { points.append(TalkingPoint(title: leaf.topic, detail: leaf.text, category: leaf.category, leafID: leafID)) }
        people[p].talkingPoints = points.isEmpty ? nil : points
        save()
    }

    func isBringingUp(_ leafID: UUID, person personID: UUID) -> Bool {
        person(personID)?.talking.contains { $0.leafID == leafID } ?? false
    }

    /// Replaces the whole list for the next chat, as chosen on Plan ahead.
    func setTalkingPoints(_ points: [TalkingPoint], for personID: UUID) {
        guard let p = people.firstIndex(where: { $0.id == personID }) else { return }
        people[p].talkingPoints = points.isEmpty ? nil : points
        save()
    }

    func removeTalkingPoint(_ id: UUID, for personID: UUID) {
        guard let p = people.firstIndex(where: { $0.id == personID }) else { return }
        let points = people[p].talking.filter { $0.id != id }
        people[p].talkingPoints = points.isEmpty ? nil : points
        save()
    }

    /// Puts a catch-up with each person on the in-app calendar, one a day from tomorrow at noon.
    @discardableResult
    func schedule(_ personIDs: [UUID]) -> [Chat] {
        let cal = Calendar.current
        var made: [Chat] = []
        for (offset, id) in personIDs.enumerated() {
            let day = cal.date(byAdding: .day, value: offset + 1, to: today) ?? today
            let date = cal.date(bySettingHour: 12, minute: 0, second: 0, of: day) ?? day
            made.append(Chat(personID: id, date: date, kind: "Coffee"))
        }
        chats.append(contentsOf: made)
        save()
        return made
    }
}

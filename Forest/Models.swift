import Foundation
import SwiftUI

// The data behind the forest: islands hold people, each person is a tree,
// each thing they told you is a leaf, and each catch-up is a chat.

enum Health: String, Codable, CaseIterable {
    case healthy, thirsty, withering, sapling

    var title: String { rawValue.capitalized }

    var color: Color {
        switch self {
        case .healthy, .sapling: Theme.healthy
        case .thirsty: Theme.thirsty
        case .withering: Theme.withering
        }
    }

    /// Filled segments on the five-step health bar.
    var bars: Int {
        switch self {
        case .healthy: 5
        case .thirsty: 2
        case .withering: 1
        case .sapling: 0
        }
    }

    var needsWater: Bool { self == .thirsty || self == .withering }
}

enum Closeness: Int, Codable, CaseIterable, Identifiable {
    case justMet, knowABit, friendly, close, mentor
    var id: Int { rawValue }

    var title: String {
        switch self {
        case .justMet: "Just met"
        case .knowABit: "Know a bit"
        case .friendly: "Friendly"
        case .close: "Close"
        case .mentor: "Mentor"
        }
    }

    /// How well the tie holds once a check-in is overdue. Someone you just met fades fast; a close friend waits.
    var patience: Double {
        switch self {
        case .justMet: 0.6
        case .knowABit: 0.8
        case .friendly: 1.0
        case .close: 1.2
        case .mentor: 1.1
        }
    }
}

/// The kind of relationship an island holds. It sets how often a new tree there wants water,
/// and how long its trees last once they are thirsty.
enum IslandKind: String, Codable, CaseIterable, Identifiable {
    case friends, school, work
    var id: String { rawValue }
    var title: String { rawValue.capitalized }

    /// Days between check-ins a newly planted tree starts with.
    var rhythmDays: Int { self == .friends ? 14 : 28 }

    /// Friends drift quickly without contact; a work contact stays warm for longer.
    var patience: Double {
        switch self {
        case .friends: 0.9
        case .school: 1.0
        case .work: 1.1
        }
    }
}

/// The withering formula (technical requirement 3), with the three things it depends on:
/// how often you want to be in touch, how close you are, and what kind of relationship it is.
///
///     healthy    while days since the last chat ≤ frequency
///     thirsty    until frequency × (1 + closeness patience × kind patience)
///     withering  after that
struct Withering {
    var frequencyDays: Int
    var closeness: Closeness
    var kind: IslandKind

    var thirstyAfter: Double { Double(max(frequencyDays, 1)) }
    var witheringAfter: Double { thirstyAfter * (1 + closeness.patience * kind.patience) }

    func health(daysQuiet: Double) -> Health {
        if daysQuiet <= thirstyAfter { return .healthy }
        return daysQuiet <= witheringAfter ? .thirsty : .withering
    }
}

/// One leaf shape per category, from the AdviceTree leaf catalogue.
enum LeafCategory: String, Codable, CaseIterable, Identifiable {
    case career, college, travel, relationships, food, money, health, life, books, tech, wellbeing, admin, languages
    var id: String { rawValue }
    var title: String { rawValue.capitalized }

    var asset: String {
        switch self {
        case .career: "leaf-oak"
        case .college: "leaf-ginkgo"
        case .travel: "leaf-monstera"
        case .relationships: "leaf-redbud"
        case .food: "leaf-bay"
        case .money: "leaf-four-leaf-clover"
        case .health: "leaf-bamboo"
        case .life: "leaf-maple"
        case .books: "leaf-willow"
        case .tech: "leaf-fern"
        case .wellbeing: "leaf-lotus-pad"
        case .admin: "leaf-clover"
        case .languages: "leaf-ivy"
        }
    }
}

struct Todo: Identifiable, Codable, Hashable {
    var id = UUID()
    var text: String
    var due: String = ""
    var done = false
}

struct Leaf: Identifiable, Codable, Hashable {
    var id = UUID()
    var category: LeafCategory
    var topic: String
    var text: String
    var date: Date
    var todos: [Todo] = []
    var bringUp = false
}

/// One thing to raise at the next chat with someone: a topic from a leaf, or something you owe them.
struct TalkingPoint: Identifiable, Codable, Hashable {
    var id = UUID()
    var title: String
    var detail = ""
    var category: LeafCategory
    /// The leaf it came from, if it came from one.
    var leafID: UUID?
    /// The to-do it stands for, if it is something you said you would do.
    var todoID: UUID?
}

/// The kind of tree someone is drawn as. It says nothing about them: it is there so a forest is not one tree repeated,
/// and so you can tell people apart by shape. You can pick one when you plant or edit a tree.
enum TreeKind: String, Codable, CaseIterable, Identifiable {
    case oak, pine, cypress, acacia, palm, willow, baobab, cedar

    var id: String { rawValue }
    var title: String { rawValue.capitalized }
}

struct Person: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var role: String
    var islandID: UUID
    var closeness: Closeness = .justMet
    /// Days between check-ins before the tree starts to go thirsty.
    var cadenceDays = 28
    var met = ""
    var introducedBy = ""
    var leaves: [Leaf] = []
    var created = Date()
    /// The tree you picked for them, or nil if you never picked one. Optional so forests saved before this still load.
    var tree: TreeKind?
    /// How to reach them. Optional for the same reason, and because you often plant a tree before you have a number.
    var phone: String?
    var email: String?
    /// What you have decided to raise at the next chat. Cleared when that chat is debriefed.
    var talkingPoints: [TalkingPoint]?

    var talking: [TalkingPoint] { talkingPoints ?? [] }

    /// The tree they are drawn as: your pick, or a steady choice made from their id so the forest is mixed from the start.
    var treeKind: TreeKind { tree ?? TreeKind.allCases[Int(id.uuid.0) % TreeKind.allCases.count] }

    /// The kinds of leaf they have, newest first, at most four: the leaves their tree shows.
    var leafKinds: [LeafCategory] {
        Array(leaves.sorted { $0.date > $1.date }.reduce(into: [LeafCategory]()) { if !$0.contains($1.category) { $0.append($1.category) } }.prefix(4))
    }

    var firstName: String { name.split(separator: " ").first.map(String.init) ?? name }
    var initials: String { name.split(separator: " ").prefix(2).compactMap(\.first).map(String.init).joined() }
    var openTodos: [Todo] { leaves.flatMap(\.todos).filter { !$0.done } }
}

struct Chat: Identifiable, Codable, Hashable {
    var id = UUID()
    var personID: UUID
    var date: Date
    var kind: String
    var place = ""
    var debriefed = false
    var transcript = ""
    var leafCount = 0
    /// The matching event in the phone's calendar, when Forest put one there. Kept so a rescheduled chat can move it.
    var eventID: String?
}

struct Island: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var kind: IslandKind = .school
    /// Where you dragged the island to on the map, as a share of the map's width and height (0 to 1).
    /// Nil until you move it; until then the map places it for you.
    var spotX: Double?
    var spotY: Double?

    init(id: UUID = UUID(), name: String, kind: IslandKind = .school) {
        self.id = id; self.name = name; self.kind = kind
    }

    /// Islands saved before kinds existed have no "kind" key.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        kind = try c.decodeIfPresent(IslandKind.self, forKey: .kind) ?? .school
        spotX = try c.decodeIfPresent(Double.self, forKey: .spotX)
        spotY = try c.decodeIfPresent(Double.self, forKey: .spotY)
    }
}

/// What the AI (or the rules fallback) pulls out of a debrief.
struct DebriefResult {
    /// One per separate thing the other person said. A chat about a promotion and a half marathon is two leaves, not one.
    var leaves: [DraftLeaf]
    var nextSteps: [Todo]
    var topics: [String]
}

/// A leaf the debrief found, shown for checking before it is saved.
struct DraftLeaf: Identifiable {
    var id = UUID()
    var text: String
    var category: LeafCategory
    var topic: String
}

/// One suggested thing to bring up next time.
struct PrepTopic: Identifiable, Hashable {
    var id = UUID()
    var title: String
    var reason: String
    var category: LeafCategory
}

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
}

struct Island: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
}

/// What the AI (or the rules fallback) pulls out of a debrief.
struct DebriefResult {
    var advice: String
    var category: LeafCategory
    var topic: String
    var nextSteps: [Todo]
    var topics: [String]
}

/// One suggested thing to bring up next time.
struct PrepTopic: Identifiable, Hashable {
    var id = UUID()
    var title: String
    var reason: String
    var category: LeafCategory
}

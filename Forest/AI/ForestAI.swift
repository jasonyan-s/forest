import Foundation
import FoundationModels

// Apple Intelligence, on the phone. Forest uses Apple's on-device language model
// (the FoundationModels framework) for three jobs:
//   1. sorting a spoken debrief into a leaf, next steps and topics
//   2. suggesting what to bring up before the next chat
//   3. writing icebreaker questions to open that chat with
// Nothing leaves the device and there is no API key. On phones without Apple Intelligence
// (or with it switched off) the same calls fall back to simple rules in Rules.swift.

@Generable
enum FMCategory {
    case career, college, travel, relationships, food, money, health, life, books, tech, wellbeing, admin, languages

    var category: LeafCategory {
        switch self {
        case .career: .career
        case .college: .college
        case .travel: .travel
        case .relationships: .relationships
        case .food: .food
        case .money: .money
        case .health: .health
        case .life: .life
        case .books: .books
        case .tech: .tech
        case .wellbeing: .wellbeing
        case .admin: .admin
        case .languages: .languages
        }
    }
}

@Generable
struct FMStep {
    @Guide(description: "Something the student said they will do, starting with a verb, e.g. 'Send [Name] your résumé'")
    var text: String
    @Guide(description: "When it is due, only if the student said so, e.g. 'by Dec 1' or 'this week'. Otherwise an empty string.")
    var due: String
}

@Generable
struct FMLeaf {
    @Guide(description: "One thing the other person said: one piece of news about them, or one piece of advice they gave. One or two short sentences. Use only what the transcript says.")
    var text: String
    @Guide(description: "A two or three word name for the specific subject, e.g. 'Promotion', 'Tech interviews' or 'Half marathon'. Never just the category name.")
    var topic: String
    @Guide(description: "The category it belongs to. career: jobs, promotions, interviews, recruiting. college: classes, exams, professors. travel: trips, flights, moving to a new city. health: sport, running, races, the gym, sleep, illness. food: restaurants, cooking, coffee. money: pay, rent, budgets. books: reading. tech: code, tools, projects. relationships: family, partners, friends. wellbeing: stress, mood, rest. admin: visas, forms, paperwork. languages: learning a language. life: anything else.")
    var category: FMCategory
}

@Generable
struct FMDebrief {
    @Guide(description: "Every separate thing the other person said, one entry per subject: each piece of news about them and each piece of advice. Never merge two subjects into one entry and never leave one out. Things the student will do are not entries here; they go in nextSteps.", .maximumCount(5))
    var leaves: [FMLeaf]
    @Guide(description: "Things the student said they themselves will do next, such as sentences starting 'I should', 'I will' or 'I need to'. Empty if they named none.", .maximumCount(4))
    var nextSteps: [FMStep]
    @Guide(description: "Other subjects that came up, two or three words each", .maximumCount(5))
    var topics: [String]
}

@Generable
struct FMPrepTopic {
    @Guide(description: "Two or three word title, e.g. 'Summer internships'")
    var title: String
    @Guide(description: "One or two short sentences: what they said before, then what to ask now. Only facts from the notes.")
    var reason: String
    @Guide(description: "The category of the note it came from")
    var category: FMCategory
}

@Generable
struct FMPrep {
    @Guide(description: "Things worth bringing up, most useful first", .count(3))
    var topics: [FMPrepTopic]
}

@Generable
struct FMIcebreakers {
    @Guide(description: "Opening questions for the start of the conversation. One sentence each, under 16 words, warm and easy to answer.", .count(3))
    var questions: [String]
}

enum ForestAI {
    static var onDeviceAvailable: Bool {
        if case .available = SystemLanguageModel.default.availability { return true }
        return false
    }

    /// Where the last answer came from, shown on the Hello styles screen.
    private(set) static var lastSource = "none yet"

    private static func usedRules(because reason: String) {
        lastSource = "Rules (\(reason))"
    }

    private static let debriefInstructions = """
    You sort a student's spoken debrief after a conversation with someone in their network. \
    Keep the student's own facts: names, dates, companies and numbers exactly as said. \
    Each separate subject the other person talked about becomes its own entry, and nothing they said is dropped. \
    Never add anything that is not in the transcript. Write plainly, no em dashes.
    """

    private static let prepInstructions = """
    You help a student prepare for their next conversation with one person. \
    You are given the student's notes about that person. Suggest three things to bring up. \
    Every suggestion must come from a specific note. Never invent facts. Write plainly, no em dashes.
    """

    private static let icebreakerInstructions = """
    You write three questions a student can open a conversation with. You are given who the other person is \
    and the student's notes about them. Each question picks up something specific from the notes, or from their \
    role when there are no notes. Friendly, short, easy to answer. Never invent facts. Write plainly, no em dashes.
    """

    /// Three questions to open the next chat with. Works for a sapling too, from their role alone.
    static func icebreakers(for person: Person) async -> [String] {
        if onDeviceAvailable {
            do {
                let notes = person.leaves.sorted { $0.date > $1.date }
                    .map { "[\($0.category.title) · \($0.topic) · \($0.date.monthDay)] \($0.text)" }
                    .joined(separator: "\n")
                let session = LanguageModelSession(instructions: icebreakerInstructions)
                let prompt = """
                Name: \(person.firstName)
                Role: \(person.role.isEmpty ? "unknown" : person.role)
                How you met: \(person.met.isEmpty ? "unknown" : person.met)

                Notes:
                \(notes.isEmpty ? "none yet" : notes)
                """
                let r = try await session.respond(to: prompt, generating: FMIcebreakers.self).content
                let questions = r.questions.map(\.clean).filter { !$0.isEmpty }
                if !questions.isEmpty {
                    lastSource = "Apple Intelligence (on device)"
                    return questions
                }
            } catch {
                usedRules(because: "on-device model failed: \(error)")
                return Rules.icebreakers(for: person)
            }
        } else {
            usedRules(because: "Apple Intelligence unavailable: \(SystemLanguageModel.default.availability)")
            return Rules.icebreakers(for: person)
        }
        usedRules(because: "on-device answer was empty")
        return Rules.icebreakers(for: person)
    }

    static func sortDebrief(_ transcript: String, about person: Person) async -> DebriefResult {
        if onDeviceAvailable {
            do {
                let session = LanguageModelSession(instructions: debriefInstructions)
                let prompt = "The other person's first name is \(person.firstName).\n\nTranscript:\n\(transcript)"
                let r = try await session.respond(to: prompt, generating: FMDebrief.self).content
                var leaves = r.leaves.map { DraftLeaf(text: $0.text.clean, category: $0.category.category, topic: $0.topic.clean) }
                    .filter { !$0.text.isEmpty }
                // A step reads as the task ("Send him the article"), not as the sentence it came from ("I should send him…").
                var steps = r.nextSteps.map { Todo(text: intention(in: $0.text.clean) ?? $0.text.clean, due: $0.due.clean) }.filter { !$0.text.isEmpty }
                // The model sometimes files what the student will do ("I should send him…") as a leaf.
                // That is a to-do, not something the other person said, so it moves to the next steps.
                // (The last leaf stays even if it is one: next steps are saved on a leaf, so a debrief needs at least one.)
                for leaf in leaves {
                    guard leaves.count > 1, let task = intention(in: leaf.text) else { continue }
                    leaves.removeAll { $0.id == leaf.id }
                    let key = task.lowercased()
                    if !steps.contains(where: { $0.text.lowercased().contains(key) || key.contains($0.text.lowercased()) }) {
                        steps.append(Todo(text: task))
                    }
                }
                if !leaves.isEmpty {
                    lastSource = "Apple Intelligence (on device)"
                    let topics = (leaves.map(\.topic) + r.topics).map(\.clean).filter { !$0.isEmpty }
                    return DebriefResult(leaves: leaves, nextSteps: steps, topics: Array(NSOrderedSet(array: topics)) as? [String] ?? topics)
                }
            } catch {
                usedRules(because: "on-device model failed: \(error)")
                return Rules.debrief(transcript, about: person)
            }
        } else {
            usedRules(because: "Apple Intelligence unavailable: \(SystemLanguageModel.default.availability)")
            return Rules.debrief(transcript, about: person)
        }
        usedRules(because: "on-device answer was empty")
        return Rules.debrief(transcript, about: person)
    }

    /// If a sentence is the student saying what they will do, the task itself ("Send him the article"); otherwise nil.
    static func intention(in text: String) -> String? {
        let pattern = #"^\s*(?:I'll|I’ll|I\s+(?:should|will|need to|have to|must|owe|promised to|want to|am going to)|Remind me to)\s+"#
        guard let lead = text.range(of: pattern, options: [.regularExpression, .caseInsensitive]) else { return nil }
        var task = String(text[lead.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
        while let last = task.last, ".!".contains(last) { task.removeLast() }
        guard !task.isEmpty else { return nil }
        return task.prefix(1).uppercased() + task.dropFirst()
    }

    static func planAhead(for person: Person) async -> [PrepTopic] {
        guard !person.leaves.isEmpty else { return [] }
        if onDeviceAvailable {
            do {
                let notes = person.leaves.sorted { $0.date > $1.date }
                    .map { "[\($0.category.title) · \($0.topic) · \($0.date.monthDay)] \($0.text)" }
                    .joined(separator: "\n")
                let session = LanguageModelSession(instructions: prepInstructions)
                let prompt = "Next conversation is with \(person.firstName).\n\nNotes:\n\(notes)"
                let r = try await session.respond(to: prompt, generating: FMPrep.self).content
                let topics = r.topics.map { PrepTopic(title: $0.title.clean, reason: $0.reason.clean.withoutCategoryNote, category: $0.category.category) }
                    .filter { !$0.title.isEmpty && !$0.reason.isEmpty }
                if !topics.isEmpty {
                    lastSource = "Apple Intelligence (on device)"
                    return topics
                }
            } catch {
                usedRules(because: "on-device model failed: \(error)")
                return Rules.planAhead(for: person)
            }
        } else {
            usedRules(because: "Apple Intelligence unavailable: \(SystemLanguageModel.default.availability)")
            return Rules.planAhead(for: person)
        }
        usedRules(because: "on-device answer was empty")
        return Rules.planAhead(for: person)
    }
}

extension String {
    /// Without a trailing "Category: tech", which the model sometimes copies in from the notes it was given.
    var withoutCategoryNote: String {
        replacingOccurrences(of: #"\s*\(?Category:\s*[A-Za-z ]+\)?\.?\s*$"#, with: "", options: [.regularExpression, .caseInsensitive])
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Trimmed, with model-style em dashes replaced.
    var clean: String {
        replacingOccurrences(of: " — ", with: ", ").replacingOccurrences(of: "—", with: ", ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

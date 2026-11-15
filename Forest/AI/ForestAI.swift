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
struct FMDebrief {
    @Guide(description: "The most useful advice or news the other person gave, in one or two short sentences. Use only what the transcript says.")
    var advice: String
    @Guide(description: "A two or three word name for that advice, e.g. 'Tech interviews'")
    var topic: String
    @Guide(description: "The category the advice belongs to")
    var category: FMCategory
    @Guide(description: "Things the student said they will do next. Empty if they named none.", .maximumCount(4))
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
        print("ForestAI: \(lastSource)")
    }

    private static let debriefInstructions = """
    You sort a student's spoken debrief after a conversation with someone in their network. \
    Keep the student's own facts: names, dates, companies and numbers exactly as said. \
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
                let advice = r.advice.trimmingCharacters(in: .whitespacesAndNewlines)
                if !advice.isEmpty {
                    lastSource = "Apple Intelligence (on device)"
                    let steps = r.nextSteps.map { Todo(text: $0.text.clean, due: $0.due.clean) }.filter { !$0.text.isEmpty }
                    let topics = ([r.topic] + r.topics).map(\.clean).filter { !$0.isEmpty }
                    return DebriefResult(advice: advice.clean, category: r.category.category, topic: r.topic.clean,
                                         nextSteps: steps, topics: Array(NSOrderedSet(array: topics)) as? [String] ?? topics)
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
                let topics = r.topics.map { PrepTopic(title: $0.title.clean, reason: $0.reason.clean, category: $0.category.category) }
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
    /// Trimmed, with model-style em dashes replaced.
    var clean: String {
        replacingOccurrences(of: " — ", with: ", ").replacingOccurrences(of: "—", with: ", ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

import Foundation

/// The no-AI fallback: keyword rules that give a usable result on any phone.
enum Rules {
    private static let subjects: [(pattern: String, topic: String, category: LeafCategory)] = [
        ("intern", "Internships", .career),
        ("interview|leetcode|coding round", "Tech interviews", .career),
        ("résumé|resume|refer|recruit|offer", "Recruiting", .career),
        ("startup|founder", "Startups", .career),
        ("class|course|midterm|exam|professor|master", "Classes", .college),
        ("moving|moved|flight|trip|travel|visit", "Travel", .travel),
        ("climb|run|gym|marathon|sleep", "Staying active", .health),
        ("coffee list|restaurant|café|cafe|dinner|lunch", "Food", .food),
        ("salary|rent|pay|money|budget", "Money", .money),
        ("book|read", "Reading", .books),
        ("code|project|hackathon|open source|system design", "Building", .tech),
        ("visa|paperwork|form", "Admin", .admin),
    ]

    static func sentences(_ text: String) -> [String] {
        var out: [String] = []
        text.enumerateSubstrings(in: text.startIndex..., options: .bySentences) { s, _, _, _ in
            if let s = s?.trimmingCharacters(in: .whitespacesAndNewlines), !s.isEmpty { out.append(s) }
        }
        return out
    }

    /// Whole-word match, so "trip" does not fire on "Stripe".
    private static func matches(_ text: String, _ pattern: String) -> Bool {
        text.range(of: #"\b(?:"# + pattern + #")"#, options: [.regularExpression, .caseInsensitive]) != nil
    }

    static func debrief(_ transcript: String, about person: Person) -> DebriefResult {
        let all = sentences(transcript)
        let stepPattern = #"I (owe|need to|should|have to|will|promised)\b|I'll\b|I’ll\b|remind me\b"#
        let advicePattern = #"(said|told|recommend|suggest|should|advice|thinks?)\b"#

        var seen = Set<String>()
        let steps = all.filter { matches($0, stepPattern) && seen.insert($0.lowercased()).inserted }
        let rest = all.filter { !steps.contains($0) }
        let picked = rest.first { matches($0, advicePattern) } ?? rest.first ?? all.first ?? ""
        let advice = picked.prefix(1).uppercased() + picked.dropFirst()

        let found = subjects.filter { matches(transcript, $0.pattern) }
        let main = subjects.first { matches(advice, $0.pattern) } ?? found.first
        return DebriefResult(
            advice: advice,
            category: main?.category ?? .life,
            topic: main?.topic ?? "Catch-up",
            nextSteps: steps.prefix(4).map { Todo(text: $0) },
            topics: found.isEmpty ? ["Catch-up"] : found.prefix(5).map(\.topic))
    }

    /// Opening questions without a model: first anything you meant to ask ("Ask how X went" becomes
    /// "How did X go?"), then their newest leaves, then where they work.
    static func icebreakers(for person: Person) -> [String] {
        var out: [String] = []
        func add(_ q: String) { if out.count < 3, !out.contains(q) { out.append(q) } }
        let leaves = person.leaves.sorted { $0.date > $1.date }

        // A leaf that already gave a question from its to-do is not asked about a second time.
        var asked = Set<UUID>()
        for leaf in leaves {
            for todo in leaf.todos where !todo.done {
                if let m = todo.text.firstMatch(of: /^Ask how (.+) went$/.ignoresCase()) { add("How did \(m.1) go?"); asked.insert(leaf.id) }
                else if let m = todo.text.firstMatch(of: /^Ask how (.+) is going$/.ignoresCase()) { add("How is \(m.1) going?"); asked.insert(leaf.id) }
            }
        }
        for leaf in leaves where !asked.contains(leaf.id) {
            switch leaf.category {
            case .travel, .life: add("\(leaf.topic) came up last time. How has it been?")
            case .health, .wellbeing, .food, .books, .languages: add("\(leaf.topic) came up last time. Still at it?")
            default: add("\(leaf.topic) came up last time. What has changed since?")
            }
        }
        // "Software Engineer, Stripe, New York" → "Stripe"
        let parts = person.role.split(separator: ",", maxSplits: 1)
        if parts.count == 2, let place = parts[1].split(whereSeparator: { $0 == "," || $0 == "·" }).first?.trimmingCharacters(in: .whitespaces), !place.isEmpty {
            add("What is keeping you busy at \(place) these days?")
        }
        add("What has been the best part of your week?")
        add("What are you looking forward to this month?")
        return out
    }

    static func planAhead(for person: Person) -> [PrepTopic] {
        person.leaves.sorted { $0.date > $1.date }.prefix(3).map {
            PrepTopic(title: $0.topic, reason: $0.text, category: $0.category)
        }
    }
}

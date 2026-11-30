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
        // Every sentence that is not a to-do is kept. Sentences on the same subject share a leaf; each other subject gets its own.
        var leaves: [DraftLeaf] = []
        for sentence in rest.isEmpty ? Array(all.prefix(1)) : rest {
            let subject = subjects.first { matches(sentence, $0.pattern) }
            let topic = subject?.topic ?? "Catch-up"
            let text = sentence.prefix(1).uppercased() + sentence.dropFirst()
            if let i = leaves.firstIndex(where: { $0.topic == topic }) { leaves[i].text += " " + text }
            else if leaves.count < 5 { leaves.append(DraftLeaf(text: text, category: subject?.category ?? .life, topic: topic)) }
            else { leaves[4].text += " " + text }
        }
        // Advice first, when a sentence reads like advice.
        if let i = leaves.firstIndex(where: { matches($0.text, advicePattern) }), i > 0 { leaves.insert(leaves.remove(at: i), at: 0) }

        let found = subjects.filter { matches(transcript, $0.pattern) }
        return DebriefResult(
            leaves: leaves,
            nextSteps: steps.prefix(4).map { Todo(text: ForestAI.intention(in: $0) ?? $0) },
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
        // "Software Engineer at Stripe, New York" → "Stripe"; "Founder of Loop, Philadelphia" → "Loop"
        if let found = person.role.firstMatch(of: /\ (?:at|of) ([^,]+)/) {
            add("What is keeping you busy at \(String(found.1)) these days?")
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

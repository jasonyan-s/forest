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

    static func planAhead(for person: Person) -> [PrepTopic] {
        person.leaves.sorted { $0.date > $1.date }.prefix(3).map {
            PrepTopic(title: $0.topic, reason: $0.text, category: $0.category)
        }
    }
}

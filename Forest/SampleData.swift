import Foundation

/// Realistic starting data: a Penn sophomore in computer science, recruiting for software engineering internships.
/// 150 people on 13 islands: the 18 written out here, whom the demo's flows lean on, and 132 more from `SampleNetwork`.
/// Dates are relative to today so the trees look the same whenever the app is first opened.
enum SampleData {
    static func make() -> (islands: [Island], people: [Person], chats: [Chat]) {
        let recruiting = Island(name: "Recruiting", kind: .work), classes = Island(name: "Classes"), work = Island(name: "Work", kind: .work)
        let travel = Island(name: "Travel", kind: .friends), clubs = Island(name: "Clubs")
        var people: [Person] = []
        var chats: [Chat] = []

        func ago(_ days: Double) -> Date { Date().addingTimeInterval(-days * 86_400) }

        /// Adds a person and one debriefed chat `quiet` days ago (nil = never spoken, a sapling).
        @discardableResult
        func add(_ name: String, _ role: String, _ island: Island, cadence: Int = 28, quiet: Double?, closeness: Closeness = .knowABit,
                 kind: String = "Coffee", place: String = "", met: String = "", introducedBy: String = "", leaves: [Leaf] = []) -> Person {
            let person = Person(name: name, role: role, islandID: island.id, closeness: closeness, cadenceDays: cadence,
                                met: met, introducedBy: introducedBy, leaves: leaves, created: ago((quiet ?? 3) + 30))
            people.append(person)
            if let quiet {
                chats.append(Chat(personID: person.id, date: ago(quiet), kind: kind, place: place, debriefed: true, leafCount: min(leaves.count, 2)))
            }
            return person
        }

        // Recruiting
        let daniel = add("Daniel Okafor", "Software Engineer at Stripe, New York", recruiting, quiet: 35, closeness: .friendly,
                         place: "Joe Coffee", met: "Met at a Stripe tech talk, through Priya R.", introducedBy: "Priya Raman", leaves: [
            Leaf(category: .career, topic: "Tech interviews",
                 text: "Do two LeetCode mediums a day, out loud. How you talk through it matters more than the answer.", date: ago(35),
                 todos: [Todo(text: "Did 40 mediums with a study partner", done: true), Todo(text: "Tell him how your first round went")]),
            Leaf(category: .college, topic: "Master's vs. direct",
                 text: "Joined Stripe straight from Penn; thinks a master's only helps if you want to work on ML.", date: ago(56)),
            Leaf(category: .travel, topic: "Moving to New York",
                 text: "Moved for the job in August. Says Brooklyn is worth it if you live near the F train.", date: ago(44),
                 todos: [Todo(text: "Ask for his New York coffee list")]),
            Leaf(category: .health, topic: "Climbing",
                 text: "Climbs three nights a week in Brooklyn. Calls it the only thing that keeps on-call weeks sane.", date: ago(35),
                 todos: [Todo(text: "Went to the Pottruck climbing wall with him", done: true)]),
        ])
        chats.append(Chat(personID: daniel.id, date: ago(56), kind: "Met", place: "Stripe tech talk", debriefed: true, leafCount: 1))
        chats.append(Chat(personID: daniel.id, date: ago(44), kind: "Call", debriefed: true, leafCount: 1))
        chats.append(Chat(personID: daniel.id, date: Date().addingTimeInterval(-20 * 60), kind: "Coffee", place: "Joe Coffee"))

        add("Priya Raman", "Junior in CIS at Penn", recruiting, cadence: 14, quiet: 2, closeness: .close, place: "Houston Hall", leaves: [
            Leaf(category: .career, topic: "Referrals", text: "Ask for the referral after the second chat, not the first.", date: ago(2)),
        ])
        add("Leo Park", "Software Engineer at Google, Mountain View", recruiting, quiet: 12, kind: "Call", introducedBy: "Priya Raman", leaves: [
            Leaf(category: .tech, topic: "System design", text: "Sophomores are not asked system design. Spend the time on data structures.", date: ago(12)),
        ])
        add("Grace Liu", "Product Manager at Meta, New York", recruiting, quiet: 20, kind: "Call", introducedBy: "Daniel Okafor", leaves: [
            Leaf(category: .career, topic: "Résumé", text: "Lead each bullet with what shipped, then the number.", date: ago(20)),
        ])
        add("Omar Haddad", "Founder of Loop, Philadelphia", recruiting, cadence: 21, quiet: 16, place: "Elixr Coffee", introducedBy: "Chloe Zhang", leaves: [
            Leaf(category: .career, topic: "Startups", text: "A ten-person startup will let a sophomore ship in week one.", date: ago(16)),
        ])
        add("Nina Petrova", "Campus Recruiter at Jane Street", recruiting, quiet: nil, closeness: .justMet, met: "Met at the fall career fair")

        // Classes
        add("Kenji Watanabe", "Sophomore in CIS at Penn", classes, cadence: 21, quiet: 28, closeness: .friendly, kind: "Study group", place: "Levine Hall", leaves: [
            Leaf(category: .college, topic: "CIS 1210", text: "His midterm is the week after fall break. Dynamic programming is the part he is worried about.", date: ago(28),
                 todos: [Todo(text: "Ask how the CIS 1210 midterm went")]),
        ])
        add("Ellie Brooks", "TA for CIS 1210", classes, quiet: 6, kind: "Office hours", leaves: [
            Leaf(category: .college, topic: "Office hours", text: "Come with the test case that fails, not the whole file.", date: ago(6)),
        ])
        add("Sam Reyes", "Sophomore in Systems Engineering at Penn", classes, quiet: 9, introducedBy: "Kenji Watanabe", leaves: [
            Leaf(category: .books, topic: "CLRS", text: "Read the chapter intro and the exercises, skip the proofs on the first pass.", date: ago(9)),
        ])
        add("Tomás Silva", "Exchange student from Lisbon", classes, quiet: nil, closeness: .justMet, met: "Met in the CIS 1210 recitation")

        // Work
        add("Hannah Lee", "Engineering Manager at Comcast", work, quiet: 63, closeness: .mentor, kind: "Call", leaves: [
            Leaf(category: .life, topic: "Seattle move", text: "Moving to the Seattle team in the fall. Says to ask her about return offers after she settles in.", date: ago(63),
                 todos: [Todo(text: "Ask how the move to the Seattle team went")]),
        ])
        add("Ravi Menon", "Software Engineer at Comcast", work, quiet: 10, kind: "Call", introducedBy: "Hannah Lee", leaves: [
            Leaf(category: .tech, topic: "Code review", text: "Small pull requests get reviewed the same day. Big ones wait a week.", date: ago(10)),
        ])
        add("Jules Martin", "Designer at Comcast", work, quiet: 18, introducedBy: "Hannah Lee", leaves: [
            Leaf(category: .career, topic: "Portfolios", text: "Show one project end to end instead of six screenshots.", date: ago(18)),
        ])

        // Travel
        add("Sofia Marín", "Junior at Wharton", travel, quiet: 35, closeness: .friendly, kind: "Call", leaves: [
            Leaf(category: .food, topic: "Lisbon cafés", text: "Going to Lisbon over winter break and wants café tips.", date: ago(35),
                 todos: [Todo(text: "Send the Lisbon café list you promised")]),
            Leaf(category: .travel, topic: "Lisbon", text: "Stay in Alfama, not Baixa. Eat dinner after nine or you’ll have the place to yourself.", date: ago(35)),
        ])
        add("Ben Carter", "Sophomore in History at Penn", travel, quiet: 14, introducedBy: "Sofia Marín", leaves: [
            Leaf(category: .travel, topic: "Flights home", text: "Fly out of PHL, not Newark, and book before Nov 1.", date: ago(14)),
        ])

        // Clubs
        add("Arjun Mehta", "President of Penn Labs", clubs, cadence: 21, quiet: 49, closeness: .friendly, kind: "Call", leaves: [
            Leaf(category: .health, topic: "Half-marathon", text: "Training for the Philadelphia half in November. Runs the river loop at 7 am.", date: ago(49),
                 todos: [Todo(text: "Ask how the half-marathon went")]),
        ])
        add("Chloe Zhang", "Director of PennApps", clubs, quiet: 5, introducedBy: "Arjun Mehta", leaves: [
            Leaf(category: .tech, topic: "Hackathons", text: "Pick the team first and the idea second.", date: ago(5)),
        ])
        add("Dev Patel", "Sophomore at Penn Labs", clubs, quiet: 8, introducedBy: "Arjun Mehta", leaves: [
            Leaf(category: .tech, topic: "Open source", text: "Start with a docs fix so you learn the review process.", date: ago(8)),
        ])

        // The wider network: 132 more people, on these five islands and eight new ones. The table is in `SampleNetwork`.
        var byKey = ["recruiting": recruiting, "classes": classes, "work": work, "travel": travel, "clubs": clubs]
        var newIslands: [Island] = []
        var trees: [String: [TreeKind]] = [:], planted: [String: Int] = [:]
        for entry in SampleNetwork.islands {
            trees[entry.key] = entry.trees
            if byKey[entry.key] == nil {
                let island = Island(name: entry.name, kind: entry.kind)
                byKey[entry.key] = island
                newIslands.append(island)
            }
        }
        let closenessCodes: [String: Closeness] = ["j": .justMet, "k": .knowABit, "f": .friendly, "c": .close, "m": .mentor]
        var friendNumber = 0
        for line in SampleNetwork.rows.split(separator: "\n") {
            let field = line.split(separator: "|", omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespaces) }
            guard field.count == 11, let island = byKey[field[0]] else { continue }
            let quiet = Double(field[5])
            // A second leaf is from an earlier chat, three weeks before the last one.
            let leaves: [Leaf] = field[10].components(separatedBy: ";;").enumerated().compactMap { index, raw in
                let part = raw.components(separatedBy: "~").map { $0.trimmingCharacters(in: .whitespaces) }
                guard part.count >= 3, let category = LeafCategory(rawValue: part[0]) else { return nil }
                return Leaf(category: category, topic: part[1], text: part[2], date: ago((quiet ?? 0) + Double(index) * 21),
                            todos: part.count > 3 && !part[3].isEmpty ? [Todo(text: part[3])] : [])
            }
            let kind = field[6].isEmpty ? "Coffee" : field[6]
            let person = add(field[1], field[2], island, cadence: Int(field[4]) ?? 28, quiet: quiet, closeness: closenessCodes[field[3]] ?? .knowABit,
                             kind: kind, place: field[7], met: field[8], introducedBy: field[9], leaves: leaves)
            let at = people.count - 1
            if let quiet, leaves.count > 1 {
                chats[chats.count - 1].leafCount = 1
                chats.append(Chat(personID: person.id, date: ago(quiet + 21), kind: kind, place: field[7], debriefed: true, leafCount: 1))
                people[at].created = ago(quiet + 51)
            }
            // Each island has its own few kinds of tree, taken in turn.
            if let kinds = trees[field[0]], !kinds.isEmpty {
                people[at].tree = kinds[planted[field[0], default: 0] % kinds.count]
                planted[field[0], default: 0] += 1
            }
            // A way to reach them: a number for friends and family, an address for everyone else. Neither is real
            // (555-01xx numbers are kept for fiction, and example.com receives no mail).
            if island.kind == .friends {
                friendNumber += 1
                people[at].phone = String(format: "(215) 555-01%02d", friendNumber % 100)
            } else {
                let words = field[1].folding(options: .diacriticInsensitive, locale: nil).lowercased()
                    .split(separator: " ").map { $0.filter(\.isLetter) }.filter { !$0.isEmpty }
                people[at].email = words.joined(separator: ".") + "@example.com"
            }
        }

        // Coming up: a study group with Kenji in four days, office hours tomorrow, and a coffee in two days.
        func comingUp(_ name: String, in days: Double, _ kind: String, _ place: String) {
            guard let person = people.first(where: { $0.name == name }) else { return }
            chats.append(Chat(personID: person.id, date: Date().addingTimeInterval(days * 86_400), kind: kind, place: place))
        }
        comingUp("Kenji Watanabe", in: 4, "Study group", "Levine Hall")
        comingUp("Ananya Krishnan", in: 1, "Office hours", "Amy Gutmann Hall")
        comingUp("Zoe Martinez", in: 2, "Coffee", "Elixr Coffee")

        return ([recruiting, classes, work, travel, clubs] + newIslands, people, chats)
    }
}

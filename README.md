# Forest

Forest is an iPhone app for keeping up with the people you meet. Every person is a tree, every thing they told you is a leaf, and a tree withers when you go quiet. It is the CIS 4120 (Penn, Fall 2026) final project of Benjamin Tang, Jason Yan and Yuhki Tokunaga.

The app is built from the team's hi-fi Figma prototype: same screens, colours, type sizes, trees, leaves and icons.

## Run it

1. Open `Forest.xcodeproj` in Xcode 26 or later.
2. Pick an iPhone simulator, or your own iPhone on iOS 26 or later.
3. Press Run. On a phone, set your own team under Signing & Capabilities first.

From the command line (keep derived data off the Desktop, or code signing fails):

```bash
xcodebuild -project Forest.xcodeproj -scheme Forest -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -derivedDataPath ~/Library/Developer/Xcode/DerivedData/Forest-cli build
```

The app starts with sample data for a Penn sophomore in computer science: 150 made-up people on 13 islands (professors, classmates, a research lab, big tech, finance, startups, clubs, friends, home, alumni). The firms and courses are real; the people and what they said are not. The **JY** button on the Forest tab resets it, and opens the Hello world and Hello styles screens.

## What works

| Screen | Status |
|---|---|
| Forest (islands, search by person, topic or leaf category, new island) | Built |
| Island (tap a tree, stats, people list) | Built. No time-lapse or activity chart yet |
| Person (tree with its leaves on it, health, timeline, chats and to-do sheets, leaf sheet) | Built |
| Water this week, and "On your calendar" | Built. The calendar is in-app only, not the system calendar |
| Chats | Built |
| Debrief (record or type, sort, edit, save) | Built |
| Plan ahead (icebreaker questions, follow-ups, topics to bring up) | Built |
| Leaves by category (every Travel leaf, every Career leaf, …) | Built |
| Plant a new tree | Built |
| Paths | Removed on 2026-11-30 at Jason's direction (it is in git history). Who introduced whom still shows on each person's page |
| Hello world, Hello styles | Built (technical requirements 1 and 2) |
| Withering formula test | Built. Hello world → Withering formula: the formula, a date slider, every tree's numbers |
| Frame-rate test | Built. Hello world → 150 trees, frame rate: the Forest map with 18, 60 or 150 trees and a live fps meter. Not yet run on a real phone |

The Forest screen is a world, not a grid: the islands sit in one tight group, like an archipelago (`IslandCluster` puts the biggest island in the middle, slides each other island in until it almost touches the ones already there, charges extra for spots straight above or beside another island so no rows or columns form, and then makes the group as large as the screen allows), each bobbing slightly over its shadow. Trees are the same size on every island, so an island with more people is a bigger island, and the whole world fits one screen at 1×. Each island is still a square grid of trees. The legend stays pinned above the tab bar. "New island" is a pine-filled button pinned at the bottom of the map, in the middle, just above the legend, the one coloured control there, so it does not read as another island's name; it stays put while the world pans and zooms. An empty forest shows one ghost island in the middle with the button under it.

Zoom and pan: pinch the world, or use the − and + beside search, to zoom up to 2.4×; drag to pan when zoomed in. The − and + buttons land on the island nearest the middle of the view, so a tap never zooms into empty ground. The world runs edge to edge: islands that drift under the title or the legend fade into the background instead of being cut off. An island opens by zooming out of its tile and closes by zooming back in. On an island, pinch or use − and + to zoom the island itself. Trees grow in when an island appears, and a person's tree changes with a spring when its health changes.


Leaf categories: tap search on the Forest tab to see every category with its count, or type one ("travel"). A leaf's sheet also links to all leaves of its kind.

Planting a tree asks who introduced you: pick someone already in the forest, or no one. Their card on the new person's page opens the introducer's page.

Not started: reconnect notifications, dark mode.

Type sizes are one step smaller than the Figma text styles (30 / 22 / 18 / 16 / 15 / 14 / 13 / 12 / 11, plus a 24 pt number for the one leading figure on Water and the person page), and text fields are 36 pt tall.

## Apple Intelligence

Forest uses Apple's on-device language model through the FoundationModels framework (`Forest/AI/ForestAI.swift`) for three things:

- sorting a spoken or typed debrief into a leaf, next steps and topics
- suggesting what to bring up before the next chat, from that person's leaves
- writing three icebreaker questions to open that chat with (tap one to copy it)

Nothing leaves the phone and there is no API key. Speech is transcribed with Apple's Speech framework, on-device where the phone supports it.

The model needs an iPhone with Apple Intelligence switched on (iPhone 15 Pro or later). Anywhere else, the same calls fall back to keyword rules in `Forest/AI/Rules.swift`. **The iOS Simulator cannot run the model** (generation fails with a `ModelManagerError`), so the simulator always shows the rules. The Hello styles screen says which one answered last.

## Code map

| File | What it holds |
|---|---|
| `Theme.swift` | Colour, type and spacing tokens from the Figma variables |
| `Models.swift`, `Store.swift`, `SampleData.swift`, `SampleNetwork.swift` | Data, the health (withering) model, JSON persistence, sample data (18 people written out, 132 in a table) |
| `Components.swift` | The tree and island drawing, chips, buttons |
| `ForestApp.swift` | App entry, tab bar, navigation routes |
| `Screens/` | One file per screen; `ForestMap.swift` is the pan-and-zoom island world |
| `AI/` | Apple Intelligence calls and the rules fallback |
| `SpeechRecorder.swift` | Voice recording and live transcription |
| `Assets.xcassets` | Leaf shapes and the four custom icons |
| `Fonts/` | Fraunces and Instrument Sans (variable fonts from Google Fonts, SIL Open Font License, licence files alongside) |

## AI use

The code in this repository was written with Claude Code (Anthropic), directed by Jason Yan, starting 2026-11-13. `SpeechRecorder.swift` is adapted from Jason's earlier app re:chat, which was also written with Claude Code. The leaf artwork was generated by a script (`build_catalogue.py`) in Jason's AdviceTree project. The design itself (screens, flows, visual system) comes from the team's Figma prototype; the prompts used there are logged in the team's synopsis document.

## Withering formula

Technical requirement 3. `Withering` in `Models.swift`, used by `ForestStore.health(of:)`:

- **Healthy** while days since the last debriefed chat ≤ frequency.
- **Thirsty** until frequency × (1 + closeness × kind).
- **Withering** after that. No chat yet is a sapling.

Frequency is the person's "Water again in" choice (2 weeks, 1 month or 3 months, plus whatever the person is already on, such as the 3 weeks some sample people have; a new tree starts on its island's rhythm). Closeness is how well you know them: Just met 0.6, Know a bit 0.8, Friendly 1.0, Close 1.2, Mentor 1.1. Kind belongs to the island: Friends 0.9, School 1.0, Work 1.1. A new island is a School island; the sample islands have their kinds set. So a work contact you are close to lasts longer once overdue than a friend you just met. The numbers are a first guess and easy to change.

To see it run: JY → Hello world → Withering formula. The slider moves the app's idea of today forward by up to 120 days without touching the phone's clock; tree health, the chat lists, scheduling and island counts all follow it (an amber "+N days" pill shows on Forest while it is on, tap it to come back).

## Frame rate

Technical requirement 2 asks for pinch, zoom and pan at 60 fps or better. JY → Hello world → 150 trees, frame rate opens the real Forest map on a made-up forest of 18, 60 or 150 trees with a meter under it: frames per second now, the slowest half second since Reset, the longest single frame, and the screen's refresh rate. `CADisableMinimumFrameDurationOnPhone` is on, so a ProMotion iPhone can run at 120.

While you pinch, or a zoom animates, each island is scaled as a picture; the trees are laid out again at the new size only once the zoom settles, one island per frame (`ForestMap`). Before this, every tree was laid out again on every frame of a pinch.

Measured in the simulator only: panning 150 trees held 60 fps with no frame over 17 ms. Pinch readings in the simulator are not trustworthy: scripted touches stall it for up to half a second even with 18 trees. **Run the meter on the demo phone before the demo.**

## Trees

People are drawn as one of eight kinds of tree (oak, pine, cypress, acacia, palm, willow, baobab, cedar). Trees on the Forest map and on an island carry up to four of the person's leaves, one per kind of leaf, each with a white edge so it shows against the crown. A tree you never chose a kind for gets a steady one from its id, so a forest is mixed from the start; you can choose in the Plant and Edit forms. The kind says nothing about the person. A withering tree is bare and a sapling is a sprout whatever the kind.

## Text size

Text follows the phone's text size up to the largest standard size and holds there; the legend and tab bar stop one step earlier. At the accessibility sizes labels overlapped on the map and names shrank to a letter, and the layouts are not built to reflow that far.

## Putting things right

Anything saved can be changed or removed. Each sits under a "more" button (three dots) at the top of its page, away from the page's main action. Deleting a person, a leaf or an island asks first, as does cancelling a chat from Plan ahead; deleting a chat from its own menu is the two taps of that menu.

- **A person:** their page → more → Edit (name, what they do, where you met, who introduced them, island, closeness, how often) or Delete (their leaves and chats go too). Renaming someone carries the new name to the trees they introduced.
- **A leaf:** its sheet → more → Edit leaf (kind, topic, what they said) or Delete leaf.
- **An island:** its page → more → Rename or Delete (everyone on it goes too). An empty island offers "Plant a tree on …", and the form opens on that island.
- **A chat:** the person's "chats" sheet → the dots on a chat → Delete, or Cancel for one that is coming up. Plan ahead has the same Cancel for a booked chat, and a long press on a Chats row offers it too.
- **Reset sample data** (JY menu) asks before it replaces the forest.

A save or a delete shows a line at the bottom with Undo for five seconds, which puts the whole forest back as it was. (Deleting a chat from the person's chats sheet has no such line, because the sheet covers it.)

## Design checklist

`docs/design-checklist.md` holds the three lists the UI is checked against (practical tips to follow, and two lists of tells to avoid), with how each applies here. The 2026-11-25 pass changed the palette from cream to green-tinted neutrals, layered the shadows, made running text regular weight, removed dot separators, the sparkle icon and the italic serif, grouped list rows on shared surfaces, and gave empty states an action.

Every list draws a person with the same `PersonRow` (tree, name, one line of detail, a value over its state at the far end, no chevron), and Water and the person page each open with one big number. Debug builds take launch options for opening a screen without tapping, for example `xcrun simctl launch booted com.jasonyan.forest -startTab water` or `-show island:Clubs` (`DebugLaunch` in `ForestApp.swift`).

## Since 2026-11-30

- **Calendar:** chats booked from Water are also written to the phone's calendar with EventKit (add-only access). That is Apple Calendar, and Google Calendar when that account is added to the phone. Forest cannot remove an event later.
- **Contact details:** a person can have a phone number and an email; the message button on their page offers Message, Call and Email.
- **Water this week** can take anyone by hand (the + button), whatever state their tree is in.
- **Tab bar:** Forest, Chats, Water, Plant: four equal tabs in one capsule of Liquid Glass.

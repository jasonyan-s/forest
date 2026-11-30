# Design checklist

Three lists Jason gave on 2026-11-25 (screenshots of short videos: "20 Practical Design Tips", "20 reasons why your app looks vibecoded", "20 AI Design Slop Indicators"). Check any new screen against them. The notes say how each applies to this app.

## Do: practical tips

1. Left-align long text.
2. Text fills about half the button. `BigButton` is 46 pt for 16 pt text; chips are 36 pt for 14 pt.
3. Keep body text regular. Every running-text style is Instrument Sans Regular; a view asks for a weight when it needs emphasis.
4. Tint your greys. Neutrals carry the pine hue (150°): `paper`, `surface`, `sunken`, `hairline`, `ink`, `secondary`.
5. Keep Delete far from Save.
6. Tight headline line height. Fraunces styles use `.leading(.tight)`.
7. Layer your shadows. Use `.lift(...)`: a tight contact shadow plus a wide faint one, both tinted with ink.
8. Use sentence case.
9. Tint text on colour. `onAccent` is a green-tinted white, `onThirsty` a dark amber.
10. Align on the baseline when sizes differ in a row.
11. Labels, not placeholders. Every field has a label above it.
12. One hue per colour. UI greens sit on 150°, leaf and map greens near 110°, blues on 206°.
13. More padding on the sides than top and bottom.
14. Say what buttons do ("Add island", "Back to this week"), not "Done" or "OK".
15. More space above a heading than below it. `SectionTitle` adds it.
16. Mute colours in dark mode. Dark mode is not designed yet.
17. Right-align numbers in rows.
18. Gap between small things is about the small text's height.
19. Add an action to empty states (plant a tree, debrief a chat).
20. Bigger landing page calls to action. No landing page here.

## Avoid: looks vibecoded

Purple-to-blue gradients, gradient hero text, emojis in headings, Inter everywhere, coloured border cards, glassmorphism cards, low-contrast dark mode, three icon boxes in a row, a badge above the headline, Lucide icons everywhere, untouched shadcn UI, fade-in on scroll, cursor-following beams, buttons that fade on hover, inconsistent spacing, em dashes everywhere, generic buzzword copy, serif italic accents, Space Grotesk with Instrument Serif, grain over a gradient.

## Avoid: AI design slop

Arrows on every button, little dots between words, overused eyebrows, cream backgrounds, one italic word in the headline, sparkle icons, everything in a card, the word "quiet", numbered sections, pulsing green dots, blurry glows behind the hero, Instrument Serif, coloured left borders, three icon cards in a row, pills above the headline, the word "real", made-up stats, two-word sentences, sections fading on scroll, dithering.

## How this app answers the avoid lists

- No dot separators in the UI, and no comma swapped in for the dot either (Jason, 2026-11-25: "i dont like how you just replaced tiny dots with commas"). A dotted line is several facts crammed into one string, so fix the cramming:
  - make the facts separate pieces of text, told apart by position, colour or weight ("18 people on 5 islands" beside a "5 need water" link; a time in ink before the place in grey; a date at the far end of the row);
  - or say it as a phrase ("1 of 6 needs water", "Coffee with Daniel on Tue, 24 Nov at 1:13 pm", "Software Engineer at Stripe, New York");
  - or drop what the row already shows (a tree shows health, so its caption says only "Last chat 5 wks ago").
  Commas stay only where ordinary writing has them: dates and place names.
- No cream: the page is a green-tinted off-white, cards are white.
- No sparkle icon and no italic serif; quotes are upright body text.
- A card is for one thing you can pick up (a leaf, a person's summary). Lists of rows share one surface (`RowGroup`).
- No stat tiles and no row of icon pills: island facts are a sentence, the person page's three counts are words.
- Person rows carry no chevron. The whole row opens the person, and the far end is for what the row has to say. Chevrons stay only on the few link rows that are not a person ("See all Health leaves"). Buttons carry none.
- The only gradients are the fades that hide islands sliding under the Forest and Paths headers when zoomed.

## One person row, one big number (Jason, 2026-11-26)

- **One row everywhere.** `PersonRow` draws every person on every list: a 36 pt tree, the name, one line of detail, and at the far end a value with its state under it.
  - Island, search, the person picker and the Paths card: role (or the matched line), then "7 wks" over "Withering".
  - Chats, coming up and earlier: what and where, then the date over the time or the leaf count.
  - Water: what to open with, then "7 wks" over "Withering" (or the day over the time once a chat is booked), then the tick.
  - Needs a debrief: the far end holds the Debrief button, so the row says only what the chat was.
  - Do not build a person row by hand, and do not add a chevron, a third line or a second tree size.
- **One hero number per screen, where the screen has one.** Water opens with how many trees need water. A person's page opens its card with how long since you spoke. Both use the `number` style (24 pt, the UI face, semibold) with plain words under it in grey. A screen that is a map or a form has none.

## Edit and delete (2026-11-26)

- Edit and delete sit under `MoreMenu` (three dots) at the top of a page or sheet, never beside the main action at the bottom (tip 5).
- Deleting a person, leaf or island asks first, in a dialog whose buttons say what they do ("Delete leaf"). A chat is removed from its own menu without a second question.
- A form that edits a copy must not hand its fields a force-unwrapped binding to that copy: clearing the copy on save crashed the leaf editor (found by tapping, 2026-11-27). Use a binding that falls back to a spare value.
- A control smaller than 44 pt gets `.tapArea(...)` on its label, which widens the touch area without changing the look.

## 20 principles of UX and animation (Jason, 2026-11-29)

A fourth list, from a screenshot of a short video ("20 Principles of UX & Animation"). The first twelve are the animation principles, the rest are UX laws. Motion here is for feedback and for showing what changed, never decoration, and all of it stops or reduces to a fade with Reduce Motion on.

Animation
1. **Squash and stretch.** A pressed button squashes flatter than it narrows and springs back (`PressStyle`). The tree in the save confirmation lands squashed and springs up (`ToastView`).
2. **Anticipation.** That tree's squash is the wind-up before it stands. Nothing else winds up; controls respond at once.
3. **Staging.** One thing has the focus: Paths dims everything but the tapped branch, a sheet dims the page under it.
4. **Pose to pose.** A tree moves between its four states (sapling, healthy, thirsty, withering) with a spring, not a cut.
5. **Follow through.** Springs overshoot and settle: trees growing in, buttons releasing, the confirmation tree.
6. **Slow in and slow out.** Every move is a spring or an ease, never linear.
7. **Arcs.** A new leaf flies from the bottom of a person's page up to their tree on an arc, turning as it goes (`ArcFlight`). Nothing else travels.
8. **Secondary action.** Islands bob slowly over their shadows, out of step with each other.
9. **Snappy timing.** Responses to a tap take 0.1 to 0.45 s.
10. **Exaggerated feedback.** A save says so: a line at the bottom ("Daniel's tree grew a leaf") with the tree, a success haptic and Undo. A delete gets the same line ("Deleted Ravi") with Undo. Ticks and picks give a selection haptic, deletes a warning one (`Haptic`).
11. **Solid drawing in 3D.** Islands are isometric slabs with a lit and a shaded edge and a ground shadow.
12. **Overall appeal.** The trees and leaves are the appeal; the chrome stays plain.

UX laws
13. **Fitts's law.** The most used actions are big and near the thumb: the raised Water tab, full-width buttons at the bottom.
14. **Bigger hit areas.** Anything under 44 pt is widened with `tapArea` without changing its look.
15. **Hick's law.** Few choices at a time: five tabs, three island kinds, three or four rhythms, one main button per screen.
16. **Miller's law.** Lists are chunked: Chats in three sections, people grouped by island, a person's facts as three counts.
17. **Doherty threshold (respond within 0.4 s).** Taps respond at once; the one slow step, the on-device model sorting a debrief, shows a spinner and a way back. Working out where the islands go happens off the main thread, so the page answers at once and the islands settle in when the answer arrives.
18. **Postel's law (be forgiving with input).** Search ignores case and stray spaces; names and island names are tidied (`String.tidied`); a tree needs only a name; an introducer can be picked from a suggestion or typed freely.
19. **Jakob's law.** Standard iOS parts where one exists: tab bar, back button, sheets, menus, confirmation dialogs.
20. **Frequency of use.** What you do most is closest: Water in the middle of the tab bar, Debrief at the bottom of a person's page. Edit and delete, which are rare, sit behind the three dots.

## Trees, legend and Undo (Jason, 2026-11-29)

- **Eight kinds of tree** (oak, pine, cypress, acacia, palm, willow, baobab, cedar; four until later the same day), mixed by default and choosable in the Plant and Edit forms. The kind means nothing about the person. Bare and sapling trees look the same for every kind.
- A leaf on the big tree must sit on that kind's crown: each kind has its own four leaf places in `LeafSpots` (`Components.swift`), shared by the person page and the map.
- **The legend sits at the top**, under the search row on Forest and at the top of the island's panel.
- **Undo, not "are you sure" alone.** Saves and deletes show a line with Undo for five seconds. Deleting a person, leaf or island still asks first.
- A leading number looks the same everywhere: 24 pt semibold, centred, with its words under it (Water's count and the person card's "2 weeks"). It was left-aligned on Water at first; Jason asked for centred to match.

## Side margins, leaves, search fade (Jason, 2026-11-29)

- **Step for every screen: check the left and right margins.** Content sits 28 pt in from each edge of the screen (`Theme.gutter`; 16 at first, then 20, then 28 after Jason saw it on his phone), on every screen, so titles, fields, cards and buttons share one left edge and one right edge. A full-width white field or card is what makes a thin margin look cramped, so look at forms and lists first. Nothing but the map, a horizontally scrolling row of chips and the tab bar runs to the edge.
- **A leaf on a tree has a white edge** all the way round, like a sticker (`LeafIcon(edge:)`). Most leaves are green and so is the crown.
- **The Forest map's trees carry their leaves too**, one per kind of leaf, up to four, in the same places as on the person's page (`TreeView(leaves:)`). The small islands on Paths do not; a leaf there would be a speck.
- **No fade over a control.** The header's fade into the map is switched off while searching, where it washed over the first row of leaf pills.
- **A toggle button says what a tap does.** The leaf sheet's button reads "Bring up next chat", then "Remove from next chat" (it read "On your list for next chat", which Jason could not parse).

## A debrief keeps everything said (2026-11-29)

- **One leaf per thing they told you.** The model is asked for every separate subject, not the single most useful one; the review screen shows one card per leaf, each with an x. Nothing the student said is dropped without them seeing it go.
- **What you will do is a next step, not a leaf.** "I should send him the article" becomes the step "Send him the article".
- The rules fallback follows the same two rules, so a phone without Apple Intelligence behaves the same way.

## Larger text sizes, launch, icon (Jason, 2026-11-30)

- **Step for every screen: look at it with the text size set larger** (extra-large and the largest the app allows), not only at the standard size. Jason's own iPhone uses a larger size.
- **Nothing may insist on one line across the screen.** A row that cannot shrink or wrap (the legend's four words) pushes its whole page wider than the screen, and the side margins vanish. The legend stays on one line (Jason: two rows "looks whack"): it is held at the standard text size and its words shrink on a narrow screen.
- **Labels that share a row stay one size and one line.** The closeness and tree pickers stop growing at the standard text size; a name in a row shrinks a little before it is cut off.
- **Nothing arrives from a corner.** Islands are not drawn until they have a place, then fade in there. The bobbing starts after they are still.
- **App icon:** one healthy oak on an island, from the app's own shapes and colours (`tools/make_icon.swift`).
- **A header title never breaks mid-word.** A title beside buttons is one line and shrinks to fit ("Recruiting" wrapped to "Recruitin / g" at a larger text size).
- **A map page is one colour edge to edge.** The island page has no box round the island; the whole page is the map's green, like Forest and Paths. A box of one colour inside a page of another leaves a band at the sides.
- **Check transitions frame by frame, not only the screens at rest.** While an island zooms open, the page underneath shrinks and whatever is behind it shows round the edges; it was the system's white. `Backdrop` paints the window and navigation stack the map's green.

## Feedback round (Jason, 2026-11-30)

- **One list of talking points** in Plan ahead; what you take shows on a **Next chat card** on the person's page, not as tags on leaf cards.
- **The legend is behind an info button**, bottom right of the map and of an island. (It was a pill at the top; Jason: it looked like a button.)
- **"N need water" is red** (`Theme.alert`), as is a needed field's star. Red no longer means only "record".
- **A needed field carries a red star**; the main button stays dim until they are filled.
- **A row of counts never shows a zero.** "0 chats, 0 leaves, 0 to do" on a new tree said nothing and opened nothing.
- **A value never stands alone without its sentence.** "Design club mixer" became "Met at Design club mixer".
- **A pinch must never open what is under the fingers.** Drag and pinch on the map are one high-priority gesture.
- **Every pushed page goes back with a swipe from the left edge.**
- **The tab bar is one capsule of Liquid Glass with four equal tabs** (Forest, Chats, Water, Plant). No tab is raised, bigger or a different colour; the one you are on has a tint that slides to it, and Water carries a small count. (A first version kept a raised blue Water button off-centre; Jason: "remove the blue water as main".)
- See also `ios-native-design.md` for the iOS Native Design guide and where Forest does and does not meet it.
- **Islands can be rearranged:** hold one to lift it, drag, let go. A plain drag never moves an island; it pans the map when zoomed in.
- **Recording shows three moving bars** on the red button, the usual sign for sound being taken in.
- **Any "pick a person" list has search**, and a way to plant someone who is not in it.

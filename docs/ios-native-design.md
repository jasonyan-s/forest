# iOS Native Design (Jason, 2026-11-30)

A guide Jason pasted on 2026-11-30 with no words of his own. Goal: every screen should feel like Apple built it:
calm, clear, fast and predictable; when in doubt, do what the system apps do. Use it as a fifth checklist next to
`design-checklist.md`. Where it disagrees with something Jason has said about this app directly, his direction wins;
those cases are listed at the end.

## Review checklist (run after every screen)

- One clear primary action; hierarchy readable at a 2-second glance
- Only system text styles; spacing on the 8 pt rhythm (4, 8, 12, 16, 20, 24, 32, 40)
- Works in Dark Mode and at the largest Dynamic Type size
- All tap targets at least 44 pt
- Every state change animated with a spring; nothing linear; nothing over about 0.45 s
- Reduce Motion respected
- Loading, empty and error states exist
- System gestures still work (edge swipe back, swipe to dismiss sheets, swipe actions)
- VoiceOver labels on icon-only buttons
- Scrolling stays smooth with real-sized data

## The rest of the guide, in short

- **Before code:** one sentence for the screen's purpose, one primary action, the hierarchy as a list, the native container first.
- **Type:** hierarchy by weight and colour before size; at most three levels of emphasis; let text wrap before it truncates.
- **Layout:** group related things tightly, separate groups generously; one leading edge; primary action in thumb reach, destructive actions away from it.
- **Colour and materials:** semantic colours; one accent for things you can tap; system materials (Liquid Glass on iOS 26) for bars and floating controls; SF Symbols.
- **Motion:** springs (.smooth, .snappy); 0.2 to 0.45 s; motion explains where something came from or went; gestures follow the finger; a pressed state on every button; haptics for outcomes, not every tap.
- **Feedback:** answer every touch within about 100 ms; never a blank screen; errors say what happened and what to do next.
- **Interaction:** standard patterns (sheets, confirmation dialogs, context menus); progressive disclosure; verbs for actions; destructive actions confirmable or undoable.
- **Performance:** lazy stacks for long lists; heavy work off the main thread; stable identifiers.

## Where Forest stands (2026-11-30)

Met: 44 pt targets; springs and a pressed state on buttons; Reduce Motion; VoiceOver labels on icon buttons; edge swipe back
(switched back on today); confirmation dialogs and Undo for destructive actions; a Liquid Glass tab bar and info button;
island layout computed off the main thread; empty states with one action.

Not met, and why:

- **Only system text styles.** Forest uses its own two typefaces (Fraunces, Instrument Sans) through its own scale. Each style is tied to a system style, so it follows the phone's text size.
- **16 pt margins.** Jason asked for more, twice; the margin is 28 pt on every screen.
- **Dark Mode and semantic colours.** The app is locked to light and uses its own palette; dark values exist but the dark screens were never designed.
- **Largest Dynamic Type size.** Text stops growing at the largest standard size; the accessibility sizes break the map's labels.
- **Nothing over 0.45 s.** A new leaf's flight to the tree takes 0.9 s, and the islands bob on a slow loop.
- **Native containers.** Pages draw their own headers and hide the system navigation bar; lists are stacks of rows in cards, not `List`.
- **Skeleton loading.** Waiting on the model shows a spinner with words, not a redacted placeholder.
- **Never colour non-interactive text with an accent.** "1 of 6 needs water" on an island is red and is not a link (Jason asked for red).

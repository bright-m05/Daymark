# 1.5.0 native migration acceptance

## Scope
The user approved stopping HTML UI iteration and porting it to native on 2026-12-04. Local profile/backup scope remains in force. No cloud authentication added. Critical/important issues are fixed; minor aesthetics are reported rather than endlessly iterated.

## Business verification
Swift 6.2 Linux: 30 tests pass, including date-only midnight, exact minutes/decimal formatting, annual solar/lunar recurrence and leap cases, child freezing/editing, ordering, independent widget profiles, backup merging and damaged-file protection.

A new regression test reproduced a crash when an editable chapter name contained Int.max. Strict positive sequence parsing and overflow-safe fallback now pass, including collisions and unrelated numeric names.

Other important corrections:
- Chapter rows open frozen details, with a separate edit action. Delete returns to the parent rather than an orphan screen.
- Counter schedules align to whole minutes.
- Compact precise values retain hours/minutes; precise editor height reserves space.
- Archived count/date use saved values and timezone.

## Native rendering
Shared CalendarBookView serves app editor/details and WidgetKit. Native fonts, date pickers, PhotosPicker, navigation and meaningful haptics retained. Paper palette, pixel number paths, hatched brand mark, theme assets, compact previews and ruled settings follow the approved HTML proposal. App icon redrawn with deterministic vector paths as opaque 1024px sRGB assets (standard/dark/tinted); system supplies the outer mask.

## Evidence still being collected
macOS CI build, UI functional tests, actual simulator screenshots, screenshot review and IPA checks are pending until run links/results are recorded below. The DEBUG acceptance gallery renders the same SwiftUI component, but is NOT itself a WidgetKit host. Do not claim it proves extension installation or signed-device operation.

## Known minor / deferred findings
- Homepage focus event also has a list row so all events keep swipe actions; section count needs reconciliation with this repetition.
- Tiny theme previews show the complete face scaled down rather than numeral-only artwork.
- Native sheets and pickers differ from HTML dialog styling.
- Activity and archive endpoint glyphs currently share a solid mark.
- Calendar artwork does not yet fully enlarge with accessibility text size; screen forms can grow/scroll.
- Large backups have a 50MB asset budget; capacity error copy is generic.
- Failed backup restore can leave unreferenced image files, without overwriting valid event data.
- Deleting default widget day chooses first underlying event, not necessarily first pinned event.
- Live exact timestamps are stored as local civil times; cross-timezone interpretation remains unspecified.
- Two widgets using the same display profile share display selection; different profiles remain independent.

## Device-only checks
SideStore signing/App Group access, renewal survival, actual haptic hardware, VoiceOver, Dynamic Type and WidgetKit tinted modes need a real iPhone. Simulator compilation and static captures cannot certify them.

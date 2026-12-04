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

## Final evidence
- Release build [47300955427](https://github.com/bright-m05/Daymark/actions/runs/47300955427), commit e880e29: success, app and extension1.5.0(4), minimum iOS26.0. IPA ZIP integrity and SHA256 verified: `07a286457e8b3569a3ca00275380cfa1ccaffa119c4f91076334220fa3a63896`.
- Full UI run [47294193555](https://github.com/bright-m05/Daymark/actions/runs/47294193555): five methods passed; two failed and were subsequently corrected/retested. No claim that this full run was green.
- Targeted run [47300426192](https://github.com/bright-m05/Daymark/actions/runs/47300426192): visual hierarchy/long names/filter/pin/navigation/accessibility text method passed. Widget test still failed on system button label and was corrected.
- Final widget run [47303470544](https://github.com/bright-m05/Daymark/actions/runs/47303470544), commit97a3524: **two methods passed, zero failures**. Configuration create/edit/process restart/re-edit, and actual Home Screen WidgetKit installation with saved event content both passed.
- All eight acceptance methods therefore have passing evidence across these scoped runs; the optional remote-session test is deliberately outside acceptance. Latest changes after e880e29 affect tests/CI only.
- Core30/30 passed on Swift6.2 Linux and macOS CI. Release compilation succeeded. Separate final read-only data-path review found no new high-priority data-loss defect.
- Actual screenshots and gallery: `build/acceptance-1.5.0/screenshots.html`; originals retained under preview directories. `native-shared-*` images are DEBUG gallery renders of the production SwiftUI component, not WidgetKit host proof. `widgetkit-home-system-small.jpg` is the actual system host and demonstrates saved data access on the simulator, not SideStore signing.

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

## Independent native screenshot review (2026-12-04)
A fresh-context reviewer inspected all 50 native JPGs from full preview run47294193555, including all calendar densities and five widget themes. The unchanged evaluation prompt gave no target score or earlier criticism. Score: **7.4/10**. The reviewer found no visible severe obstruction or unreadable essential control. Static screenshots do not prove interaction or WidgetKit hosting.

Prioritized minor findings, intentionally deferred per the user's instruction:
1. Homepage Other count excludes the focus event while the list repeats it; this can mislead despite preserving swipe actions.
2. Compact exact-time layout truncates long names and aligns them with the time line; full name remains available in editing.
3. Some captions and field labels have weak contrast on paper background.
4. Theme thumbnails miniaturize unreadable text; labels and large preview remain legible.
5. Empty state uses a generic calendar symbol rather than the brand hatch mark.

Kept strengths: pixel numerals, restrained blue graph paper, warm paper palette, baseline day unit, monospaced origin dates, deep green solid theme. No claim that the former 8.5 visual target was reached: the user explicitly ended the aesthetic iteration and requested only severe corrections during native migration.

## Requirement evidence matrix
| Rule | Evidence |
|---|---|
| Date-only records increase at local midnight | `recordChangesAtMidnight`, `civilDaysIgnoreDSTAndLeapYearClamps` |
| Countdown Today holds until midnight, then annual rollover | `countdownHoldsTodayUntilMidnight`, `lunarAnnualUsesLunarNewYearAndHoldsToday` |
| Exact minutes, one decimal, omit .0 | `preciseUsesElapsedTimeAndSuppressesZeroDecimal`, `preciseMinuteBoundariesDoNotLoseAMinute` |
| Lunar yearly and leap-month handling | `lunarAnnualUsesLunarNewYearAndHoldsToday`, `lunarLeapMonthFallsBackToRegularMonth` |
| Children freeze, remain editable, preserve timezone | `chaptersFreezeAndHaveSequentialNames`, `renamingChapterPreservesFrozenValueAcrossTimezones`; native child detail/edit/relaunch flow |
| Pin/order | `orderingKeepsPinnedSeparateAndStable`; native swipe pin regression |
| Profile, chapters, images survive backup | `backupRoundTripsProfileChaptersAndImages`, merge and corruption protection tests |
| Multiple widget profiles preserve independent display | `widgetProfilesKeepIndependentDisplayState`; native configuration relaunch flow |
| App/extension can share stored data | `appWriteCanBeReadBySeparateWidgetStore`; actual WidgetKit run reported separately |
| Existing web backups import | `webBackupImportsChaptersStyleAndProfile`, `webCategoriesAndLegacyChapterNotesSurvive` |
| Shared visuals across editor/detail/widget | 20 actual native gallery screenshots plus application pages; independent screenshot review |
| Native icon | Built standard/dark/tinted 1024×1024 RGB images; deterministic vector source |

These are representative named checks, not a claim of exhaustive device compatibility. Scroll/drag feel, VoiceOver speech, real haptics and signed-device widget access are separate from static screenshot acceptance.

## Supplemental screenshot review
A separate fresh-context review inspected 10 additional screens (18–20 and30–36), score6.5/10 for that subset. Main concerns: homepage repeated event, widget setup instructions dominating saved configurations, weak field-label contrast, and accessibility-size hierarchy. These are recorded as deferred polish.

Two suggestions conflict with explicit product rules and are not adopted: enlarging Today beyond20pt; displaying hours/minutes instead of Today on the countdown target date. The unchanged preview when toggling precise mode on that date is correct business behavior, not evidence of a broken toggle. Large-text title wrapping also conflicts with the earlier single-line/truncation rule; no unilateral requirement change is made. Static review feedback is evaluated against product requirements rather than implemented blindly.

## Additional functional defect caught during acceptance
Configuration test47298151175 failed after relaunch: tapping the saved edited profile opened a new `小组件_2` draft. The previous boolean sheet plus separately selected profile could present stale nil payload on its first edit. Commit e880e29 replaces that pair with one Identifiable route carrying the selected profile, and a fresh editor identity. This is a functional correction, not aesthetic iteration. Version incremented to1.5.0(4); unchanged create/edit/relaunch assertions are rerun in47300969624.

Process correction: shared-component screenshots and core persistence tests did not expose this presentation-state defect. End-to-end creation, edit, process restart and first re-entry were necessary; the new test is retained permanently.

## Final targeted data-path review
A separate read-only review rechecked editor/detail/store/widget routing after the port and found no newly introduced, demonstrable high-priority data-loss or wrong-save issue. New/edit/archive IDs, frozen child updates, cancel-before-save, parent preservation on child deletion, and save-to-disk-before-replacing-memory were checked. This does not replace UI or signed-device testing.

## Final system-host screenshot review
A third fresh-context reviewer inspected the six remaining screenshots including actual Home Screen WidgetKit, system picker, accessibility themes and configuration re-entry. Score6.8/10 for this subset. Suggestions concern hierarchy, configuration labels and guide density, not further feature changes. System-generated controls/backgrounds were excluded. The test event names are intentional fixtures; app-only test locale arguments explain Chinese app screens versus English system/widget locale. The shipped widget uses the saved language preference (or its system locale), so screenshots alone are not evidence of failed language persistence. Retain five themes and the20pt Today rule rather than adopting conflicting redesign suggestions.

# 2026-12-05 acceptance (in progress)

Target: native iOS 1.6.0 (6). No completion claim until actual Xcode build and simulator checks finish.

| Requirement | Implementation | Runtime evidence |
| --- | --- | --- |
| Separate homepage calendar/list; remove excess gap | standalone List rows, explicit divider | pending |
| All themes allow text colors; recognizable classic calendar | shared CalendarBookView + foregroundOverride | core migration/default tests passed; screenshot pending |
| Exact-time defaults to one-line day/hour/minute | shared calendar and widget defaults | core tests passed; screenshot pending |
| Direct child editing, empty state icon + invitation | DayDetailView routes to ChapterEditorView | pending |
| One separator between appearance rows | one PaperGroup | pending |
| Main-area gestures, cancel/complete and dirty draft safety | MainAreaPan + SecondaryScreen | pending |
| Drawer boundary, 2.5-degree tilt, whole-card paired transitions | HomeView | pending |
| Shared avatar movement and photo picker | shared overlay + anchor slots | pending |
| Default day belongs to widget page | picker in SharingStatusView | pending |
| Widget list heading and day/format summary | shared SettingsRow subtitle | pending |
| Plain terminology, no acceptance labels in samples | app/intent labels + UI fixtures updated | source search and Swift parse passed |
| Widget tap opens displayed day; empty/stale opens widget page | widgetURL + onOpenURL | pending |
| Updated screenshots and IPA | GitHub Actions | pending |

Local: 36 Swift core tests passed on 2026-12-05. Swift syntax parse passed. These do not prove SwiftUI typechecking or runtime correctness.

Cancelled scope: desktop tap-to-toggle, superseded by direct navigation at user request.
Physical-device-only acceptance: SideStore install/renewal, entitlement handling after re-signing, tactile haptic feel. No simulator result can establish these.

## Verification updates

- Production build 47465073096 succeeded for f9ae9b3. IPA ZIP integrity, both app/widget versions (1.6.0/6), and published SHA256 were checked locally.
- Independent code review found dirty editor deep-link loss, missing widget-editor discard protection, and URL/card-animation race. These were addressed in f9ae9b3; runtime tests remain pending.
- Minor existing issue retained for reporting: Home filter heading counts “Other” excluding the focus day, but the following list still includes that day (DayDashboard.swift / DaysListView).

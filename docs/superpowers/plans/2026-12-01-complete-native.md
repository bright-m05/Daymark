# Complete local Daymark Implementation Plan

> Implement inline with superpowers:executing-plans; final independent review.

Goal: deliver the previously agreed native local Daymark, verified by GitHub Actions screenshots and builds.
Architecture: SwiftUI + shared WidgetKit views, Codable core with versioned persistence and portable backups. Local profile only, no login/cloud service (user confirmed December 1).
Spec: ../../design.md plus conversation refinements. Latest instruction removes the phase-two implementation gate, but real SideStore validation remains required before claiming device compatibility.

## Constraints and rulings
- iOS 26, free public standard GitHub Actions runners; no local VM builds or screenshots.
- Preserve original web app. Work only in the existing isolated native repository, new codex/native-complete branch; no extra checkout needed.
- Chinese and English, dark/light system appearance, shared header/form/calendar typography.
- No reminders, no fake authentication; local profile and full backups.
- Annual lunar recurrence uses selected lunar month/day, fallback to regular month when leap month absent; missing day 30 clamps to last day, explained in UI.
- Sources of truth: Gregorian civil date representing selected day + solar/lunar display/recurrence choice. Never reinterpret stored civil year using user's calendar preferences.
- App usable offline even without group entitlement. Explicit local fallback, widget status remains honest; migrate local data only into an empty shared container.

## Review focus
- Old schema migration preserves all events and settings; higher schema rejected.
- Lunar New Year, leap month/day, DST, midnight, precision and annual today state.
- Chapter end before start rejected; frozen values stable after reopening; rename and delete parent behavior.
- Backup corruption, unsafe asset names, huge images, merge ID collisions and replacement cancellation.
- Gesture cancellation, primary vs secondary navigation, long text and dynamic type.

## Tasks
- [x] Core: add calendar style, appearance, chapters, preferences, schema migration; failing tests then implement counting, order and archive operations, backup validation/merge.
- [x] Storage: local fallback and shared publication, photo assets, safe restore/import/export and profile edits.
- [x] Shared design: calendar 5 themes, tokenized typography/spacing, shared header/forms, localized copy.
- [x] UI: primary sidebar, home, organize, detail/chapters, editor/info-style toggle, local profile, language preview, about/widget guide, backup page.
- [x] Widget: shared appearance, per-instance detail mode and AppIntent toggle, missing-photo fallback, timeline boundary refresh.
- [ ] CI: build tests and simulator; UI flow tests + screenshots through XCUITest, light/dark and representative pages; device build + IPA artifact.
- [ ] Review and fixes; download and inspect screenshot artifacts; update README/development ledger with evidence and remaining true device checks.

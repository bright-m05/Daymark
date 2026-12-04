# Native design migration Implementation Plan

**Goal:** Validate existing local-first business rules, port the approved HTML study to SwiftUI/WidgetKit, build and review real simulator screenshots.
**Architecture:** Retain DaymarkCore and durable DayStore. One native design system, CalendarBookView and top bar shared across every host. UIKit/SwiftUI own input, navigation and accessibility.
**Tech Stack:** Swift 6, SwiftUI, WidgetKit, XCTest, GitHub Actions macos-26.
**Spec:** ../design/motion-study/native-contract.json, ../AGENTS.md, existing README and user decisions in this conversation. User explicitly approved migration and CI screenshots on 2026-12-04.

## Constraints and review focus
- Local profile and complete backups; no new cloud or account service.
- Date-only changes at local midnight; exact time uses elapsed minutes; annual countdown remains Today for its entire target date.
- Archive freezes old period, sequential child names, editing and backups preserve data.
- Shared top bar 56, actions44, body16, support14, caption12; drawer resting tilt2.5 degrees.
- Preserve five themes and independent widget display; no promise of per-minute background refresh.
- Fix critical/important failures; record minor visual issues without another aesthetic redesign.

## Tasks
- [x] Audit core requirements; regression tests for confirmed bugs, watch fail then fix and rerun.
- [x] Port shared visual components, homepage and details; keep production data bindings and native controls.
- [x] Port editor and settings screens to shared style and compact calendar density.
- [x] Extend real native screenshot coverage to all relevant screens, states and shared widget renderings; distinguish extension runtime tests from in-app component gallery.
- [x] Run core suite and CI iOS builds/UI tests; inspect artifacts and independently review screenshots.
- [x] Fix severe findings, report minor findings and platform validation limits; deliver IPA/screenshots.

## Progress / rulings
- Existing repository native/ is clean on codex/native-complete; use a dedicated codex branch in that checkout, preserving root HTML work.
- Existing HTML/native contract is the accepted scope. No additional approval gate or new design exploration is required.
- Core audit complete: 30/30 tests pass, including red-to-green Int.max chapter-name crash.
- Native visual port implemented; child detail/precise compact/archived timezone/delete flow corrected after independent code review.
- First CI exposed SwiftUI type-check complexity; split CalendarBookView into named subviews and reran. Native acceptance remains pending actual CI results.
- User added icon request: redrawn reference hatch square in1024px opaque sRGB, standard/dark/tinted variants.
- First native build succeeded: run47291121837 (48d6006), locally verified version1.5.0, iOS26 and SHA256; icon3variants actual1024RGB.
- First UI run47291127088:7 tests/3 failures (settings old heading; focus button AX lookup; widget setup localized title).45 named native screenshots extracted to build/acceptance-1.5.0/review-r1. First4 functional/visual tests passed. Native actual WidgetKit host test did not reach SpringBoard yet.
- Fix pass34d88bc: restore Choose language heading; stable default-widget ID; explicit focus button trait plus scoped return-to-top; dismiss iOS keyboard first-use tutorial during screenshot capture; correct new-event exact-time default to now; replace faulty boolean hatch paths with explicit clipped polygons; child editing respects saved timezone. Native version1.5.0 build2.
- Build47294188783 succeeded. Final UI run47294193555 in progress. Older c1a0bd4 preview47291915478 failed with pre-fix test issues; no need to re-download unless diagnostic gaps.
- Await final UI evidence, all-page independent screenshot review, only severe fixes, final package download and report. No aesthetic threshold applies after user stopped HTML UI/UX iteration.
- Native review:50 screenshots independently scored7.4/10; no visible severe obstruction. Minor issues recorded without redesign.
- e7ef602 release build47298138109 succeeded; app/widget1.5.0(3), iOS26, IPA ZIP/hash validated. Core30/30 on macOS and Linux.
- Regression run47297167098 confirmed focus navigation/pinning/detail and accessibility home; failed later because lazy accessibility theme grid requires scroll. Widget picker registered Daymark but label is a non-hittable remote view; switch to observed result cell bounds. ae70d81 targeted rerun47300426192.
- Configuration run47298151175 exposed real edit-sheet bug after relaunch: existing profile opens as new default. Fix in progress; keep persistence assertion unchanged. All prior create/edit/save steps succeeded, screenshots30–36 obtained.

- Final widget run47303470544:2/2 passed, zero failures. Actual Home Screen reads saved default event; configuration create/edit/relaunch complete. Home/a11y regression passed47300426192. All8 UI methods have scoped passing evidence. Release1.5.0(4) verified; final artifact/report and screenshot review complete subject to documented real-device limits.

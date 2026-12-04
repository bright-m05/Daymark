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
- [ ] Audit core requirements; regression tests for confirmed bugs, watch fail then fix and rerun.
- [ ] Port shared visual components, homepage and details; keep production data bindings and native controls.
- [ ] Port editor and settings screens to shared style and compact calendar density.
- [ ] Extend real native screenshot coverage to all relevant screens, states and shared widget renderings; distinguish extension runtime tests from in-app component gallery.
- [ ] Run core suite and CI iOS builds/UI tests; inspect artifacts and independently review screenshots.
- [ ] Fix severe findings, report minor findings and platform validation limits; deliver IPA/screenshots.

## Progress / rulings
- Existing repository native/ is clean on codex/native-complete; use a dedicated codex branch in that checkout, preserving root HTML work.
- Existing HTML/native contract is the accepted scope. No additional approval gate or new design exploration is required.
- Core audit complete: 30/30 tests pass, including red-to-green Int.max chapter-name crash.
- Native visual port implemented; child detail/precise compact/archived timezone/delete flow corrected after independent code review.
- First CI exposed SwiftUI type-check complexity; split CalendarBookView into named subviews and reran. Native acceptance remains pending actual CI results.
- User added icon request: redrawn reference hatch square in1024px opaque sRGB, standard/dark/tinted variants.

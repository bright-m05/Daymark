# Native interaction revision Implementation Plan

**Goal:** Implement the user's five annotated screenshots and explicit interaction corrections.
**Architecture:** Keep shared CalendarBookView and top bars; centralize gesture/card/avatars in the native navigation host; retain durable core storage and transactional drafts.
**Tech Stack:** SwiftUI, UIKit gestures/transitions, WidgetKit, XCTest, GitHub Actions macOS.
**Spec:** User's 2026-12-05 message and five annotations; original HTML motion in prototype/app.js and components/gesture-motion.js.

## Constraints
- Shared styles across all surfaces, Today20pt without decorative mark; App icon stays.
- Classic red header / warm paper page; color overrides for every theme must survive backup and preserve legacy defaults.
- Precision defaults on for newly enabled exact times; preserve explicit user display selection. Full duration stays on one line.
- Main-area right drag opens drawer on primary pages or pops secondary; left drag closes drawer. Do not hijack scroll, row swipe actions, editing or native pickers.
- Retain dirty-form cancellation, sidebar2.5degree tilt and 480ms card transitions; whole-card outbound/inbound pair; avatar moves continuously between anchors.
- Sidebar retains original vertical position. User clarified the red stroke marks the desired left edge of the right card; reduce drawer travel to0.72 screen width (2.5degree tilt places the edge near the drawn slanted line).

## Tasks
- [ ] Shared calendar, theme color controls and exact-time defaults, with migration/default regression tests (calendar_revision).
- [ ] Whole-card transitions, custom pans, sidebar placement, shared-avatar overlay and draft safety (navigation_revision).
- [ ] Remove implicit homepage section spacing, add clear divider; direct child edit route and correct pop depth (root).
- [ ] Update UI scenarios for direct child editing, main-area cancelled/completed pans, continuous sidebar switches, all-theme text controls and exact-time defaults (root).
- [ ] Parse all Swift; core tests; macOS build and native UI screenshots; inspect visual result and motion frames; fix serious regressions.
- [ ] Produce updated IPA/screenshots with evidence and disclose device-only limits.

## Review focus
Preserved explicit false display state; legacy appearance decoding; broad-pan conflict with List swipe/delete and text selection; rapid page changes and cancelled back; empty/small screen sidebar and long precise values.

User has specified these changes and authorized implementation; no additional design approval gate. File ownership is partitioned; root edits DaysListView only after navigation worker finishes HomeView.

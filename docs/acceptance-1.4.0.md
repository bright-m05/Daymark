# Daymark 1.4.0 acceptance

App source: f7f23aa. Reference/design scope: design-1.4.0.md.

## Implemented
- Shared paper-white/charcoal/violet light and dark surfaces, continuous corners and 56pt top bars.
- Original vector pixel numerals and mark; focus-day ticket respects existing pin/custom order.
- All/countdown/record filters with actual counts, matching focus content, selection haptics and reduced-motion support.
- Preserve swipe pin/delete, calendar themes and shared calendar component, editor protection, chapters, local profile/backup and WidgetKit.
- Empty filter and organize guidance. Adding a day resets the transient filter to All.

## Build
- Actions build 47092076065 passed: 28 core tests, simulator/device builds, signed-package checks.
- Final IPA ZIP integrity and both app/widget marketing versions verified (1.4.0).
- No reference images, fonts or other third-party assets bundled.

## UI evidence
- Run 47088565490: day/chapter flow, editing safety and settings flows passed; revealed focus-card button trait was missing.
- Fixed explicit button trait and accessibility activation on focus tickets.
- Run 47092087881 attempt 1: editing safety, settings and extended visual/filter flow passed. Initial day-flow app launch timed out inside Xcode before UI interaction; same app subsequently launched successfully in remaining flows.
- Attempt 2: editing safety, settings and visual/filter flows passed again; first day-flow failed after tapping Add because the editor did not appear. The launch/automation setup was unusually slow. Cause is not conclusively established; this remains an open first-launch interaction check, not a full green UI acceptance. No automatic retries or relaxed assertions were added.
- Inspected final record/countdown focus, filtered counts, long names, light/dark home, sidebar, profile, about and accessibility-size style editor screenshots. No overlaps found at the tested iPhone 17 size.
- Actual haptic feel remains a real-device check. WeChat delivery is deferred; the previously configured channel returned ilink rate limiting.

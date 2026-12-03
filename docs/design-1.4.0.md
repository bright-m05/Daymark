# 1.4.0 — Daymark paper / motion

Reference: https://dribbble.com/shots/27755344-running-app-motion (Fantik Studio).
Interpret the paper/charcoal/violet palette, ticket hierarchy and graphic numerals in original SwiftUI artwork. No third-party fonts, images or animation assets are shipped.

User delegated design decisions and requested UI implementation first. Preserve all existing day, chapter, widget, backup, sidebar and editing requirements. Keep shared 56pt navigation bars, 44pt targets, 16pt body/12pt captions; no bottom navigation. Reuse CalendarBookView for editor/detail/widget.

Home focus card uses the first item in the selected, existing ordered list, respecting pinning and custom order. All/countdown/record filtering is transient and never changes stored order or records. Counts come directly from stored events; day values use DayCounter. Tapping focus opens the same detail route as its row.

Changes: shared semantic surfaces and violet selection; original pixel digits and mark; focus ticket; animated filter capsule; charcoal floating add; matching settings/about; empty organize/filter copy. System Reduce Motion suppresses filter travel and card scale feedback. Existing swipe gestures and calendar artwork remain.

Validation: existing core and UI suites, added filter membership/count focus routing checks, light/dark and Dynamic Type screenshots, device IPA and widget build. Inspect actual rendered output before delivery.

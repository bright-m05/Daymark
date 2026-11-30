# Daymark native foundation Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Implement inline; fresh final review.

**Goal:** Build the phase-one native iOS App + WidgetKit sharing validation and a reproducible SideStore IPA pipeline.
**Architecture:** Dependency-free Swift package for validated models/counting/atomic storage/profile parsing. SwiftUI App and WidgetKit extension share that package and one calendar view. Read actual provisioned App Groups; fail visibly if unavailable instead of presenting fake widget sync.
**Tech Stack:** Swift 6, SwiftUI, WidgetKit, AppIntents, iOS 26, XcodeGen, GitHub Actions macOS-26.
**Spec:** design.md

## Global Constraints
- Ubuntu developer machine; iOS 26; SideStore. No paid service.
- Only native/ is prepared for public source. Existing web secrets and user exports excluded.
- Stage two starts after device sharing validation; no claim of native build without Xcode evidence.

## Review Focus
- Re-sign changes App Group: extract actual provisioned group and confirm accessible container.
- Empty/corrupt/newer-version data: do not silently overwrite it.
- Midnight/DST/precision and annual leap dates: civil-day vs elapsed-time tests.
- Extension only reads; cannot overwrite or seed app data.
- Unsigned IPA still needs discoverable entitlements for SideStore; embed via ad-hoc codesign after building.

## Tasks
1. Core: write Swift Testing tests first for civil dates, record/countdown, exact minutes, annual repeat, validation, persistence, provisioning parsing. Run in official Swift Docker image on Linux. Implement minimal passing behavior. Store status in native/docs/development.md.
2. Shared access: test actual group candidate selection from embedded profile (CMS payload XML plist); system checks entitlement access through containerURL. Both processes use exactly one eligible group; ambiguity fails. Store revisions and widget receipt for real cross-process evidence.
3. App/Widget: shared simple blue-grid calendar; add/edit one or more days, select default, show actual shared status; Widget AppIntent chooses day, renders errors/empty state, records seen revision, deep-links to detail. Avoid fake login/cloud status.
4. Build: XcodeGen targets/config/entitlements/plists, XCTest-independent package tests; CI verifies simulator + unsigned device build and ad-hoc seals extensions then App, packages IPA; explicit source manifest for publish.
5. Verify/review: Linux core tests, YAML/plist/source checks, existing web suite. Fresh reviewer checks all native source. Attempt GitHub macOS build after authorized account available; record real blocker if unavailable.

Phase-two page parity and complete web migration remain gated by phase-one phone test, per approved spec.

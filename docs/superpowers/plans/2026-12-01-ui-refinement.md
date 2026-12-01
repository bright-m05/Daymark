# Native UI refinement Implementation Plan

> **For agentic workers:** Use superpowers:executing-plans, inline in the existing native branch.

**Goal:** Refine existing native screens with a consistent, restrained visual hierarchy informed by Gmail iOS.
**Architecture:** Shared SwiftUI tokens/components remain the single source for equivalent UI. No model/storage or navigation changes.
**Tech Stack:** SwiftUI, XCTest, GitHub Actions macOS-26.
**Spec:** docs/superpowers/specs/2026-12-01-ui-refinement-design.md

## Global Constraints
- Body 16pt, caption 12pt at default size; scalable with accessibility settings.
- Topbar 56pt, hit targets at least 44pt, page inset 22pt.
- Keep calendar books and 2.5 degree sidebar motion; no bottom navigation.

## Review Focus
- Long titles: metrics and chevrons remain readable with a stacked fallback.
- Large text: rows expand, fixed icon boxes do not cut off labels.
- Dark mode: paper/selection and color meaning remain distinguishable.
- Empty list: add action is visible and tappable.
- Shared changes: settings, add/detail and widget help retain alignment.

## Tasks
- [x] Add shared adaptive colors, scalable text roles, section headings, chevrons and empty state in Shared/DesignSystem.swift.
- [x] Apply common row rhythm, subtle selected surfaces and empty-state layout in HomeView/OrganizeView; compact profile and use shared labels in settings/editor/detail/help.
- [x] Extend real XCTest screenshot flow with multiple days, pinning and a long-title accessibility-size capture, preserving existing interaction checks.
- [x] Run static checks, push source, run standard iOS build and preview workflow. Inspect actual screen attachments and correct issues. Deliver IPA and representative screenshots with device limitations.

# Native UI refinement, Gmail iOS reference

User requests continued app refinement and permits Gmail iOS as a design reference. Prior instructions delegate presentation decisions and require shared components, regular list typography, 12pt captions/16pt content, no bottom tabs, circular floating add control, restrained pinned tint, and existing calendar books/card navigation.

Approaches: full Gmail chrome would introduce unwanted search/tabs; isolated page patches would violate shared-component requirements. Implement a shared visual refinement of existing surfaces, using Gmail's restrained tonal hierarchy and navigation selection as reference. Implementation choice is ours under the existing delegation.

Scope: semantic light/dark surface and accent tokens, shared scalable text roles, common section headings and chevrons; neutral background, white content, subtle pinned rows; regular-weight baseline-aligned list with accessible targets and long-name fallback; centered intentional empty state; capsule sidebar selection; compact profile header. Apply shared typography/spacing to existing forms, settings and help. Retain all data behavior, book themes, count colors by meaning, and navigation transforms. No new backend, search, tabs, login, remote session, or dependency.

Validate Xcode app/widget build and existing UI flows, plus populated list, pinned rows, long text and accessibility text size screenshots. Review real simulator screenshots in light/dark. Screenshot relay is not a hand-feel acceptance method; SideStore remains device verification.

Reference: https://workspaceupdates.googleblog.com/2025/04/release-notes-04-25-2025.html and Gmail iOS screenshot references reviewed on 2026-12-01.

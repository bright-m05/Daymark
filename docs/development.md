# Native foundation development ledger

Plan: implementation-plan.md

- User approved native spec, iOS26, SideStore, public source and free standard macOS builds.
- Ruling: new native/ directory is the publish boundary; parent repository has no commits and all web files untracked, so no parent-wide initial commit/worktree. This avoids accidentally publishing secrets; native source can form its own clean repository.
- Pre-flight: core API and shared container must be identical in app/extension; extension reads snapshots only and writes a separate acknowledgement.
- Phase two remains gated on a real SideStore installation/shared-container test.

- Core tests: 11 cases failed against initial stubs; all 11 pass with implementation (Swift 6.2 on Linux).
- Foundation app, configurable small widget and actual group diagnostics implemented; Xcode validation pending CI.

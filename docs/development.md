# Native foundation development ledger

Plan: implementation-plan.md

- User approved native spec, iOS26, SideStore, public source and free standard macOS builds.
- Ruling: new native/ directory is the publish boundary; parent repository has no commits and all web files untracked, so no parent-wide initial commit/worktree. This avoids accidentally publishing secrets; native source can form its own clean repository.
- Pre-flight: core API and shared container must be identical in app/extension; extension reads snapshots only and writes a separate acknowledgement.
- Phase two remains gated on a real SideStore installation/shared-container test.

- Core tests: 11 cases failed against initial stubs; all 11 pass with implementation (Swift 6.2 on Linux).
- Foundation app, configurable small widget and actual group diagnostics implemented.
- Fresh independent review found a floating-point minute-boundary defect. Added a test that failed for both 13-minute countdown/record boundaries, then computed precise minutes directly from seconds; all 12 tests now pass on Swift 6.2 Linux.
- First macOS CI run 46349547154 compiled both simulator and device targets successfully. Packaging validation failed because codesign output was not XML; explicitly requesting --xml addresses the format mismatch. Follow-up CI run 46349946582 succeeded: 12 tests passed on macOS, both simulator/device builds succeeded, signed App/Widget entitlement checks passed and IPA uploaded. Downloaded IPA ZIP CRC, ARM64 executable headers, both bundle IDs/minimum iOS and SHA-256 were independently checked on Ubuntu.
- No iPhone installation, SideStore renewal, real shared-container access or rendered UI acceptance is claimed. These remain the phase-one physical-device gate.

## 2026-12-01 complete local version
- User requests full implementation, selects local profile and backup instead of real accounts/cloud.
- User requests GitHub Actions builds/screenshots; local VM is not used for this task.
- New branch codex/native-complete. Existing published native repository remains the source boundary.
- Ruling: previous stage-two gate superseded for implementation; SideStore hardware acceptance still explicitly unverified.
- Core implementation: initial new API tests failed, 19 passed after implementation; recovery and leap lunar month tests added (21 pass).
- Independent review found cold-start local migration and rename-only chapter recalculation. Fixed store initialization, compare preferences/default IDs, preserve chapter values/timezone on rename, add regression test.
- Ruling: chapter gaps are intentional for interrupted activities; only overlapping new stages are rejected. Archive boundary freezes when entering the new-stage editor; cancelling commits nothing.
- First cloud build failed on self.access before all properties initialized; corrected by starting with local disk then reconciliation.
- Cloud run 46556851367 succeeded: 22 core tests on macOS, both simulator/device targets, entitlement validation and IPA artifact. UI run queued separately.
- Added complete web-backup importer and private local-only export tool; widget-only feeds deliberately rejected. 24 core tests passed.
- Added per-configuration interactive widget display state in separate atomic files; profiles give independent persistence without writing the event snapshot from extension intents. Sharing one profile intentionally shares format, explained in UI. 25 core tests pass.
- Imported profile IDs are preserved on replace; display state is restored after library commit. Merge remaps conflicting profile/day IDs.
- Follow-up review caught a stale local copy on second launch. Added StorageLink receipts and safety-copy mirroring; shared edits stay authoritative unless local data was independently changed offline. Explicit conflict resolution preserves overwritten JSON.
- Full web migration now reads category=solid/custom and retains legacy chapter notes in backups (not displayed in child rows per requested design).
- Independent display-state, migration relaunch and merge profile-ID tests added; current core suite recorded below after final CI.

- Final review found cold-start corrupt shared data could leave an empty in-memory snapshot. Reload now retains a successfully loaded local snapshot before reading shared data; explicit “Use local” rereads and validates localDisk and rejects missing/corrupt data.
- Fixed XCUITest query compilation (matching belongs to XCUIElementQuery, not XCUIElement), reused the booted simulator and capped individual UI test execution.
- Build 46558944734 (66436d3) succeeded. Downloaded final 1.2.0 IPA, verified ZIP CRC, both bundle IDs and iOS 26 minimum. SHA-256: 9e46dea0bfb5e5b4e58157678acbfa6f092ee3d3d1d29906968198c3ef0eaac4.
- Cloud UI run 46558946988 produced 16 named page screenshots and exercised add/validation, all themes, detail, chapter creation/edit navigation, organize and profile. The flow failed after profile editing: the sheet's Done state was stale and the subsequent menu could not be tapped. Extracted sheet state into ProfileNameEditor and added enabled/dismissal assertions.
- Screenshot inspection also found closed-card shadows across the safe-area boundaries; these are suppressed when fully closed. Sidebar/header controls now use full rectangular hit areas, and captures wait for the 480 ms transition to settle.
- Split preview CI into named build/boot, UI interaction and dark capture steps. Launch screenshot uploads immediately; final artifacts preserve xcresult and recordings for diagnosis. Prefer the newest installed iOS 26 runtime.
- UI run 46561702872 validated the sheet fix and reached all 22 named screenshots, including about/widgets/backup and relaunch persistence. Its only failing assertion was immediate language-copy refresh. LanguageView now explicitly observes store.language for headings and example text. Final build 46563602849 (7209c5f) passed; IPA CRC, identifiers, version and minimum OS verified.
- Run 46563601981 exposed an intermittent type-selection miss after keyboard submission: the saved event remained a countdown. Added a full content shape and accessibility selection value to type buttons, explicitly resign focus on submit, and assert selection before typing. Split day and settings regression tests so failures do not hide independent page results. Dark capture now runs after a successful simulator preparation even if a UI assertion fails.
- Build 46565732857 (2613806) succeeded; final IPA bundle versions and ZIP CRC verified. SHA-256: 53131f2971516100ca6fc3bc4343139a75afeb294fd21580d91b0c88519bd092.
- Final simulator run 46565737639 (2613806) succeeded: testDaysAndScreenshots 81.278 s, testSettingsAndScreenshots 35.312 s; two cases, zero failures. Dark capture succeeded. Downloaded artifacts and inspected 24 screenshots; immediate English headings/examples now update correctly, shared page spacing is consistent and closed-page safe-area shadows are gone.
- Final delivery: build/Daymark-1.2.0-SideStore.ipa, matching .sha256, build/Daymark-1.2.0-screenshots.zip and build/review-1.2.0/overview.png. Physical SideStore/widget renewal and uncovered UI/device checks remain explicitly listed in acceptance-1.2.0.md.

## 2026-12-01 sidebar proportions
- User requested a screen-proportioned right-hand card and less empty space. The card now includes the safe-area background at the original screen aspect ratio, scales uniformly to 86%, and travels 66% of the screen width. Keep 2.5-degree tilt and subtle inward perspective.
- Sidebar top inset reduced from 66 to 28 points and profile/menu spacing from 32 to 20. Screenshot review caught the taller card influencing the sidebar's layout proposal; constrain sidebar height explicitly to the safe content height and retain a 70% menu width to reduce the middle gap.
- Build 46589195827 (71a6807) succeeded. Simulator run 46589199416 passed both UI flows and dark capture. Inspected the before/after profile-sidebar screenshots: avatar stays below the status bar, the profile/menu gap is smaller, and the right card keeps the full screen ratio. New IPA ZIP integrity also verified.

## 2026-12-01 native UI refinement (Gmail iOS reference)
- User requested continuing refinement and allowed Gmail iOS as a reference. Reference checked against Google's April 2025 iOS Material 3 announcement and iOS screenshots. Applied tonal hierarchy and selection treatment while retaining the prior no-tab, circular-add, calendar-book and card-navigation requirements.
- Ruling: implement the shared refinement inline under the user's earlier delegation of layout decisions. Keep the existing native development branch and authorized Actions build workflow. No product-data logic or remote-preview service changes.
- Shared text roles scale from 12/14/15/16/18 points; count text retains a 20-point base. Centralized page inset, separators, row chevrons, card radius, selected/pinned surfaces and light/dark semantic colors. Empty state is positioned within remaining list space; profile header spacing is reduced.
- List rows use a compact baseline layout when it fits and a stacked title/count layout for long text. Theme capsules remain five across by default and use two columns at accessibility text sizes.
- Independent review identified selected-theme dark contrast, clipped large theme labels, and missing disabled-action appearance. Addressed all three; on-accent contrast measured 4.64:1 light and 8.40:1 dark. Expanded screenshot flow to include pinned today row, numeric record rows, long numeric title, accessibility-size list and style editor. No model tests were duplicated for cosmetic constants.
- Initial Xcode run caught PhotosPicker's nonisolated label closure rejecting the custom typography modifier. Moved that modifier onto PhotosPicker itself; verified by successful Xcode runs at 2e1ac68.
- Final build 46599897493 at 2e1ac68 passed: 28 core tests, simulator compile, device Release compile, app/widget entitlements and packaging verification. Downloaded IPA CRC passed; both bundles report 1.2.1 and iOS 26.0. SHA-256: 2f431e0faed3d9098eb89123ba8550d3a47551f06f069bd123f8fb9ff72979f4.
- Simulator run 46599911750 at 2e1ac68 succeeded. Three UI flows passed (333.349 seconds total); the explicitly opt-in remote session test was correctly skipped. Dark appearance capture succeeded. Inspected all 26 named UI screenshots plus dark home: home empty/populated/pinned, long numeric title, accessibility text and style grid, sidebar/profile, editor themes, chapter, organize, language/about/widget help/backup. No new overlap or clipping observed in these captures.
- Delivery: build/Daymark-1.2.1-SideStore.ipa, matching SHA-256, build/Daymark-1.2.1-screenshots.zip and build/review-1.2.1/overview.jpg. Phone installation, native gesture feel and SideStore widget renewal remain physical-device checks; no remote interactive simulator was started for this work.

## 2026-12-05 — Shared navigation direction lock

- Fixed `MainAreaPan` allowing simultaneous scroll recognition. Scroll pans now wait for navigation direction rejection; a recognized horizontal return/sidebar drag owns the touch until it ends. Existing vertical-direction rejection and control exclusions are preserved.
- Baseline regression run 47507783529 failed the simultaneous-recognition assertion as expected. Production fix: 862203a; final test commit: 9a14134.
- Run 47508934625 passed both UIKit contract tests and the existing navigation UI flow. The first scroll-recovery UI test failed because the default editor fits within the viewport; changed its fixture to accessibility-size text to require actual scrolling.
- Final run 47510057970 passed all four selected tests (two UIKit tests and two UI flows), including canceled diagonal return with unchanged vertical position followed by successful vertical scrolling. Independent review found no critical or important issues. Physical-device gesture acceptance is not claimed.
- Core suite: 44 passed in build run 47508934647. Final source build 47510057935 succeeded. Downloaded final IPA validated ZIP integrity and App/Widget version 1.6.1 (14); SHA-256 `3afc8ebe5fcc99fae9eb9ac4b95fb93b59c2a24376410ce359762d9e6f3aca66`.
- Build artifact: https://github.com/bright-m05/Daymark/actions/runs/47510057935/artifacts/15928456790 . This task did not publish a stable release or change update mirrors.

## 2026-12-05 — Stable 1.6.2 release

- User requested formal publication for updating from within the app. Bumped to 1.6.2 (15), because installed 1.6.1 preview builds compare semantic versions rather than build numbers. Runtime source is unchanged from the passing gesture regression; release commit 042c513.
- Build 47511584564 passed all 44 core tests, simulator and device builds, entitlement checks and IPA packaging. The four gesture/UI tests passed in 47510057970 before the version-only change.
- Published GitHub latest stable v1.6.2 and deployed the same IPA to Cloudflare (deployment 65cb5706-bd40-4333-8ccd-74dd25962bd3). Anonymous GitHub metadata, HEAD and full download verified; Cloudflare metadata, native-style HEAD and full hash verified. Python's default User-Agent receives 403 on the Cloudflare IPA; native-style and Daymark-iOS probes return 200. Physical iPhone update acceptance remains with the user.
- IPA `Daymark-1.6.2-15.ipa`, 2,880,213 bytes, SHA-256 `70f58f566b4c1671841b7529c41dbda81404987b70bc8ded3e1380e5524410d5`. Local evidence: build/release-1.6.2/published-verification.json.
- Gitee still returns v1.6.0: browser host unavailable and no saved release credential. GitHub and Cloudflare are live; Gitee publication remains pending. Existing clients stop at the first successful metadata source, so a stale Gitee response can hide the update when GitHub is unreachable.

## 2026-12-05 — Single return transition

- User confirmed both the shared back button and full-screen swipe produce the double-return flicker. Baseline return video in run 47527025010 reproduces the extra transition even though navigation-depth assertions pass: the custom outgoing animation is followed by the system pop animation, briefly moving duplicate parent-page content.
- Fix 78142e6 replaces the post-animation dismiss with a nonanimated navigation-path binding update. The return action captures the originating path and ignores duplicate/stale callbacks. Widget profile sheets receive a separate item-binding action. Both native edge and iOS 26 content-pop recognizers are disabled where the shared custom gesture owns navigation.
- Run 47528428887 passed return-depth UI regression, editor cancellation/unsaved confirmation regression, and all six navigation/gesture contract tests. Compared baseline and fixed video frames for button and swipe returns: the second system transition is absent in the fixed captures. Independent code review found no critical or important issues. Physical-device acceptance remains unverified.
- Build 47528428854 passed 44 core tests and simulator/device builds. IPA ZIP and app/widget versions verified as 1.6.3 (16); SHA-256 `e7d9e6f218d8577d3debab84678117fb5c09f40df63cd13712dbce10a40f8ff3`.
- Gesture run 47528428850 first attempt passed the direction-lock UI test and six contract tests, but timed out waiting for the profile avatar to become hittable after a successful return. The simulator logs show substantial accessibility/screenshot response delays. Same-commit attempt 2 passed both UI tests and all six contract tests, with zero failures; no test or product code was changed between attempts.
- Published GitHub latest stable v1.6.3 from 78142e6. Cloudflare mirror preparation verified the matching IPA, but deployment is blocked: saved OAuth credentials expired and browser host is unavailable for reauthentication. Gitee also remains pending. Do not claim all update sources are current.

## 2026-12-05 — Countdown opens directly in editor

- User requested countdown detail to be the editor directly, while record detail remains unchanged. A single DayRoute.opening helper chooses countdownEditor or record detail for list rows, focus cards, and day deep links. Countdown editors reuse DayEditorView with Daymark as the parent label; no duplicated UI or style overrides.
- The selected route remains stable while editing a draft or changing its kind. Existing save, unsaved-change protection, and shared return behavior are reused. Record detail, chapters, and nested editor navigation remain intact. Independent review found no functional defects; its changelog ordering finding was corrected before the final build.
- Version 1.6.4 (17), build commit 7610bc2. Build 47537843687 passed 44 core tests and simulator/device compilation. IPA integrity and both bundle versions verified; SHA-256 `91125555d8b51b173d0982c5a13a6a5a50a2c2a34def19b82163f09367c31f72`.
- Expanded existing visual hierarchy regression to check countdown focus/list entries go straight to the editor and save returns home; record detail/edit checks retained. Return-depth fixture is now explicitly a record. Run 47537843697 passed all three UI flows and all six navigation/gesture contract tests. Countdown focus/list entry, save-to-home, record detail/edit, return depth, and unsaved-change confirmation passed. Physical-device acceptance is not claimed.
- Inspected video captures: countdown opens the shared editor with Save and Daymark parent label, while record detail retains Edit and chapter controls. Published GitHub latest v1.6.4. Cloudflare/Gitee synchronization remains blocked by the already-recorded authentication/browser limitation; no new mirror publication is claimed.

## 2026-12-06 — 1.6.5 (18)

- Source 90beff8: enabling exact time uses the current hour/minute while retaining the chosen day; sidebar exit travel ends just outside the viewport, followed immediately by entry.
- Build 47554837280 passed 44 core tests, simulator/device compilation and artifact validation. Published GitHub latest v1.6.5; anonymous IPA download SHA-256 ceead0c9e6fde33de20d1b63d9591ff7e4a291e3df5bc41abbe1de95ee67496f verified.
- User explicitly requested immediate build/release and physical-phone visual acceptance. UI runs 47554859751 and 47554837385 were still preparing simulators at publication, not claimed as passing. Cloudflare/Gitee remain blocked by previously recorded authentication limitations.

## 2026-12-06 — 1.6.6 (19)

- Source 7bbfad1: About version uses SettingsRow (16pt/64pt); ScreenCardEdge unifies dark outlines and shadows for drawer and secondary navigation.
- Build 47555802550 passed 44 core tests and simulator/device compilation. IPA version and ZIP integrity verified; public latest and anonymous download verified. SHA-256: 26eb249730c37fea407ca6d541dddf38710b9995549d6f0fcb7bc30bf02d6f27.
- As requested, visual acceptance is on the user's phone; background UI workflows are not claimed as passing. Mirror authentication remains unavailable.

## 2026-12-06 — 1.6.7 (20)

- Source 98512f2: shared calendar backgrounds ignore hit testing; explicit card content shapes constrain the precision gesture. Home focus/list colors use a shared 4.5:1 contrast check against canvas/pinned surfaces without changing saved card colors.
- Build 47613346756 passed 44 core tests plus simulator/device compilation. IPA App/Widget versions, ZIP integrity and anonymous public download verified. SHA-256 eae439b072e0b886dc1bd06c0156704f26865197088efe9ad63f7786e58f1b8f.
- Published GitHub latest v1.6.7; phone interaction/visual acceptance remains with user as requested. No simulator UI acceptance or mirror synchronization is claimed.

## 2026-12-06 — 1.6.8 (21)

- Source d6fb701 corrects the requested color contract: list name/count use DayDesign.ink, focus count uses saved color, focus name uses ink. Removed the now-unused contrast substitution helper.
- Editor preview is a fixed-size Button with noninteractive card content; expanded existing retro editor regression to check tab switching does not change preview precision.
- Build 47614071853 passed 44 core tests and simulator/device compilation; public latest, App/Widget versions, ZIP integrity and anonymous download hash verified: 727b7297f62b222f959b6c81955a3fd177c14f76fde753a49ec8b0d1bf6d2759.
- Published as requested for phone acceptance; UI regression still pending at release and not claimed as passing. Mirrors remain on their prior versions due authentication limits.

## 2026-12-06 — 1.6.9 (22)

- Source 826dbd2: shared CalendarBookView uses centered name/time columns and fixed date footer in every theme/density. Both time formats reserve the same number sizing; detail and editor heights no longer depend on display mode. Editor preview is disabled without exact time; detail retains the time guard. List counts use a shared blue-gray token, focus counts retain saved color.
- Build 47618805362 passed 44 core tests and simulator/device compilation. Verified App/Widget versions, ZIP integrity and anonymous latest release/download. SHA-256 d6d4074830063519b0978e398f20481d6f67a7a2bec47d555fae7b952f42b81f.
- User requested direct release and phone visual acceptance. UI regression was extended for stable preview height but is not claimed as passing. Mirror authentication remains unavailable.

## 2026-12-06 — 1.6.10 (23)

- Source f6e5a11 restores the large right-aligned time group using its current format width rather than reserving both formats. Name remains vertically centered; footer and card heights stay fixed.
- Build 47625471285 passed 44 core tests and simulator/device compilation. Verified App/Widget versions, ZIP integrity and anonymous latest/download. SHA-256 4a5a80003c8f659e674250e7958211a55b080e93769b48f66fec28ac67747e99.
- Published for phone visual acceptance as requested; no new UI acceptance or mirror synchronization is claimed.

## 2026-12-06 — 1.6.11 (24)

- Source 319c807: Home measures its full page for MainAreaPan, enabling left swipes from exposed sidebar with existing direction lock and settling. Widget density restores the original vertical face while app card densities retain horizontal layout. Existing UI regression now starts the closing swipe within the sidebar.
- Build 47626076895 passed 44 core tests and simulator/device compilation. Verified App/Widget versions, ZIP integrity and anonymous public latest/download. SHA-256 ee781c2a42f13cf9f3afe32f6b5bf2e2ecb3ea007e0dd070d7070eaa17afea8d.
- Published for phone acceptance as requested; no UI regression success or mirror synchronization is claimed.

## 2026-12-06 — 1.6.12 (25)

- Source 99d9039 adds matching shared header/footer dividers to widget density with 8pt spacing on each side. Header/footer remain left aligned; horizontal app cards retain their previous layout.
- Build 47626876618 passed 44 core tests and simulator/device compilation. Verified App/Widget versions, ZIP integrity and anonymous public latest/download. SHA-256 2791b4c3f410fca4092ab0056c37a150164f18024c9b8fd21bcba8fd2138a3b9.
- Published for phone visual acceptance as requested; mirror synchronization remains unavailable.

## 2026-12-06 — 1.6.13 (26)

- Source 3ec7cea: list title/count now matches all filtered rows; chapter counts use the blue-gray list token; CalendarBookButton provides one bounded preview interaction for details and editing with disabled non-precise cards. Previous confirmed layouts and gestures retained.
- User explicitly requested no actual-screen verification. Canceled auto-triggered recording workflow 47627480964; no screen acceptance performed.
- Build 47627480957 passed 44 core tests and simulator/device compilation. Verified App/Widget versions, ZIP integrity and anonymous public latest/download. SHA-256 5d86771d4849e14346e58be75eae4b8cc2d0f4e8b8ba7bde7f4ce5042cd9c8db.
- GitHub v1.6.13 published; mirrors remain unavailable due prior authentication limitations.

## 2026-12-06 — 1.6.14 (27)

- Source 3f58770 replaces the fixed 130pt vertical switch offset with horizontal travel multiplied by tan(card tilt). Entry/exit follow the same card angle; reduced motion has no vertical switch displacement.
- Build 47659585293 passed 44 core tests and simulator/device compilation. Verified App/Widget versions, ZIP integrity and anonymous public latest/download. SHA-256 e65fe87bdc7995f84591fc31d94ba870eb437bdbf32b1dd2dd7d76b3ea4aa3c5.
- Canceled auto recording run 47659585536 per user's no-screen-verification request. Published for phone acceptance; mirrors remain unavailable.

## 2026-12-06 — 1.6.15 (28)

- Source 064ad2d: detail time format uses local state saved on leaving; shared numeric views animate width and pixel glyph movement without opacity transitions. Editor previews reuse numeric animations; card name, direction and footer remain fixed.
- Build 47661732651 passed 44 core tests and simulator/device compilation. App/Widget versions, ZIP integrity, public latest and anonymous download verified. SHA-256 0337c2d50ad1a3f2366dd477790236cc06a33173677969419a8d99b47030e030.
- Recording workflow 47661732644 canceled per user request. Phone visual acceptance remains with user; mirrors not synchronized due existing authentication limitations.

## 2026-12-06 — 1.6.16 (29)

- Source 058a226: CalendarBookInteractionStyle leaves the label unchanged for pressed/disabled states; disabled semantics retained. Count content uses intrinsic width inside a stable trailing column so direction and digits align while the name remains stationary.
- Build 47668573964 passed 44 core tests and simulator/device compilation. App/Widget versions, ZIP integrity, public latest and anonymous download verified. SHA-256 069de9593f630b11d24a80db87e3dfe87cd4047338c908358aed5e85dd6156c6.
- No actual-screen verification per user request; press/animation appearance requires phone acceptance. Mirror sync remains unavailable.


## 2026-12-07：1.6.16 备用源同步与发布凭据

- Cloudflare 和 Gitee 均已发布 1.6.16（29）；匿名下载校验 SHA-256：`069de9593f630b11d24a80db87e3dfe87cd4047338c908358aed5e85dd6156c6`。
- GitHub Actions Secret 已配置 `CLOUDFLARE_API_TOKEN` 和 `GITEE_TOKEN`，不将凭据写入代码或文档。旧 Gitee 全权限令牌已删除，新令牌只授权 bright-work/daymark-releases 的 projects 及平台必选 user_info。
- Cloudflare 同步 workflow 验证成功：https://github.com/bright-m05/Daymark/actions/runs/47739243029 。验证请求使用明确 User-Agent；默认 Python-urllib 被服务返回 1010/403。
- Cloudflare workflow 位于 codex/native-paper-migration，尚未配置正式 release 事件自动同步。Gitee 本次通过已登录页面发布，GITEE_TOKEN 已保存但尚未接入自动发布工作流。


## 2026-12-07：本地独立三源发布取代单源同步

- 固定路径记录在 AGENTS.md；三个凭据验证有效，All_Token.txt 为 0600 且不进入仓库。
- 17 个 GitHub 已公开正式发行版 IPA 已按官方摘要/大小校验并归档至指定 ipas。
- scripts/publish-release.py 从本地 IPA 独立并发发布三个源，防覆盖、防降级，失败源可单独重试，结果持久化。1.6.16 三源实测均 verified。
- 删除旧 sync-cloudflare.yml，停用该 Actions workflow，并移除不再使用的 CLOUDFLARE_API_TOKEN / GITEE_TOKEN Secrets；保留交互预览使用的 DAYMARK_PREVIEW_TOKEN。
- Wrangler 固定 4.168.0 持久存放于 ~/.local/share/daymark/publish-tools。

## 2026-12-08 — 1.7.0 (35)

- Source f746050 adds cloud sync, password sign-in, device sessions and compressed private D1 images, and compares releases across all sources.
- Build 47991775848 passed 49 core tests and iOS simulator and device compilation. The live account authenticated and accessed its device and sync endpoints. Physical two-device testing remains pending, and the user requested immediate formal release.
- Archived Daymark-1.7.0-35.ipa and verified stable metadata and anonymous download from GitHub, Gitee and Cloudflare. SHA-256: bd198dc2d4b974b0bcb5f13f646270e5589ddd5e6ec2c4e54367a7a3434f6a29.

## 2026-12-08 — 1.7.1 (36)

- Source 48d45d4 renders widget digits without rolling transitions and reserves two digits for each hours/minutes field. Build 48035868923 passed 49 core tests and simulator/device compilation. Widget appearance awaits phone acceptance.
- Archived Daymark-1.7.1-36.ipa and verified stable metadata and anonymous downloads from GitHub, Gitee and Cloudflare. SHA-256: 32e99b5fbed9f776d300c22a31374bd4d319686b0914685f0b22992e845bb56a.

## 2026-12-08 — 1.7.2 (40) independent QA

- Release source `3daa760`. Independent baseline 6.60/10, build 37 scored 8.00/10, and build 40 scored 8.55/10 before release and 8.60/10 after independent public download verification. Review prompts and the six-part rubric are in `qa-review-prompt.md`.
- The independent reviewer passed 55 Swift tests, including three isolated scenarios beyond the 52 project tests, the local Worker integration suite and seven publisher tests. The iPhone 17 / iOS 26.5 navigation shard passed three UI flows and six gesture tests. The widget shard passed installation, exact destination and unsaved-draft protection. A precise-time setup assertion initially failed. A separate run against the same code passed the full configuration flow, including persistence, leaving the sheet and opening Connection details (48054823633).
- Device build 48051414812 produced the archived IPA. SHA-256 `adaf1670a83a34f033f5fad071698b557e555de7a9f5150c9579a6965ecdae9f`. GitHub, Gitee and Cloudflare each served the exact same bytes and advertised v1.7.2 as latest. Worker health and unauthenticated sync protection passed without touching production account data.
- Remaining findings: image-only sync conflicts still show indistinguishable summaries. Physical SideStore renewal, autonomous WidgetKit refresh, two-device sync and full VoiceOver coverage remain unverified.

## 2026-12-08 — 1.7.3 (41)

- Source `adfc447`: WidgetKit hour and minute digits use their actual widths. Fitting uses the two-digit maximum to keep the glyph scale stable as hours or minutes gain a digit.
- The width regression exercised all 1,440 hour/minute combinations. Build 48061446297 passed 52 core tests and compiled simulator and device targets. The shared calendar acceptance gallery passed on the iPhone simulator in run 48061531336. Physical-device display was not tested.
- Archived and released `Daymark-1.7.3-41.ipa` through GitHub, Gitee and Cloudflare. All three anonymous downloads matched SHA-256 `b0d94a0be17022bdab7882911db38bb38adc9ade3047b8e1675962446bcde2c1`.

## 2026-12-09 — 1.7.4 (42)

- Source `02ccd16`: a Home Screen time-format selection applies to the widget instance, including instances using a saved profile. The default follows the profile or the legacy direct-day format. Dates without a saved time still show day counts.
- Build 48104078175 passed 53 core tests. The IPA's App Intents metadata lists the new format parameter and retains the legacy switch for migration. The iPhone simulator passed widget configuration, Home Screen installation and draft protection in run 48104077740. Physical-device settings migration was not tested.
- Archived and published `Daymark-1.7.4-42.ipa`. GitHub, Gitee and Cloudflare verified SHA-256 `dd72c9d69dda6834f9daf8aad8ce6c6ab42f63616d31ccd656ed0eac10b6597e`.

## 2026-12-09 — 1.7.5 (43)

- Source `edc3fec`: full-time widgets use half-cell spacing between pixel digits and a smaller gap next to unit labels. The same glyph width drives layout and drawing, and the size stays stable across clock digit boundaries.
- Native build 48113777153 passed. Shared calendar acceptance on the iPhone simulator passed in run 48113775589. Inspected the rendered single-digit and two-digit hours and compared the single-digit example with 1.7.3. Physical-device WidgetKit display was not tested.
- Archived and published `Daymark-1.7.5-43.ipa`. The three anonymous downloads matched SHA-256 `e9ac45ca8091dc2f31e061b69d1977c2ce0832999592c0f580f4a2cd389ae4ee`.

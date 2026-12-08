# 原生版版本规则

Daymark iOS 使用语义化版本 `MAJOR.MINOR.PATCH`：

- MAJOR：不向后兼容的数据格式、接口或功能契约变更。
- MINOR：向后兼容的新功能。
- PATCH：向后兼容的问题修复和视觉、交互调整。

原生版唯一版本来源为 `project.yml` 的 `MARKETING_VERSION`，App 与 WidgetKit 扩展继承同一版本。`CURRENT_PROJECT_VERSION` 是独立的正整数构建号，每次正式发行递增；它不属于语义化版本，也不用于把同一版本伪装成新版本。已经发布的版本及安装包不可覆盖：发布后的修复必须使用新的 PATCH 版本。

本批新增检查更新、下载备用线路等兼容功能，从 `1.5.1` 升至 `1.6.0`，构建号为 `6`。GitHub 和 Gitee 都使用相同标签 `v1.6.0`，安装包名为 `Daymark-1.6.0-6.ipa`；备用源复制同一个文件并校验 SHA-256，不单独升版本。

当前最新正式版为 `1.6.18`（构建 `31`），触感按侧栏归位、自定义选择切换和关键操作结果触发。GitHub、Gitee 与 Cloudflare 均已同步（2026-12-07），三个源的匿名下载 SHA-256 一致。Cloudflare 于 2026-12-08 迁移到 `daymark-updates.white-bright.workers.dev`，1.6.18 安装包在新地址重新校验。

发布流程：更新 project.yml 与 CHANGELOG.md → 校验版本 → 核心测试、设备构建、模拟器验收 → 归档至固定 ipas 目录 → 使用 scripts/publish-release.py 分别发布 GitHub、Gitee、Cloudflare → 三源匿名下载校验。构建或验收未通过时，不发布为最新正式版。

检查更新只接受正式版，不安装草稿或预发布版，不降级。未来使用 `-alpha.N`、`-beta.N` 或 `-rc.N` 的测试发布需另行提供测试通道，不能进入当前稳定更新通道。

网页原型的版本来源和缓存规则仍遵循上级 `docs/versioning.md`；网页与原生版是不同发行产物，不互相覆盖版本。

# 原生项目附加约定

继承上级 AGENTS.md 的组件一致性原则；原生发布版本遵循 docs/versioning.md。

## 发布凭据与 IPA 归档（用户指定，2026-12-07）

- 用户于 2026-12-08 授权每次完成 Daymark 原生功能修改或修复，并通过对应检查后直接构建、归档和正式发布，无需另行询问。真实设备上的视觉效果由用户在手机验收。

- 三个发布源的令牌统一保存于 `/home/bright/bright_workspace/Daymark/All_Token.txt`（JSON 格式，权限 0600）。不得输出明文、加入 Git、写入日志、截图或安装包。
- 每一个正式版本的 IPA 必须归档到 `/home/bright/bright_workspace/Daymark/ipas`，采用 `Daymark-<语义版本>-<构建号>.ipa`，同时保留 SHA-256 和发布状态。已有同名文件内容不一致时必须停止，禁止覆盖。
- 新版本通过验收后，使用同一份本地 IPA 分别更新 GitHub、Gitee、Cloudflare；任一源失败不阻止其他源，记录失败并支持重试，不依赖先从 GitHub 下载。三个源全部完成下载校验后才能宣称同步完成。
- 本地持有凭据不代表永不过期；失效时重新授权，绝不要求用户把令牌发到聊天里。

- 原生正式发布入口：`native/scripts/publish-release.py`（在 native 目录下为 `scripts/publish-release.py`），操作说明见 `native/docs/local-publishing.md`。每次发布必须归档并执行三源发布，不再仅发布 GitHub。

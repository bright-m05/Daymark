# 本地三源发布

用户指定的固定路径（同时记录于项目 AGENTS.md）：

- 凭据：`/home/bright/bright_workspace/Daymark/All_Token.txt`，JSON，权限 `0600`。
- 正式包：`/home/bright/bright_workspace/Daymark/ipas`。

凭据字段：`GITHUB_TOKEN`、`GITEE_TOKEN`、`CLOUDFLARE_API_TOKEN`、`CLOUDFLARE_ACCOUNT_ID`。不要打印文件内容或将其提交到 Git。该文件是本地明文私有文件，不是加密保险箱。

## 每个版本的固定流程

完成核心测试、iOS 构建和验收后，使用同一 IPA 执行：

```sh
python3 scripts/publish-release.py /path/to/accepted.ipa \
  --notes /path/to/release-notes.md --target <验收通过的Git提交SHA> --publish
```

不加 `--publish` 时只校验、归档，不发布。脚本读取 IPA 内的语义版本和构建号，不靠传入文件名判断版本。新建 GitHub release 需要明确提交 SHA；Gitee 的独立下载仓库使用 master。

脚本独立并发发布 GitHub、Gitee 和 Cloudflare，不先访问 GitHub 获取安装包。某个源失败不阻止其他源；退出码非零表示仍有源待处理。每个源均通过匿名下载检查文件长度和 SHA-256，结果写入 `*.publish.json`，校验文件为 `*.ipa.sha256`。

重试失败源：

```sh
python3 scripts/publish-release.py /home/bright/bright_workspace/Daymark/ipas/Daymark-1.6.16-29.ipa \
  --sources gitee --publish
```

同名已发布 IPA 必须校验一致，禁止覆盖；拒绝发布低于该源 latest 的版本；同一语义版本不能归档第二个构建。新 GitHub release 先上传到草稿并检查 digest 后公开；Gitee 创建 release 后上传附件，上传失败会记录失败，下次运行补传。三源发布不具有跨服务原子性，只有三个源均验证成功才算完成。

运行依赖：Python 3 + requests、Node.js、Wrangler。Wrangler 4.168.0 已保存到 `/home/bright/.local/share/daymark/publish-tools/node_modules/wrangler/bin/wrangler.js`，不依赖临时目录，也可用 `--wrangler` 指定其他安装。

旧 Cloudflare 单源 Actions 同步已停用，配套的 GITEE_TOKEN / CLOUDFLARE_API_TOKEN 仓库 Secrets 已移除。正式本地三源发布以本脚本和指定的本地凭据文件为准，凭据失效需重新授权。该脚本不会自行构建/判定 UI 验收，不安装后台定时任务。

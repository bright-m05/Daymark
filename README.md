# Daymark · iOS

**Days since. Days until.**

SwiftUI + WidgetKit，iOS 26，面向 SideStore 侧载。当前是原生第一阶段验证版：日子新增/编辑、公历倒数与记录、精确时分、年度重复、共享日历界面、小号小组件选择日子、实际 App Group/小组件读取版本检查。

不是网页套壳。核心记录和小组件读取不依赖网络，也不需要 Scriptable。

## 当前范围

完整主页/侧栏动画、农历、子日历、五种主题、排序/删除、头像与语言、网页完整迁移在第二阶段；须先完成下方 SideStore 真机共享验证。不会将演示账号登录当成真实账号服务。现有网页不受此仓库影响。

## 免费构建

公开仓库 GitHub Actions → **Build Daymark iOS** → 最新成功运行 → 下载 **Daymark-SideStore** artifact，解压得到 IPA。标准 `macos-26` runner，artifact 保存 7 天，无付费签名服务。

构建会执行 Swift 模型测试、模拟器编译、真机 SDK 编译、App/扩展结构和 entitlement 检查。产物有临时 ad-hoc 签名供 SideStore 读取权限；**不能直接安装，必须由 SideStore 重新签名**。Apple ID/密码只交给你自己的 SideStore，不放在本仓库或 Actions。

本地 macOS：安装 Xcode 26+ 和 XcodeGen，执行 `bash scripts/build-ios.sh`。

Ubuntu 可运行核心测试：

```sh
docker run --rm --user "$(id -u):$(id -g)" -e HOME=/tmp \
  -v "$PWD/DaymarkCore:/workspace" -w /workspace swift:6.2-noble swift test
```

## 手机验收顺序

1. SideStore 导入 IPA，保留 **DaymarkWidget** 扩展。
2. 打开 Daymark → 左上角小组件按钮 → 确认「共享目录可用」。
3. 添加测试日子，长按桌面添加 Daymark 小号小组件。
4. 改名字/日期，再回到连接页点击「重新检查并请求刷新」，比对 App 保存版本与小组件读取版本。iOS 可能延后刷新，读取记录只证明扩展读过数据，不是屏幕刷新时间保证。
5. 配置两个小组件分别选择不同日子，点击小组件应进入对应详情。
6. 用 SideStore 续签并覆盖安装更新（不要卸载），再次验证数据和小组件。

App 和扩展从自身 provisioning profile 与 SideStore 的 `ALTAppGroups` 提示读取实际组名，再由系统确认容器可访问性。找不到或有多个容器时停止写入并显示错误，不假装共享成功。数据损坏/高版本数据也不会自动重置，保留恢复副本。

没有真实 SideStore/iPhone 验收结果前，不承诺任意 SideStore 版本都可正确重签 App Groups。请记录 iOS、SideStore 版本和连接页状态排查。

## 结构

- `DaymarkCore/`：可在 Linux/macOS 测试的计时、数据校验、原子持久化、签名元数据解析。
- `Shared/`：App 与 Widget 共用的 SwiftUI 日历及共享容器解析。
- `DaymarkApp/`、`DaymarkWidget/`：原生 App、WidgetKit + AppIntents。
- `project.yml`、`Config/`：可复现 Xcode 工程和配置。
- `scripts/`：构建与产物校验；没有私密证书。

依据：[Apple App Groups](https://developer.apple.com/documentation/xcode/configuring-app-groups)、[SideStore FAQ](https://docs.sidestore.io/docs/faq)、[GitHub Actions 费用](https://docs.github.com/en/actions/concepts/billing-and-usage)。

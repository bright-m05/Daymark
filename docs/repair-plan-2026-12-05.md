# 已确认原生修复执行计划

Goal: 实施 docs/screenshot-map.md 的最新确认项，再用同一构建的 iOS 26 全量截图替换原型图。
Architecture: 复用 SwiftUI 共享组件；一级导航与二级栈分离；系统 Alert 统一双按钮；更新检查与安装分离。

- [x] HomeView/SettingsViews/SharingStatusView：菜单 Daymark、Widgets、Language、About；头像进入资料；同步/备份移入资料；小组件独立一级页与深链；侧栏头像列对齐和卡片避开状态栏；FAB 48→56。
- [x] DayHistoryGrid/DayDetailView：开始日期/目标日期；空子日历明确创建行，已有列表保留加号。
- [x] 所有确认弹窗：confirmationDialog→alert，双按钮；用户名使用原生带输入 Alert；保留系统大字号。
- [x] AppUpdateChecker/AboutView：刷新图标原位旋转；检查不安装；结果 Alert；用户确认后探测线路、交接 SideStore。
- [x] UI 测试：更新导航路径、空状态、原生 Alert 和用户确认更新；覆盖更新成功/最新/失败；截图名全部保留对应真实状态，补独立编辑图。
- [x] 本地 Swift parse/Core tests/versioncheck；GitHub Actions 设备构建、iOS 26 完整 UI 测试与 WidgetKit 截图。
- [x] 逐张检查截图、全量生成新截图关系图（不混旧图），交付 IPA 和验收记录。

用户确认本轮提供未登录游客入口、登录和云同步界面，后端暂不接入；不能用本地假登录冒充服务。未实现节点保留明确标识。系统极大字号可能调整 Alert 排列，按系统可读性处理。

执行记录：2026-12-05，提交 7e4f0a0 已推送，设备构建 47491311344、完整模拟器验收 47491313819 已启动。Swift parse 与版本检查通过；本地 Core 首次运行命中旧路径缓存，改用临时 scratch 路径重跑。

验收 b322f8e：设备构建 47491486564 成功；iOS 26 完整测试 47491494368 为 10/11 通过。设置测试唯一失败为系统 Alert TextField 不继承 SwiftUI accessibilityIdentifier；原生 AX 证据显示字段存在且按钮横排。仅改测试为 Alert 内首个 TextField 定位，补测 settings，不改 App 源码。44 项核心测试通过。

设置补测 47494316156 因全新模拟器键盘首次引导失败：XCTest 点击引导 Continue 时自动取消了用户名 Alert。新增测试前置步骤，在普通添加表单先处理系统键盘引导，再执行设置验收；不改 App。

最终补测 47495354070 设置流程通过。全部 82 个截图状态重新截取，来自相同 App 源码的 iOS 26.5 / iPhone 17；补测只更改 XCTest 兼容性，设备 IPA 未变。详细证据见 docs/repair-acceptance-2026-12-05.md。

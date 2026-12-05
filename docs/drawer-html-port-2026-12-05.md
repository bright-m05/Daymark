# 侧栏 HTML 移植核对

用户确认：97% 等比缩放，3° 顺时针倾斜，电池上下留白接近。

提交 aa7a1cc，1.6.1 build 9。所有一级页复用 HomeView 卡片变换；状态栏留在原位。iPhone 17 / iOS 26.5 截图中电池上下间距约 26pt / 28pt。原生安全区高于 HTML，底部裁切略多，未宣称逐像素一致。

构建 47501429264 成功。截图任务 47501476634 导出真实图片；testMainAreaCardNavigation 通过，覆盖取消、打开、切换各一级页和返回。testEditorCancellationAndHapticPreference 在 UI 查询快照时超时（DaymarkUITests.swift:678），任务总体失败，未宣称全量通过。

本轮证据：build/acceptance-1.6.1-9-aa7a1cc/drawer-review.html；原始截图保存在 screenshots/。未覆盖正式发布。

## 后续确认：2.7° / 上移 16pt

用户要求顶部略上移、下方露出圆角，并将倾斜改为 2.7°。提交 9f57da2（1.6.1 build 10）保持 97% 缩放，展开位置上移 16pt，所有一级页共享参数。

构建 47503416937 成功；模拟器任务 47503424960 成功，侧滑及编辑交互两项测试通过。检查首页、个人信息、小组件、语言、关于真实截图：顶部不碰电池，下方圆角露出。证据：build/acceptance-1.6.1-10-9f57da2/drawer-review.html。

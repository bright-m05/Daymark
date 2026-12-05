# 侧栏 HTML 移植核对

用户确认：97% 等比缩放，3° 顺时针倾斜，电池上下留白接近。

提交 aa7a1cc，1.6.1 build 9。所有一级页复用 HomeView 卡片变换；状态栏留在原位。iPhone 17 / iOS 26.5 截图中电池上下间距约 26pt / 28pt。原生安全区高于 HTML，底部裁切略多，未宣称逐像素一致。

构建 47501429264 成功。截图任务 47501476634 导出真实图片；testMainAreaCardNavigation 通过，覆盖取消、打开、切换各一级页和返回。testEditorCancellationAndHapticPreference 在 UI 查询快照时超时（DaymarkUITests.swift:678），任务总体失败，未宣称全量通过。

本轮证据：build/acceptance-1.6.1-9-aa7a1cc/drawer-review.html；原始截图保存在 screenshots/。未覆盖正式发布。

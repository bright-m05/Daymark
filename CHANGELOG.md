## 1.7.5 — 2026-12-09

- 收紧桌面小组件完整时间里数字之间、数字和时分单位之间的间距。

## 1.7.4 — 2026-12-09

- 桌面已保存的小组件也可单独设置天数或完整时间，并可切回跟随 App 设置。

## 1.7.3 — 2026-12-08

- 小组件的小时和分钟按实际位数排版，去掉一位数前的空位，数字过十时保持字号稳定。

## 1.7.2 — 2026-12-08

- 提升空状态说明的文字对比度，小组件连接详情改用统一设置行，扩大可点击区域并标明展开状态。顶部返回键复用栏内操作的完整 44 点触控范围。
- 小组件配置页退出时校验当前展示的配置，避免返回动画结束后停在空白页。

- 隔离被永久拒绝的同步记录，修正断线重试与复杂字符昵称。
- 本机资料缺失时重新从云端拉取，打开编辑页期间暂缓应用同步，增加从上一份本机资料恢复的入口。
- 提升浅深色下的计数可读性，补齐小组件空状态翻译和顶部操作的点击范围。

## 1.7.1 — 2026-12-08

- 小组件数字刷新时直接替换字形，时、分固定占两位宽，避免过十时整组缩放。

## 1.7.0 — 2026-12-08

- 新增账号密码登录、跨设备同步和冲突处理。
- 离线更改在联网后同步，继续支持手动备份和设备登录管理。

## 1.6.18 — 2026-12-07

- 侧栏仅在滑动成功并归位时轻触一次。普通导航、取消手势及重复选择保持安静。
- 自定义选项仍在实际切换时反馈，系统控件和排序交给 iOS。
- 成功提示保留给添加日子、创建子日历和删除整个日子。空名称只在首次拦截时发出警告，保存失败与界面错误提示同步。

## 1.6.17 — 2026-12-07

- 打开或收起侧栏、切换侧栏页面，以及点击首页「＋」时加入轻触感。
- 滑动开关侧栏或返回只在操作完成后反馈。短滑回弹、手势取消或等待确认时保持安静。
- 统一详情和编辑预览切换时间的选择反馈，重复选择当前首页筛选项时不再震动。

## 1.6.16 — 2026-12-06

- 共享卡片按钮取消系统按下变暗和禁用变灰反馈，保留禁用点击及辅助功能语义。
- “已经／还有”与数字组左边缘对齐，随数字区域平移；名称、背景和日期保持固定。

## 1.6.15 — 2026-12-06

- 详情卡片切换时间格式使用卡片内部状态，离开详情时再保存显示偏好，不再每次点击刷新整条记录。
- 固定名称、方向文字、背景与日期，仅数字和单位靠右展开收缩，变化数字使用像素滚动过渡，不使用渐隐渐显；遵循减少动态效果设置。

## 1.6.14 — 2026-12-06

- 侧栏切换卡片沿当前倾斜角度移入移出，移除额外固定 130pt 下沉；减少动态效果开启时保持水平移动。

## 1.6.13 — 2026-12-06

- 首页列表标题改为“日子”及实际筛选数量，与全部显示的条目一致。
- 子日历列表计数统一使用蓝灰色，不再继承卡片主题色。
- 详情页与编辑页共用固定范围的预览按钮，未设置精确时间时均禁用切换，避免预览抢占其他控件点击。
- 保留此前确认的卡片布局、小组件上下分隔线、侧栏左滑及暗色边缘优化。

## 1.6.12 — 2026-12-06

- 小组件名称下方增加与日期上方相同的分隔线，统一宽度、粗细、颜色及线条上下 8pt 间距。
- 保持小组件名称与日期左对齐、中央计数原有样式，App 横向卡片布局不变。

## 1.6.11 — 2026-12-06

- 侧边栏区域支持左滑收起，展开当前右侧卡片；保留横向方向锁定与取消回弹。
- 小组件恢复顶部名称、中央计数、底部横线与日期的原有左对齐布局，App 横向卡片保持不变。

## 1.6.10 — 2026-12-06

- 日历右侧恢复大号数字、方向文字在上、数字和单位在下的靠右布局，不再为另一种时间格式预留宽度而缩小数字。
- 保留左侧名称垂直居中、固定卡片高度、底部日期，以及未设精确时间不可切换的规则。

## 1.6.9 — 2026-12-06

- 所有日历主题统一为左侧名称垂直居中、右侧时间、底部日期；切换时间显示不再改变布局、字号或卡片高度。
- 未设置精确时间时禁用编辑预览切换，详情页保持同样限制。
- 首页列表计数统一为蓝灰色，名称保持正文色，顶部计数保留设置色。

## 1.6.8 — 2026-12-06

- 列表名称与计数固定使用随明暗模式适配的统一文字颜色，只有顶部计数使用日历设置的颜色。
- 编辑预览由固定尺寸按钮接收点击，内部图片与文字不参与点击，避免影响信息／样式切换。

## 1.6.7 — 2026-12-06

- 首页焦点及列表计数按实际背景检查文字对比，修复复古等浅色文字在卡片外不可见；卡片内保留原配色。
- 限制日历预览点击区域，木纹及照片背景不再截获信息／样式标签的点击。

## 1.6.6 — 2026-12-06

- 关于页版本信息使用与其他项目相同的设置行、字号和行高。
- 侧栏和返回动画共用屏幕卡片边缘样式，暗色模式增加细描边与柔和亮边，避免与背景融为一体。

## 1.6.5 — 2026-12-06

- 开启精确到时分时使用当前时分，同时保留已选日期。
- 侧栏切换卡片只移动到屏幕边界外，旧卡片离屏后立即切换并进入新卡片，缩短屏幕外等待。

## 1.6.4 — 2026-12-05

- 倒数日从首页列表、顶部卡片及小组件入口直接进入共用编辑页，保存或返回后回到首页。
- 记录日继续保留详情、子日历及独立编辑流程；未保存修改确认保持一致。

## 1.6.3 — 2026-12-05

- Commit custom tap/swipe returns directly to the navigation path without a second system pop animation.
- Ignore duplicate or stale return completions and disable both native pop gestures while custom navigation owns the interaction.

## 1.6.2 — 2026-12-05

- Lock shared horizontal navigation gestures against vertical scrolling until the touch ends.
- Preserve vertical scrolling on the next touch after completing or canceling navigation.

## 1.6.1 — 2026-12-05

- Lower the sidebar profile and menu together by 16 points.

- Match the approved drawer preview: 95% card scale, 2.7-degree tilt and fixed top-edge clearance.

- Restore the name-entry bottom sheet; keep confirmation-only dialogs native.
- Bold Today lettering and use each day’s saved text color for all counts.

- Move Widgets to the English sidebar and sync/backup into the guest profile.
- Add honest guest sign-in and cloud-sync screens without pretending to authenticate.
- Restore explicit chapter creation, refine drawer alignment, and enlarge the add button.
- Use native two-action alerts and require confirmation before downloading updates.

- Match Today lettering to the shared pixel-count style, with smaller Chinese and English glyphs.
- Make the default widget day a full-width labelled settings row.
- Present native screenshots as ordered, Chinese-labelled interaction flows.

## 1.6.0 — 2026-12-05

- Add main-area card navigation, adjusted drawer card position and shared avatar movement.
- Use one-line precise counts by default for new exact-time days and widget configurations.
- Add text-color overrides to every calendar theme and a traditional red-header classic calendar.
- Tighten homepage list spacing and open child calendars directly in their editable detail.

- Move default widget selection into widget settings and label saved widgets clearly.
- Open day details from desktop widgets, with setup fallback and unsaved-draft protection.
- Add chapter empty states and remove duplicate appearance separators.

- Add public-release update checks with SideStore installation handoff and download fallback.
- Add verified Gitee and Cloudflare package mirrors; probe download routes concurrently before handing the first reachable route to SideStore.
- Enforce stable semantic release versions and matching changelog entries before builds.

## 1.5.1 — 2026-12-04

- Remove the decorative hatch mark beside Today in the shared calendar face; keep the 20pt text and App icon.

## 1.5.0 — 2026-12-04

- Port the paper/grid HTML design to shared native app and widget components.
- Add frozen chapter detail before editing; align app counter refresh to minute boundaries.
- Fix integer overflow caused by user-edited chapter numbering.
- Preserve the selected widget configuration when opening its editor after relaunch.
- Expand native screenshot and regression coverage. See docs/native-migration-plan.md for acceptance status.

# Changelog

## 1.4.0 — 2026-12-03

- Paper-white, charcoal and violet visual system across native surfaces.
- Focus-day ticket with original pixel numerals and a shared graphic mark.
- Animated, accessible all/countdown/record filters with real counts and matching focus content.
- Preserve calendar themes, swipe actions, ordering, sidebar and native editing safety.
- Add useful empty states to filtered and organize views.

## 1.3.0 — 2026-12-03

- Add optional, semantic haptics for custom selections, successful saves and validation errors.
- Protect unsaved day and chapter edits on back navigation, including edge gestures.
- Make date/time wheel changes transactional, with explicit Cancel and Done.
- Remove empty organize groups and prioritize counts in chapter and organize rows.

## 1.2.2 — 2026-12-01

- Keep the home list count visible first; titles use the remaining width and truncate to one line with an ellipsis.

## 1.2.1 — 2026-12-01

- Refined shared surfaces, separators, sidebar selection and floating-button shadows.
- Unified app typography and row chevrons; added scalable text and long-name list fallback.
- Balanced the empty home screen and reduced excess profile spacing.
- Improved dark-mode semantic colors and accessibility-size theme selection.


## 1.2.0

- Complete local day management, lunar recurrence, chapter archives and five calendar themes.
- Shared SwiftUI design, sidebar, profile, language preview, native photo/date pickers.
- Portable backups and full web migration; safe replacement and local/shared storage reconciliation.
- Independent widget display configuration and CI visual workflow coverage.

## 1.1.3

- Native foundation and WidgetKit shared storage validation.

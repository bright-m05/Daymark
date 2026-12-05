# Daymark 1.6.0（6）验收记录

正式 IPA 来自提交 `ac6abcfe745de97f44ff46e5f17061ec8c63b47d`，生产构建 [47472609275](https://github.com/bright-m05/Daymark/actions/runs/47472609275)。后续 `0e7eb00` 只修改 UI 测试的动画状态等待，与此包的 App、Widget、Core、配置源码完全相同。

## 验证结果

- 43 项 Swift 核心测试通过：日期与农历、精确时间、默认显示迁移、持久化、严格稳定语义化版本、来源 URL 校验、并行线路探测与失败场景。
- [13b9557 全量模拟器](https://github.com/bright-m05/Daymark/actions/runs/47471424540)：10 项功能测试全部通过，包含真正的 SpringBoard WidgetKit 安装。远程交互专用测试按设计跳过，未计入通过数。
- [最终 App 源码全量模拟器](https://github.com/bright-m05/Daymark/actions/runs/47472612350)：9/10 通过；最后一个导航断言因测试在换卡结束前开始关闭手势而失败。
- [最终定向补测](https://github.com/bright-m05/Daymark/actions/runs/47474930087)：补充可观察的动画完成状态等待后，卡片导航与编辑取消/触感设置 2/2 通过。没有删除断言、固定延时或坐标绕过。
- 以上覆盖 10 个不同功能场景。未把失败的全量运行标记为全通过；相关失败由定向补测关闭。
- 真实 iPhone 17 / iOS 26 模拟器截图整理为 79 张，包含桌面小组件。新的独立截图评审评分 7.2/10，未确认严重遮挡、重叠或不可读；轻微问题另列于 `visual-review-2026-12-05.md`。

## 需求覆盖

| 需求 | 验收证据 |
| --- | --- |
| 首页日历和列表分区、压缩空白 | 首页及长标题截图、visual hierarchy 测试 |
| 五种主题文字配色、经典红顶白纸日历 | shared calendar acceptance gallery、编辑样式截图 |
| 精确时间默认单行天时分 | Core 默认/迁移测试、精确时间和组件配置测试 |
| 子日历点击直接编辑、空态创建邀请 | Days 测试包含创建、编辑、连续返回 |
| 样式分组仅一条分隔线 | 编辑样式实际截图 |
| 主区域滑动打开侧栏/返回、取消和完成 | main-area navigation 定向补测 |
| 侧栏位置、2.5° 倾斜、整卡进出、头像共享 | 主区域导航截图及动画逐帧复查 |
| 头像相册入口、取消后仍可操作 | photo picker 导航测试 |
| 默认小组件日子在小组件页面设置 | WidgetKit 安装测试和配置测试 |
| 小组件列表、名称/日子/格式、持久化 | widget configuration 保存与重启测试 |
| 点击组件进入记录；无效记录进入小组件页 | WidgetKit 实际点击及 deep-link 测试 |
| 外链不丢失未保存编辑、组件编辑退出保护 | widget draft protection 测试 |
| 检查更新、语义化版本与可用下载线路 | Core 网络选择测试、关于页实际检查、发布后下载校验 |

## 发布与一致性

版本遵循 `MAJOR.MINOR.PATCH`：`1.6.0`，独立构建号 `6`。App 与扩展版本一致，最低系统 iOS 26；两者 App Group 均为 `group.app.daymark.shared`。ZIP 完整性和 Info.plist 已校验。

IPA：`Daymark-1.6.0-6.ipa`，2,823,753 字节。

SHA-256：`fe3290bdeb0aee989b6450aa930f1ecce260fae896d8f761cb6d5cb42fee6632`。

- [GitHub 正式版](https://github.com/bright-m05/Daymark/releases/tag/v1.6.0)
- [Gitee 国内备用](https://gitee.com/bright-work/daymark-releases/releases/tag/v1.6.0)
- [Cloudflare 备用安装包](https://daymark-updates.bright-m05.workers.dev/releases/v1.6.0/Daymark-1.6.0-6.ipa)

本地逐源匿名下载校验结果保存于 `build/acceptance-1.6.0/final/published-download-verification.json`。网络可用性取决于用户实际网络，免费备用源不能保证所有国内运营商始终可用。

## 保留问题与验证边界

- 轻微视觉问题按用户要求只报告，不继续重做 UI；保留明确指定的 2.5° 倾斜、精确时间单行和示例邮箱。
- 首页“其他”计数排除焦点日子，而下面列表仍包含焦点日子，是已有的轻微信息分组不一致，暂未扩展处理。
- 二级页面的正向进入仍使用 NavigationStack，返回使用自定义手势；不宣称所有动画均为自定义。
- SideStore 真机签名安装、自动续签、重签名后的 App Group 权限和真实震动手感需要 iPhone 验证。
- 更新只能交给 SideStore 下载、签名和安装，跳转成功不代表安装成功；不支持无感替换 App。
- 桌面点击切换时间功能已按用户要求取消，不属于遗漏。

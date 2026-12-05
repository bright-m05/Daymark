#!/usr/bin/env python3
"""Render actual simulator attachments as Chinese-labelled, ordered user flows."""
import argparse, html, json, re, shutil
from pathlib import Path

parser = argparse.ArgumentParser()
parser.add_argument('root', type=Path, help='Contains preview/screenshots/manifest.json')
parser.add_argument('--version', required=True)
parser.add_argument('--require-complete', action='store_true', help='Reject missing screenshots instead of mixing in old evidence')
args = parser.parse_args()
root = args.root.resolve()
source = root / 'preview/screenshots'
dest = root / 'screenshots'
dest.mkdir(parents=True, exist_ok=True)
provenance = []
for group in json.loads((source / 'manifest.json').read_text()):
    for item in group['attachments']:
        name = item.get('suggestedHumanReadableName', '')
        original = source / item['exportedFileName']
        if original.suffix.lower() != '.png' or not re.match(r'(\d|native-|widgetkit-)', name):
            continue
        key = re.split(r'_\d+_', name)[0]
        # Omit the accessibility audit state from the user-facing page map.
        if key in {'17-relaunch-persistence', '20-home-accessibility-text', '21-style-accessibility-text'}:
            continue
        target = dest / (key + '.png')
        shutil.copyfile(original, target)
        provenance.append(dict(file=str(target), original=str(original), name=name, timestamp=item.get('timestamp'), run=item.get('sourceRun')))
(root / 'screenshot-sources.json').write_text(json.dumps(provenance, ensure_ascii=False, indent=2))

# Order follows the user's journey, not test execution or filename sorting.
flows = [
('home','首页与整理','查看日子、切换类别，再整理顺序。',[
('01-home-empty','首次进入','没有日子时的首页'),('05-home-record','记录日首页','像素数字优先展示'),('18-home-populated-pinned','倒数日 · 就是今天','置顶日子与其他日子'),('25-record-filter','筛选记录日','切换列表类别'),('26-filter-empty','筛选空状态','没有符合条件的日子'),('09-organize','整理日子','排序与置顶')]),
('create','添加与编辑','从输入信息到保存；错误与取消也在同一条流程里。',[
('02-add-form','添加日子','填写名称、类型和日期'),('03-name-validation','名称未填写','输入位置的错误提示'),('23-date-selection','选择日期','年月日选择'),('27-editor-time-sheet','精确时间','小时与分钟选择'),('28-editor-long-precise-info','完整表单','长名称与精确时间'),('24-unsaved-changes','放弃修改确认','保护尚未保存的内容'),('17-relaunch-persistence','保存后重新打开','核对数据仍然保留')]),
('styles','日历样式','同一个日历组件，五种外观。',[
('04-style-minimal','简约','蓝白方格纸'),('04-style-classic','经典','红色页眉与暖白纸页'),('04-style-retro','复古','木纹主题'),('04-style-solid','纯色','选择背景与文字颜色'),('04-style-custom','自定义','使用相册背景'),('29-editor-long-precise-style','编辑外观','长名称与精确时间的预览')]),
('details','详情与子日历','进入详情，再查看和编辑子日历。',[
('06-detail','日子详情','日历本与记录信息'),('07-chapters','子日历列表','已保存的阶段'),('08-chapter-editor','编辑子日历','点击条目直接进入编辑'),('19-long-title-detail','长名称详情','标题的截断规则')]),
('navigation','侧栏与页面切换','以下是手势中的关键帧，不是动画录像。',[
('10-sidebar','打开侧栏','主卡片向右推开'),('58-sidebar-widgets','小组件侧栏状态','完整屏幕尺寸卡片'),('59-sidebar-language','语言侧栏状态','完整屏幕尺寸卡片'),('60-sidebar-about','关于侧栏状态','完整屏幕尺寸卡片'),('39-main-pan-cancelled','取消打开侧栏','短距离拖动后收回'),('40-main-pan-sidebar','完成打开侧栏','主区域拖动到展开状态'),('41-sidebar-switched-card','切换右侧页面','从侧栏选择页面'),('42-main-back-cancelled','取消返回','当前页面保留'),('43-main-back-completed','完成返回','回到上一级页面')]),
('profile','个人信息与设置','头像、个人资料和全局设置。',[
('11-profile','个人信息','本机资料与触感反馈'),('12-profile-edit','修改用户名','编辑个人名称'),('44-profile-shared-avatar','个人页头像','共享头像回到个人页'),('46-profile-photo-picker','选择头像','系统相册选择器加载状态'),('45-profile-avatar-in-sidebar','头像移入侧栏','同一头像跟随页面状态'),('12b-sidebar-from-profile','个人页打开侧栏','头像位置衔接'),('13-language-english','语言设置','切换后的英文界面'),('14-about','关于 Daymark','版本、联系方式与功能入口'),('51-about-update-check','检查更新','当前版本检查结果'),('16-backup','数据备份','本地数据导出与恢复')]),
('widgets','小组件设置','选择默认日子，再创建、保存或修改小组件。',[
('15-widget-guide','小组件指南','默认日子与添加说明'),('30-sharing-guide','设置入口','从侧栏 Widgets 进入小组件'),('47-widget-default-day','默认展示日子','未单独设置时显示的日子'),('31-sharing-status-and-configurations','共享状态与我的小组件','查看已保存的小组件'),('32-widget-configuration-create','新建小组件','填写小组件名称'),('33-widget-configuration-day-picker','选择展示日子','指定小组件对应的记录'),('34-widget-configuration-precise','精确时间显示','默认显示天、时、分'),('35-widget-configuration-saved','保存小组件','返回已保存列表'),('36-widget-configuration-edit','修改小组件','调整显示方式'),('37-widget-configuration-relaunch','重新打开小组件设置','核对保存结果'),('38-sharing-connection-details','共享连接详情','查看本机与扩展的连接状态')]),
('desktop','iOS 桌面小组件','本组是真正的系统桌面 WidgetKit 截图。',[
('widgetkit-search-results','搜索 Daymark','系统小组件库'),('widgetkit-system-picker','添加小号组件','系统组件预览'),('widgetkit-home-system-small','桌面显示效果','已安装在主屏幕上的小组件'),('widgetkit-tap-day-detail','点击进入详情','打开组件对应的日子')]),
('protection','跳转与编辑保护','从小组件进入 App 时，保留正在编辑的内容。',[
('48-widget-link-draft-protection','未保存内容保护','跳转前先确认'),('49-empty-widget-settings-link','未选择日子的跳转','打开小组件设置'),('50-stale-widget-settings-link','记录失效后的跳转','回到小组件设置')]),
('accessibility','长文字与大字号','检查可读性及滚动布局。',[
('52-edit-day','编辑日子','独立编辑界面'),('53-login-guest','登录与游客入口','账号服务尚未接通'),('54-login-unavailable','登录服务提示','真实系统弹窗'),('55-cloud-sync-guest','游客同步状态','云同步尚未开放'),('56-update-available','发现新版本','原生弹窗，测试版本数据'),('57-update-failed','检查更新失败','原生弹窗，测试网络故障'),('20-home-accessibility-text','大字号首页','辅助功能文字大小'),('21-style-accessibility-text','大字号样式页','滚动后的预览位置')]),
]
for density, title in [('regular','日历本'),('compact','紧凑日历'),('widget','小组件尺寸')]:
    cases = [('countdown-24','倒数 24 天'),('record-128','记录 128 天'),('zero','从 0 天开始'),('today','就是今天'),('precise','完整时间')]
    rows = [(f'native-shared-{density}-{key}',label,'共享组件的 App 内测试预览') for key,label in cases]
    if density == 'widget':
        rows += [(f'native-shared-widget-theme-{key}',label+'主题','共享组件的 App 内测试预览') for key,label in [('minimal','简约'),('classic','经典'),('retro','复古'),('solid','纯色'),('custom','自定义')]]
    flows.append(('component-'+density,title+' · 状态对照','这是共享组件测试页，用于核对排版；不是系统桌面截图。',rows))

available = {Path(p['file']).stem for p in provenance}
labels = {key: dict(title=title, note=note) for _,_,_,rows in flows for key,title,note in rows}
assert not available-labels.keys(), 'Missing Chinese titles: '+str(available-labels.keys())
nodes = json.loads((Path(__file__).parent/'screenshot-map.json').read_text())
if args.require_complete:
    required = {key for node in nodes for key in node['screens']} | {key for key in labels if key.startswith('native-shared-')}
    assert required <= available, 'Missing fresh screenshots: '+str(sorted(required-available))
# Keep component test previews out of the real navigation tree.
reference = [dict(key=key, **labels[key]) for key in labels if key.startswith('native-shared-') and key in available]
for node in nodes:
    node['states'] = [dict(key=key, **labels[key]) for key in node.pop('screens') if key in available]
    if not node['states'] and 'status' not in node:
        node['status'] = 'missing'
        node['note'] = '已有功能，本次截图中暂未收录。'
covered = {state['key'] for node in nodes for state in node['states']} | {item['key'] for item in reference}
assert available == covered, 'Unmapped screenshots: '+str(available-covered)
payload = json.dumps(dict(version=args.version, nodes=nodes, reference=reference, count=len(available)),ensure_ascii=False).replace('<','\\u003c')
template=(Path(__file__).parent/'screenshot-map.html').read_text()
(root/'screenshots.html').write_text(template.replace('__MAP_DATA__',payload))
print(f'Rendered {len(available)} screenshots in {len(nodes)} connected page nodes: {root}/screenshots.html')

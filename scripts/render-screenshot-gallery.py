#!/usr/bin/env python3
"""Render actual simulator attachments as Chinese-labelled, ordered user flows."""
import argparse, html, json, re
from pathlib import Path
from PIL import Image

parser = argparse.ArgumentParser()
parser.add_argument('root', type=Path, help='Contains preview/screenshots/manifest.json')
parser.add_argument('--version', required=True)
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
        target = dest / (key + '.jpg')
        image = Image.open(original).convert('RGB')
        image.thumbnail((604, 1310))
        image.save(target, quality=94)
        provenance.append(dict(file=str(target), original=str(original), name=name, timestamp=item.get('timestamp')))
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
('10-sidebar','打开侧栏','主卡片向右推开'),('39-main-pan-cancelled','取消打开侧栏','短距离拖动后收回'),('40-main-pan-sidebar','完成打开侧栏','主区域拖动到展开状态'),('41-sidebar-switched-card','切换右侧页面','从侧栏选择页面'),('42-main-back-cancelled','取消返回','当前页面保留'),('43-main-back-completed','完成返回','回到上一级页面')]),
('profile','个人信息与设置','头像、个人资料和全局设置。',[
('11-profile','个人信息','本机资料与触感反馈'),('12-profile-edit','修改用户名','编辑个人名称'),('44-profile-shared-avatar','个人页头像','共享头像回到个人页'),('46-profile-photo-picker','选择头像','系统相册选择器'),('45-profile-avatar-in-sidebar','头像移入侧栏','同一头像跟随页面状态'),('12b-sidebar-from-profile','个人页打开侧栏','头像位置衔接'),('13-language-english','语言设置','切换后的英文界面'),('14-about','关于 Daymark','版本、联系方式与功能入口'),('51-about-update-check','检查更新','当前版本检查结果'),('16-backup','数据备份','本地数据导出与恢复')]),
('widgets','小组件设置','选择默认日子，再创建、保存或修改小组件。',[
('15-widget-guide','小组件指南','默认日子与添加说明'),('30-sharing-guide','设置入口','从关于页进入小组件'),('47-widget-default-day','默认展示日子','未单独设置时显示的日子'),('31-sharing-status-and-configurations','共享状态与我的小组件','查看已保存的小组件'),('32-widget-configuration-create','新建小组件','填写小组件名称'),('33-widget-configuration-day-picker','选择展示日子','指定小组件对应的记录'),('34-widget-configuration-precise','精确时间显示','默认显示天、时、分'),('35-widget-configuration-saved','保存小组件','返回已保存列表'),('36-widget-configuration-edit','修改小组件','调整显示方式'),('37-widget-configuration-relaunch','重新打开小组件设置','核对保存结果'),('38-sharing-connection-details','共享连接详情','查看本机与扩展的连接状态')]),
('desktop','iOS 桌面小组件','本组是真正的系统桌面 WidgetKit 截图。',[
('widgetkit-search-results','搜索 Daymark','系统小组件库'),('widgetkit-system-picker','添加小号组件','系统组件预览'),('widgetkit-home-system-small','桌面显示效果','已安装在主屏幕上的小组件'),('widgetkit-tap-day-detail','点击进入详情','打开组件对应的日子')]),
('protection','跳转与编辑保护','从小组件进入 App 时，保留正在编辑的内容。',[
('48-widget-link-draft-protection','未保存内容保护','跳转前先确认'),('49-empty-widget-settings-link','未选择日子的跳转','打开小组件设置'),('50-stale-widget-settings-link','记录失效后的跳转','回到小组件设置')]),
('accessibility','长文字与大字号','检查可读性及滚动布局。',[
('20-home-accessibility-text','大字号首页','辅助功能文字大小'),('21-style-accessibility-text','大字号样式页','滚动后的预览位置')]),
]
for density, title in [('regular','日历本'),('compact','紧凑日历'),('widget','小组件尺寸')]:
    cases = [('countdown-24','倒数 24 天'),('record-128','记录 128 天'),('zero','从 0 天开始'),('today','就是今天'),('precise','完整时间')]
    rows = [(f'native-shared-{density}-{key}',label,'共享组件的 App 内测试预览') for key,label in cases]
    if density == 'widget':
        rows += [(f'native-shared-widget-theme-{key}',label+'主题','共享组件的 App 内测试预览') for key,label in [('minimal','简约'),('classic','经典'),('retro','复古'),('solid','纯色'),('custom','自定义')]]
    flows.append(('component-'+density,title+' · 状态对照','这是共享组件测试页，用于核对排版；不是系统桌面截图。',rows))

available = {Path(p['file']).stem for p in provenance}
known = {key for _,_,_,rows in flows for key,_,_ in rows}
assert not available-known, 'Add Chinese captions for: '+str(sorted(available-known))
sections=[]; navigation=[]; count=0
for section,title,description,rows in flows:
    rows=[r for r in rows if r[0] in available]
    if not rows: continue
    navigation.append(f'<a href="#{section}">{html.escape(title)}</a>')
    cards=[]
    for index,(key,label,note) in enumerate(rows,1):
        count+=1
        cards.append(f'''<figure><figcaption><span class="step">{index:02d}</span><div><h3>{html.escape(label)}</h3><p>{html.escape(note)}</p></div></figcaption><button class="screen" data-image="screenshots/{key}.jpg" data-title="{html.escape(title+' · '+label,quote=True)}" aria-label="放大：{html.escape(label,quote=True)}"><img loading="lazy" src="screenshots/{key}.jpg" alt="{html.escape(label,quote=True)}"></button></figure>''')
    sections.append(f'<section id="{section}"><header><span class="node"></span><h2>{html.escape(title)}</h2><p>{html.escape(description)}</p><span class="count">{len(rows)} 个画面</span></header><div class="flow">'+''.join(cards)+'</div></section>')
css='''
:root{color-scheme:light;--paper:#f6f5f1;--ink:#22231f;--muted:#6e7169;--line:#d7d9d0;--accent:#6863aa}*{box-sizing:border-box}html{scroll-behavior:smooth;scroll-padding-top:86px}body{margin:0;background:var(--paper);color:var(--ink);font-family:-apple-system,BlinkMacSystemFont,"Segoe UI","Noto Sans CJK SC",sans-serif}main,.intro{max-width:1500px;margin:auto;padding:32px 42px}.intro{padding-bottom:22px}h1{font-size:30px;letter-spacing:-.6px;font-weight:600;margin:12px 0}p{line-height:1.65}.eyebrow{font-size:12px;color:var(--accent);letter-spacing:1.5px}.intro p{font-size:14px;color:var(--muted);max-width:760px}.meta{display:flex;gap:18px;align-items:center;font-size:13px;color:var(--muted)}.meta a{color:var(--accent);text-underline-offset:4px}nav{position:sticky;top:0;z-index:3;background:#f6f5f1f5;border-block:1px solid var(--line);display:flex;gap:6px;padding:12px 32px;overflow:auto;backdrop-filter:blur(12px)}nav a{font-size:13px;text-decoration:none;white-space:nowrap;color:var(--muted);padding:8px 12px;border-radius:8px}nav a:hover,nav a:focus-visible{background:#e9e7f3;color:var(--accent)}main{border-left:1px solid var(--line);padding-top:12px}section{padding:24px 0 36px}section>header{position:relative;margin-bottom:22px}h2{margin:0;font-size:21px;font-weight:600}section>header p{font-size:13px;color:var(--muted);margin:8px 0}.node{position:absolute;left:-48px;top:7px;width:11px;height:11px;background:var(--accent);border:3px solid var(--paper);border-radius:50%}.count{font-size:11px;letter-spacing:.5px;color:var(--muted)}.flow{display:flex;gap:40px;overflow:auto;padding:0 8px 20px 0;scroll-snap-type:x proximity;scrollbar-color:#c8c6d5 transparent;scrollbar-width:thin}figure{margin:0;flex:0 0 240px;position:relative;scroll-snap-align:start}figure:not(:last-child):after{content:'→';position:absolute;left:calc(100% + 8px);top:260px;color:#a4a499;font-size:22px}figcaption{height:78px;display:flex;gap:12px;align-items:flex-start}.step{font:12px ui-monospace,monospace;color:var(--accent);padding-top:4px}h3{font-size:15px;font-weight:500;margin:0 0 5px}figcaption p{margin:0;font-size:12px;color:var(--muted)}.screen{padding:0;border:1px solid #dddcd5;border-radius:25px;overflow:hidden;display:block;width:100%;background:#fff;cursor:zoom-in;box-shadow:0 3px 10px #29262108}.screen img{display:block;width:100%;height:auto}.screen:focus-visible{outline:3px solid var(--accent);outline-offset:3px}dialog{max-width:96vw;max-height:96vh;padding:14px;border:1px solid var(--line);border-radius:20px;background:var(--paper)}dialog::backdrop{background:#151614b8;backdrop-filter:blur(5px)}.viewer-head{display:flex;align-items:center;justify-content:space-between;gap:20px;margin-bottom:12px;font-size:14px}.viewer-head button{border:0;background:transparent;min-width:44px;min-height:36px;font-size:20px;cursor:pointer}dialog img{display:block;max-height:80vh;max-width:85vw;margin:auto;border-radius:16px}footer{font-size:12px;color:var(--muted);padding:20px 0}@media(max-width:650px){main,.intro{padding-inline:20px}h1{font-size:25px}nav{padding-inline:12px}.node{left:-26px}figure{flex-basis:225px}.flow{gap:30px}figure:not(:last-child):after{left:calc(100% + 4px)}.meta{flex-wrap:wrap;gap:12px}}@media(prefers-reduced-motion:reduce){html{scroll-behavior:auto}}
'''
js='''const viewer=document.querySelector('dialog'),picture=viewer.querySelector('img'),caption=viewer.querySelector('[data-caption]');const screens=[...document.querySelectorAll('.screen')];let current=0;function show(i){current=(i+screens.length)%screens.length;picture.src=screens[current].dataset.image;picture.alt=caption.textContent=screens[current].dataset.title}screens.forEach((button,i)=>button.addEventListener('click',()=>{show(i);viewer.showModal()}));viewer.querySelector('button').addEventListener('click',()=>viewer.close());viewer.addEventListener('click',event=>{if(event.target===viewer){const r=viewer.getBoundingClientRect();if(event.clientX<r.left||event.clientX>r.right||event.clientY<r.top||event.clientY>r.bottom)viewer.close()}});viewer.addEventListener('keydown',event=>{if(event.key==='ArrowRight'){event.preventDefault();show(current+1)}if(event.key==='ArrowLeft'){event.preventDefault();show(current-1)}});'''
version=html.escape(args.version)
(root/'screenshots.html').write_text(f'''<!doctype html><html lang="zh-CN"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Daymark {version} · 原生界面流程</title><style>{css}</style></head><body><div class="intro"><span class="eyebrow">DAYMARK · NATIVE IOS</span><h1>原生界面，按使用流程展开。</h1><p>从一个日子的创建，到桌面上的小组件。沿连接线依次查看；每组可横向滚动，点击截图可放大，左右方向键切换。全部为真实模拟器截图。</p><div class="meta"><span>版本 {version}</span><span>{count} 个画面</span><span>iPhone 17 · iOS 26</span></div></div><nav aria-label="界面流程导航">{''.join(navigation)}</nav><main>{''.join(sections)}<footer>截图记录的是页面状态，不能替代真实设备的手势、动画和触感体验。组件状态对照页与真正的系统桌面截图已分别标注。</footer></main><dialog aria-label="截图预览"><div class="viewer-head"><span data-caption></span><button aria-label="关闭预览">×</button></div><img alt=""></dialog><script>{js}</script></body></html>''')
print(f'Rendered {count} screenshots in {len(sections)} ordered flows: {root}/screenshots.html')

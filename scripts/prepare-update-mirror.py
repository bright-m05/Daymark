#!/usr/bin/env python3
"""Mirror only an existing, public stable GitHub release. No live proxying."""
import argparse, hashlib, json, os, plistlib, re, shutil, subprocess, tempfile, zipfile
from pathlib import Path
parser=argparse.ArgumentParser()
parser.add_argument('--gh',default=os.environ.get('GH_BIN','gh'))
parser.add_argument('--tag',default=None)
args=parser.parse_args()
root=Path(__file__).resolve().parents[1]
endpoint='repos/bright-m05/Daymark/releases/' + ('tags/'+args.tag if args.tag else 'latest')
release=json.loads(subprocess.check_output([args.gh,'api',endpoint]))
tag=release['tag_name']
assert not release['draft'] and not release['prerelease'] and re.fullmatch(r'v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)',tag),'Stable semantic releases only'
assets=[a for a in release['assets'] if re.fullmatch(r'Daymark-'+re.escape(tag[1:])+r'-[1-9][0-9]*\.ipa',a['name'])]
assert len(assets)==1,'Expected exactly one Daymark IPA'
asset=assets[0];name=asset['name']
assert asset['browser_download_url']==f'https://github.com/bright-m05/Daymark/releases/download/{tag}/{name}'
public=root/'build/update-mirror/public';target=public/'releases'/tag/name
target.parent.mkdir(parents=True,exist_ok=True)
with tempfile.TemporaryDirectory() as temp:
 subprocess.run([args.gh,'release','download',tag,'--repo','bright-m05/Daymark','--pattern',name,'--dir',temp],check=True)
 ipa=Path(temp)/name; raw=ipa.read_bytes(); digest=hashlib.sha256(raw).hexdigest()
 assert len(raw)==asset['size'] and len(raw)<25*1024*1024,'Invalid size or exceeds free static asset limit'
 if asset.get('digest'): assert asset['digest']=='sha256:'+digest,'GitHub digest mismatch'
 with zipfile.ZipFile(ipa) as z:
  assert z.testzip() is None
  info=plistlib.loads(z.read('Payload/Daymark.app/Info.plist'))
  assert info['CFBundleIdentifier']=='app.daymark.ios' and info['CFBundleShortVersionString']==tag[1:]
  assert name==f"Daymark-{info['CFBundleShortVersionString']}-{info['CFBundleVersion']}.ipa"
 shutil.copy2(ipa,target)
manifest={'tag_name':tag,'draft':False,'prerelease':False,'published_at':release['published_at'],'assets':[{'name':name,'size':asset['size'],'digest':'sha256:'+digest,'browser_download_url':f'https://daymark-updates.white-bright.workers.dev/releases/{tag}/{name}'}]}
(public/'latest.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2)+'\n')
(public/'_headers').write_text('/latest.json\n  Cache-Control: public, max-age=60\n/releases/*\n  Cache-Control: public, max-age=31536000, immutable\n  Content-Type: application/octet-stream\n  X-Content-Type-Options: nosniff\n')
(public/'index.html').write_text('<!doctype html><meta charset="utf-8"><title>Daymark 更新备用源</title><h1>Daymark 更新备用源</h1><p>仅镜像 GitHub 已发布的正式版。<a href="https://github.com/bright-m05/Daymark/releases">正式发布页面</a></p>')
print(json.dumps({'tag':tag,'file':str(target),'sha256':digest,'bytes':asset['size']},ensure_ascii=False))

#!/usr/bin/env python3
"""Publish one accepted local IPA independently to all three distribution sources."""
import argparse, concurrent.futures, datetime, fcntl, hashlib, json, os, plistlib
import re, shutil, subprocess, tempfile, zipfile
from pathlib import Path
import requests

CREDENTIALS = Path('/home/bright/bright_workspace/Daymark/All_Token.txt')
ARCHIVE = Path('/home/bright/bright_workspace/Daymark/ipas')
GH = 'https://api.github.com/repos/bright-m05/Daymark'
GT = 'https://gitee.com/api/v5/repos/bright-work/daymark-releases'
CF = 'https://daymark-updates.white-bright.workers.dev'
UA = 'Daymark-Publisher/1.0'


def version(value):
    if not re.fullmatch(r'(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)', value):
        raise ValueError('Only stable semantic versions are accepted')
    return tuple(map(int, value.split('.')))


def inspect_ipa(path):
    raw = path.read_bytes()
    if not 0 < len(raw) < 25 * 1024 * 1024:
        raise ValueError('IPA exceeds the Cloudflare static asset limit or is empty')
    with zipfile.ZipFile(path) as z:
        if z.testzip() is not None:
            raise ValueError('Damaged IPA')
        info = plistlib.loads(z.read('Payload/Daymark.app/Info.plist'))
    v, build = info['CFBundleShortVersionString'], str(info['CFBundleVersion'])
    version(v)
    if info['CFBundleIdentifier'] != 'app.daymark.ios' or not re.fullmatch('[1-9][0-9]*', build):
        raise ValueError('Unexpected bundle identity or build number')
    return dict(version=v, build=build, tag='v'+v, name=f'Daymark-{v}-{build}.ipa',
                size=len(raw), sha256=hashlib.sha256(raw).hexdigest())


def archive_ipa(path, directory=ARCHIVE):
    meta = inspect_ipa(path)
    directory.mkdir(parents=True, exist_ok=True)
    dest = directory / meta['name']
    for existing in directory.glob(f'Daymark-{meta["version"]}-*.ipa'):
        if existing.name != meta['name']:
            raise ValueError('This semantic version already has a different archived build')
    if dest.exists():
        if hashlib.sha256(dest.read_bytes()).hexdigest() != meta['sha256']:
            raise ValueError('Archived IPA conflict; refusing overwrite')
    else:
        # Atomic creation without overwriting an existing accepted artifact.
        with tempfile.NamedTemporaryFile(dir=directory, delete=False) as f:
            temp = Path(f.name)
            f.write(path.read_bytes())
        try:
            os.link(temp, dest)
        finally:
            temp.unlink()
    (directory / (meta['name']+'.sha256')).write_text(meta['sha256']+'  '+meta['name']+'\n')
    return dest, meta


def credentials(path):
    if path.is_symlink() or path.stat().st_mode & 0o077:
        raise ValueError('Credential file must be a regular private file with mode 0600')
    return json.loads(path.read_text())


def session(token=None):
    s = requests.Session()
    s.headers['User-Agent'] = UA
    if token:
        s.headers['Authorization'] = 'Bearer '+token
    return s


def api(s, method, url, **kwargs):
    r = s.request(method, url, timeout=(15, 120), **kwargs)
    if r.status_code == 404 and method == 'GET':
        return None
    r.raise_for_status()
    return r.json()


def verify(url, meta):
    # Anonymous request: credentials must never follow an asset redirect.
    with session().get(url, timeout=(15, 120), stream=True) as r:
        r.raise_for_status()
        h, size = hashlib.sha256(), 0
        for chunk in r.iter_content(1024*1024):
            size += len(chunk)
            if size > meta['size']:
                raise ValueError('Remote IPA size mismatch')
            h.update(chunk)
    if size != meta['size'] or h.hexdigest() != meta['sha256']:
        raise ValueError('Remote IPA digest mismatch')


def check_latest(s, base, meta):
    latest = api(s, 'GET', base+'/releases/latest')
    if latest and version(latest['tag_name'].removeprefix('v')) > version(meta['version']):
        raise ValueError('Refusing to publish an older version as latest')


def publish_host(host, secret, path, meta, notes, target):
    base = GH if host == 'github' else GT
    if not secret or not secret.strip():
        raise ValueError('Missing release credential')
    s = session(secret)
    identity = api(s, 'GET', 'https://api.github.com/user' if host == 'github' else 'https://gitee.com/api/v5/user')
    if not identity or identity.get('login') != ('bright-m05' if host == 'github' else 'bright-work'):
        raise ValueError('Release credential belongs to an unexpected account')
    check_latest(s, base, meta)
    release = api(s, 'GET', base+'/releases/tags/'+meta['tag'])
    if release is None:
        if host == 'github' and not target:
            raise ValueError('New GitHub release requires --target commit SHA')
        payload = dict(tag_name=meta['tag'], name='Daymark '+meta['version'],
                       body=notes, prerelease=False, target_commitish=target if host=='github' else 'master')
        if host == 'github':
            payload['draft'] = True
        release = api(s, 'POST', base+'/releases', **({'json':payload} if host=='github' else {'data':payload}))
    if release.get('prerelease'):
        raise ValueError('Existing release is a prerelease')
    assets = release.get('assets', [])
    ipas = [a for a in assets if a['name'].endswith('.ipa')]
    if any(a['name'] != meta['name'] for a in ipas):
        raise ValueError('Existing release contains a different IPA build')
    asset = next((a for a in assets if a['name']==meta['name']), None)
    if not asset:
        if host == 'github':
            url = f'https://uploads.github.com/repos/bright-m05/Daymark/releases/{release["id"]}/assets'
            with path.open('rb') as f:
                asset = api(s,'POST',url,params={'name':meta['name']},data=f,
                            headers={'Content-Type':'application/octet-stream'})
        else:
            with path.open('rb') as f:
                asset = api(s,'POST',base+f'/releases/{release["id"]}/attach_files',
                            files={'file':(meta['name'],f,'application/octet-stream')})
    if host == 'github' and release.get('draft'):
        # Verify stored size/digest before making the new draft discoverable.
        if asset.get('size') != meta['size'] or asset.get('digest') != 'sha256:'+meta['sha256']:
            raise ValueError('GitHub uploaded asset verification failed; draft retained')
        api(s,'PATCH',base+f'/releases/{release["id"]}',json={'draft':False,'make_latest':'true'})
    url = (f'https://github.com/bright-m05/Daymark/releases/download/{meta["tag"]}/{meta["name"]}'
           if host=='github' else f'https://gitee.com/bright-work/daymark-releases/releases/download/{meta["tag"]}/{meta["name"]}')
    verify(url,meta)
    return url


def publish_cf(secret, account, path, meta, archive, wrangler):
    if not secret or not secret.strip() or not account:
        raise ValueError('Missing Cloudflare credential or account ID')
    r = session().get(CF+'/latest.json',timeout=30)
    if r.status_code != 404:
        r.raise_for_status()
        if version(r.json()['tag_name'].removeprefix('v')) > version(meta['version']):
            raise ValueError('Refusing Cloudflare downgrade')
    # Never replace an existing immutable version with different bytes.
    url = CF+f'/releases/{meta["tag"]}/{meta["name"]}'
    head = session().head(url,timeout=30)
    if head.status_code == 200:
        verify(url,meta)
    elif head.status_code != 404:
        head.raise_for_status()
    with tempfile.TemporaryDirectory(prefix='daymark-publish-') as tmp:
        root = Path(tmp); public = root/'public'; public.mkdir()
        for ipa in archive.glob('Daymark-*.ipa'):
            item = inspect_ipa(ipa)
            dest = public/'releases'/item['tag']/item['name'];dest.parent.mkdir(parents=True,exist_ok=True)
            shutil.copyfile(ipa,dest)
        manifest = dict(tag_name=meta['tag'],draft=False,prerelease=False,
                        published_at=datetime.datetime.now(datetime.timezone.utc).isoformat(),
                        assets=[dict(name=meta['name'],size=meta['size'],digest='sha256:'+meta['sha256'],browser_download_url=url)])
        (public/'latest.json').write_text(json.dumps(manifest))
        (public/'_headers').write_text('/latest.json\n  Cache-Control: no-cache\n/releases/*\n  Cache-Control: public, max-age=31536000, immutable\n  Content-Type: application/octet-stream\n')
        config = root/'wrangler.json'
        config.write_text(json.dumps(dict(name='daymark-updates',compatibility_date='2026-11-01',workers_dev=True,
                                         assets={'directory':str(public)},observability={'enabled':False})))
        env = os.environ.copy();env.update(CLOUDFLARE_API_TOKEN=secret,CLOUDFLARE_ACCOUNT_ID=account)
        result = subprocess.run(['node',str(wrangler),'deploy','--config',str(config)],env=env,
                                capture_output=True,text=True,timeout=180)
        if result.returncode:
            raise RuntimeError('Wrangler deploy failed (output withheld to protect credentials)')
    actual = session().get(CF+'/latest.json',timeout=30);actual.raise_for_status()
    if actual.json()['tag_name'] != meta['tag']:
        raise ValueError('Cloudflare latest metadata verification failed')
    verify(url,meta)
    return url


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('ipa',type=Path);p.add_argument('--credentials',type=Path,default=CREDENTIALS)
    p.add_argument('--archive',type=Path,default=ARCHIVE)
    p.add_argument('--sources',nargs='+',choices=['github','gitee','cloudflare'],default=['github','gitee','cloudflare'])
    p.add_argument('--notes',type=Path);p.add_argument('--target',help='Accepted Git commit SHA for a new GitHub tag')
    p.add_argument('--publish',action='store_true',help='Publish only after acceptance; default is archive/validate only')
    p.add_argument('--wrangler',type=Path,default=Path('/home/bright/.local/share/daymark/publish-tools/node_modules/wrangler/bin/wrangler.js'))
    args=p.parse_args();args.archive.mkdir(parents=True,exist_ok=True)
    with (args.archive/'.publish.lock').open('w') as lock:
        fcntl.flock(lock,fcntl.LOCK_EX|fcntl.LOCK_NB)
        path,meta=archive_ipa(args.ipa,args.archive)
        print('Archived:',path.name,meta['sha256'])
        if not args.publish:return 0
        secrets=credentials(args.credentials)
        notes=args.notes.read_text() if args.notes else f'Daymark {meta["version"]}（构建 {meta["build"]}）\n\nSHA-256: {meta["sha256"]}'
        result={}
        def work(source):
            try:
                if source=='cloudflare':
                    url=publish_cf(secrets['CLOUDFLARE_API_TOKEN'],secrets['CLOUDFLARE_ACCOUNT_ID'],path,meta,args.archive,args.wrangler)
                else:url=publish_host(source,secrets['GITHUB_TOKEN' if source=='github' else 'GITEE_TOKEN'],path,meta,notes,args.target)
                return {'status':'verified','url':url}
            except Exception as e:
                # Do not dump request bodies, headers, commands or credential-bearing exceptions.
                status=getattr(getattr(e,'response',None),'status_code',None)
                return {'status':'failed','error':type(e).__name__,'http_status':status}
        with concurrent.futures.ThreadPoolExecutor(max_workers=3) as pool:
            futures={pool.submit(work,s):s for s in set(args.sources)}
            for f in concurrent.futures.as_completed(futures):
                source=futures[f];result[source]=f.result();print(source,json.dumps(result[source]))
        report=args.archive/(meta['name']+'.publish.json')
        previous=json.loads(report.read_text()) if report.exists() else {}
        if previous.get('sha256',meta['sha256'])!=meta['sha256']:raise ValueError('Release report conflict')
        previous.update(meta);previous.setdefault('sources',{}).update(result)
        previous['checked_at']=datetime.datetime.now(datetime.timezone.utc).isoformat()
        report.write_text(json.dumps(previous,ensure_ascii=False,indent=2)+'\n')
        return 1 if any(r['status']!='verified' for r in result.values()) else 0

if __name__=='__main__':
    try:raise SystemExit(main())
    except Exception as error:
        print('Stopped:',type(error).__name__,'(no credentials logged)');raise SystemExit(1)

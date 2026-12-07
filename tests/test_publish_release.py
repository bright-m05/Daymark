import importlib.util, tempfile, unittest, plistlib, zipfile, json
from pathlib import Path
from unittest.mock import patch
spec=importlib.util.spec_from_file_location('publisher',Path(__file__).parents[1]/'scripts/publish-release.py')
m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m)
class PublisherTests(unittest.TestCase):
 def make_ipa(self,p,v='1.6.16',build='29',extra='a'):
  with zipfile.ZipFile(p,'w') as z:
   z.writestr('Payload/Daymark.app/Info.plist',plistlib.dumps(dict(CFBundleIdentifier='app.daymark.ios',CFBundleShortVersionString=v,CFBundleVersion=build)))
   z.writestr('Payload/Daymark.app/test',extra)
 def test_archive_and_conflict(self):
  with tempfile.TemporaryDirectory() as d:
   root=Path(d);p=root/'source.ipa';self.make_ipa(p);dest,meta=m.archive_ipa(p,root/'archive')
   self.assertEqual(dest.name,'Daymark-1.6.16-29.ipa');m.archive_ipa(p,root/'archive')
   self.make_ipa(p,extra='different')
   with self.assertRaises(ValueError):m.archive_ipa(p,root/'archive')
 def test_semantic_version_cannot_have_second_build(self):
  with tempfile.TemporaryDirectory() as d:
   root=Path(d);p=root/'source.ipa';self.make_ipa(p);m.archive_ipa(p,root/'archive');self.make_ipa(p,build='30')
   with self.assertRaises(ValueError):m.archive_ipa(p,root/'archive')
 def test_only_stable_versions(self):
  for v in ['1.2','1.2.3-beta','01.2.3','v1.2.3']:
   with self.assertRaises(ValueError):m.version(v)
 def test_empty_token_is_not_anonymous_success(self):
  with self.assertRaises(ValueError):m.publish_host('gitee','',None,{},'',None)
  with self.assertRaises(ValueError):m.publish_cf('','account',None,{},None,None)
 def test_private_credentials_required(self):
  with tempfile.TemporaryDirectory() as d:
   p=Path(d)/'tokens';p.write_text('{}');p.chmod(0o644)
   with self.assertRaises(ValueError):m.credentials(p)
   p.chmod(0o600);self.assertEqual(m.credentials(p),{})
 def test_reject_downgrade(self):
  with patch.object(m,'api',return_value={'tag_name':'v1.6.17'}):
   with self.assertRaises(ValueError):m.check_latest(None,'base',{'version':'1.6.16'})
 def test_partial_failure_does_not_block_other_sources(self):
  with tempfile.TemporaryDirectory() as d:
   root=Path(d);p=root/'input.ipa';self.make_ipa(p);secret=root/'secret';secret.write_text(json.dumps({'GITHUB_TOKEN':'fake','GITEE_TOKEN':'fake'}));secret.chmod(0o600)
   def publish(source,*args):
    if source=='github':raise ConnectionError('unavailable')
    return 'https://gitee.com/verified'
   with patch('sys.argv',['publish',str(p),'--archive',str(root/'archive'),'--credentials',str(secret),'--sources','github','gitee','--publish']),patch.object(m,'publish_host',side_effect=publish):
    self.assertEqual(m.main(),1)
   result=json.loads(next((root/'archive').glob('*.publish.json')).read_text())['sources']
   self.assertEqual(result['github']['status'],'failed');self.assertEqual(result['gitee']['status'],'verified')
if __name__=='__main__':unittest.main()

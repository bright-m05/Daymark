"""Ubuntu loopback viewer: authorization remains server-side, outside browser URLs."""
import json, pathlib, re, urllib.request, urllib.error
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import argparse
args=argparse.ArgumentParser();args.add_argument('--config',required=True);config=json.loads(pathlib.Path(args.parse_args().config).read_text())
ENDPOINT=config['endpoint'];TOKEN=config['token']
if not re.fullmatch(r'https://[a-z0-9-]+\.trycloudflare\.com',ENDPOINT): raise SystemExit('Unexpected endpoint')
HTML=pathlib.Path(__file__).with_name('viewer.html').read_bytes()
class Handler(BaseHTTPRequestHandler):
    def log_message(self,*args): pass
    def send(self,code,data,mime):
        self.send_response(code);self.send_header('Content-Type',mime);self.send_header('Content-Length',str(len(data)))
        self.send_header('Cache-Control','no-store');self.send_header('X-Frame-Options','DENY');self.send_header('Referrer-Policy','no-referrer')
        self.end_headers();self.wfile.write(data)
    def valid_host(self): return self.headers.get('Host')=='127.0.0.1:8789'
    def forward(self,path,data=None):
        try:
            req=urllib.request.Request(ENDPOINT+path,data=data,headers={'Authorization':'Bearer '+TOKEN,'Content-Type':'application/json'})
            with urllib.request.urlopen(req,timeout=15) as r:self.send(r.status,r.read(),r.headers.get('Content-Type','application/json'))
        except urllib.error.HTTPError as e:self.send(e.code,e.read(),'application/json')
        except Exception:self.send(502,b'{"error":"session unavailable"}','application/json')
    def do_GET(self):
        if not self.valid_host():return self.send(421,b'', 'text/plain')
        path=self.path.split('?')[0]
        if path=='/':return self.send(200,HTML,'text/html; charset=utf-8')
        if path in ('/frame','/status'):return self.forward(path)
        self.send(404,b'', 'text/plain')
    def do_POST(self):
        if not self.valid_host() or self.headers.get('Origin')!='http://127.0.0.1:8789':return self.send(403,b'', 'text/plain')
        if self.path!='/command':return self.send(404,b'', 'text/plain')
        try:size=int(self.headers.get('Content-Length','0'))
        except ValueError:return self.send(400,b'', 'text/plain')
        if not 0<size<=4096:return self.send(400,b'', 'text/plain')
        self.forward('/command',self.rfile.read(size))
ThreadingHTTPServer(('127.0.0.1',8789),Handler).serve_forever()

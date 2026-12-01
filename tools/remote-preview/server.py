"""Temporary authenticated, app-only XCTest bridge. No shell or filesystem API."""
import hmac, json, os, pathlib, threading, time, uuid
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
ROOT = pathlib.Path('/tmp/daymark-remote-preview')
TOKEN = os.environ['DAYMARK_PREVIEW_TOKEN']
if len(TOKEN) < 32: raise SystemExit('A strong session token is required')
ROOT.mkdir(mode=0o700, exist_ok=True)
LOCK = threading.Lock()

def validate(c):
    if not isinstance(c, dict): raise ValueError('Invalid command')
    kind = c.get('type')
    if kind not in ('tap','drag','text','delete','return','restart','stop'): raise ValueError('Unsupported command')
    result = {'type': kind, 'id': uuid.uuid4().hex}
    for k in (('x','y','endX','endY') if kind == 'drag' else ('x','y') if kind == 'tap' else ()):
        n = c.get(k)
        if isinstance(n, bool) or not isinstance(n, (float,int)) or not 0 <= n <= 1: raise ValueError('Invalid coordinate')
        result[k] = n
    if kind == 'text':
        value = c.get('text')
        if not isinstance(value, str) or not 1 <= len(value) <= 500: raise ValueError('Invalid text')
        result['text'] = value
    return result

class Handler(BaseHTTPRequestHandler):
    def log_message(self, *args): pass
    def respond(self, status, data, mime='application/json'):
        self.send_response(status); self.send_header('Content-Type',mime)
        self.send_header('Cache-Control','no-store'); self.send_header('Content-Length',str(len(data))); self.end_headers(); self.wfile.write(data)
    def authorized(self):
        return hmac.compare_digest(self.headers.get('Authorization',''), 'Bearer '+TOKEN)
    def do_GET(self):
        if not self.authorized(): return self.respond(404,b'{}')
        if self.path == '/status':
            result = json.loads((ROOT/'result.json').read_text()) if (ROOT/'result.json').exists() else {}
            return self.respond(200,json.dumps({'ready':(ROOT/'ready').exists(),'stopped':(ROOT/'stop').exists(),'result':result}).encode())
        if self.path == '/frame':
            try: return self.respond(200,(ROOT/'frame.jpg').read_bytes(),'image/jpeg')
            except FileNotFoundError: return self.respond(503,b'{}')
        self.respond(404,b'{}')
    def do_POST(self):
        if not self.authorized(): return self.respond(404,b'{}')
        if self.path != '/command': return self.respond(404,b'{}')
        try:
            size = int(self.headers.get('Content-Length','0'))
            if not 0 < size <= 4096: raise ValueError('Invalid size')
            c = validate(json.loads(self.rfile.read(size)))
            with LOCK:
                if c['type'] == 'stop': (ROOT/'stop').touch()
                elif (ROOT/'command.json').exists(): return self.respond(409,b'{"error":"busy"}')
                else:
                    tmp = ROOT/'command.tmp';tmp.write_text(json.dumps(c));tmp.replace(ROOT/'command.json')
            self.respond(202,json.dumps({'id':c['id']}).encode())
        except (ValueError, TypeError): self.respond(400,b'{"error":"invalid command"}')

if __name__ == '__main__': ThreadingHTTPServer(('127.0.0.1',8765),Handler).serve_forever()

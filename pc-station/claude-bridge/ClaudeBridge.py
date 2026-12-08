# Local bridge for Claude Code: accepts token-authenticated POSTs on 127.0.0.1:8765
# and executes the posted Python on Fusion's main thread. Stop the add-in to close it.
# Installed by pc-station/setup with a fresh token.txt (never committed). Send code with pc-station/fusion-exec.
import adsk.core, adsk.fusion, traceback, threading, json, io, contextlib, os, queue
from http.server import BaseHTTPRequestHandler, HTTPServer

_app = None
_handlers = []
_server = None
_jobs = queue.Queue()
EVENT_ID = 'ClaudeBridgeExec'
TOKEN = open(os.path.join(os.path.dirname(__file__), 'token.txt')).read().strip()
_globals = {}


def _run(code):
    out = io.StringIO()
    g = _globals
    g.update({'adsk': adsk, 'app': _app, 'ui': _app.userInterface,
              'design': adsk.fusion.Design.cast(_app.activeProduct), 'result': None})
    try:
        with contextlib.redirect_stdout(out):
            exec(code, g)
        return {'ok': True, 'stdout': out.getvalue(), 'result': repr(g.get('result'))}
    except Exception:
        return {'ok': False, 'stdout': out.getvalue(), 'error': traceback.format_exc()}


class _ExecHandler(adsk.core.CustomEventHandler):
    def notify(self, args):
        while not _jobs.empty():
            code, box, done = _jobs.get()
            box['r'] = _run(code)
            done.set()


class _Http(BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def do_POST(self):
        if self.headers.get('X-Token') != TOKEN:
            self.send_response(403)
            self.end_headers()
            return
        code = self.rfile.read(int(self.headers.get('Content-Length', 0))).decode('utf-8')
        box, done = {}, threading.Event()
        _jobs.put((code, box, done))
        _app.fireCustomEvent(EVENT_ID, '')
        if not done.wait(300):
            box['r'] = {'ok': False, 'error': 'timeout'}
        data = json.dumps(box['r']).encode()
        self.send_response(200)
        self.send_header('Content-Type', 'application/json')
        self.end_headers()
        self.wfile.write(data)


def run(context):
    global _app, _server
    try:
        _app = adsk.core.Application.get()
        ev = _app.registerCustomEvent(EVENT_ID)
        h = _ExecHandler()
        ev.add(h)
        _handlers.append(h)
        _server = HTTPServer(('127.0.0.1', 8765), _Http)
        threading.Thread(target=_server.serve_forever, daemon=True).start()
        # no message box: it would block Fusion's startup when the add-in runs on startup
        try:
            _app.log('Claude bridge running on 127.0.0.1:8765')
        except Exception:
            pass
    except Exception:
        _app.userInterface.messageBox(traceback.format_exc())


def stop(context):
    global _server
    if _server:
        _server.shutdown()
        _server.server_close()
        _server = None
    _app.unregisterCustomEvent(EVENT_ID)

#!/usr/bin/env python3
"""The 302 s wait of an agent's next step, made small: a stub model that always answers with a tool call, the real
endpoint, and a client that sends its next request 3 s later. No model is called.

   wait.py connection KEEPALIVE [ROOT]     one connection used twice: is it still open, who holds it, who answers
   wait.py opencode KEEPALIVE [ROOT]       OpenCode itself: when its next step comes after a tool. The tools sleep
                                           TOOLS seconds, one after the other ('3' unless set)
   wait.py bun|node KEEPALIVE [ROOT]       a plain client of that kind, over client.mjs

KEEPALIVE is CODING_ENDPOINT_KEEPALIVE (12, the default, or off). ROOT is the repository whose endpoint runs (this
one). COCOLOG names the cocolog binary (../cocolog/cocolog beside the repository), OPENCODE, BUN and NODE the clients.
For OpenCode run it with a network of its own, with no way out: unshare -n python3 -I wait.py opencode 12"""
import fcntl, http.server, json, os, re, shutil, socket, struct, subprocess, sys, tempfile, threading, time
HERE = os.path.dirname(os.path.abspath(__file__)); REPO = os.path.abspath(HERE + '/../../../../..')
WHAT, KEEP = sys.argv[1:3]; ROOT = os.path.abspath(sys.argv[3]) if len(sys.argv) > 3 else REPO
COCOLOG = os.environ.get('COCOLOG', os.path.abspath(REPO + '/../cocolog/cocolog')); D = tempfile.mkdtemp(prefix='wait-')

with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as q:                       # a new network's lo is down
    f = struct.unpack('16sH', fcntl.ioctl(q, 0x8913, struct.pack('16sH14s', b'lo', 0, b''))[:18])[1]
    if not f & 1: fcntl.ioctl(q, 0x8914, struct.pack('16sH14s', b'lo', f | 1, b''))

TOOLS = os.environ.get('TOOLS', '3').split()

class Stub(http.server.BaseHTTPRequestHandler):
    protocol_version = 'HTTP/1.1'
    seen = []
    def do_POST(s):
        t = time.time(); q = json.loads(s.rfile.read(int(s.headers.get('content-length', 0))))
        tools = [x['name'] for x in q.get('tools', []) if 'command' in json.dumps(x)] or [x['name'] for x in q.get('tools', [])]
        done = json.dumps(q['messages']).count('"tool_result"'); call = tools and done < len(TOOLS)
        b = json.dumps({"id": "m", "type": "message", "role": "assistant", "stop_reason": "tool_use" if call else "end_turn",
                        "content": [{"type": "tool_use", "id": "t%d" % done, "name": tools[0], "input": {"command": "sleep " + TOOLS[done]}} if call else {"type": "text", "text": "Done."}],
                        "usage": {"input_tokens": 2, "cache_read_input_tokens": 40000, "cache_creation_input_tokens": 0, "output_tokens": 5}}).encode()
        s.send_response(200); s.send_header('content-type', 'application/json'); s.send_header('content-length', str(len(b))); s.end_headers(); s.wfile.write(b)
        if q.get('tools') and q.get('max_tokens') != 1: s.seen.append((t, TOOLS[done] if call else None))
    def log_message(*a): pass

stub = http.server.ThreadingHTTPServer(('127.0.0.1', 0), Stub); threading.Thread(target=stub.serve_forever, daemon=True).start()
with socket.socket() as q: q.bind(('127.0.0.1', 0)); PORT = q.getsockname()[1]
env = {k: os.environ[k] for k in ('PATH', 'LD_LIBRARY_PATH') if k in os.environ}
env.update(HOME=D, COCOLOG_LIBRARY=os.path.dirname(COCOLOG) + '/library', CODING_ENDPOINT_PORT=str(PORT), CODING_ENDPOINT_API='anthropic',
           CODING_ENDPOINT_BACKEND='http://127.0.0.1:%d/v1/messages' % stub.server_port, CODING_ENDPOINT_PROMPT_CACHE='on',
           CODING_ENDPOINT_KEEPALIVE=KEEP, CODING_ENDPOINT_KEEPALIVE_DIR=D, CODING_ENDPOINT_KEY_ENV='none', CODING_ENDPOINT_TOKEN='t', CODING_ENDPOINT_STORE='local')
ep = subprocess.Popen([COCOLOG, '-s', 'coding/endpoint/httpd.pl'], cwd=ROOT, env=env, stdout=open(D + '/out', 'w'), stderr=subprocess.STDOUT)
conn = lambda: socket.create_connection(('127.0.0.1', PORT), timeout=5)
for _ in range(200):
    try: conn().close(); break
    except OSError: time.sleep(0.1)

body = json.dumps({'model': 'python', 'stream': False, 'messages': [{'role': 'user', 'content': 'What is there?'}],
                   'tools': [{'type': 'function', 'function': {'name': 'bash', 'parameters': {'type': 'object'}}}]}).encode()
request = (b'POST /v1/chat/completions HTTP/1.1\r\nhost: x\r\nauthorization: Bearer t\r\nx-opencode-session: ses_w1\r\n'
           b'x-coding-reasoning: off\r\ncontent-type: application/json\r\ncontent-length: %d\r\n\r\n' % len(body)) + body

said = lambda head: 'close' if re.search(rb'(?im)^connection: *close', head) else 'nothing'   # of the connection

def ask(s, limit, say=False):
    t = time.time(); s.settimeout(limit); s.sendall(request); b = b''
    try:
        while b'\r\n\r\n' not in b:
            d = s.recv(65536)
            if not d: return 'the server had closed it'
            b += d
        h, _, r = b.partition(b'\r\n\r\n'); n = int(re.search(rb'(?i)content-length: *(\d+)', h).group(1))
        while len(r) < n: r += s.recv(65536)
        return '%s after %.2f s%s' % (h.split(b'\r\n')[0].decode(), time.time() - t, '; of the connection the reply says: ' + said(h) if say else '')
    except TimeoutError: return 'NO ANSWER in %.0f s' % (time.time() - t)

def holders(mine):
    """who has the server's end of my connection open: the endpoint or a process that it started"""
    ino = None
    for l in open('/proc/net/tcp').read().split('\n')[1:]:
        f = l.split()
        if len(f) > 9 and int(f[1].split(':')[1], 16) == PORT and int(f[2].split(':')[1], 16) == mine: ino = f[9]
    r = []
    for p in filter(str.isdigit, os.listdir('/proc')):
        try:
            cmd = open('/proc/%s/cmdline' % p).read().replace('\0', ' ')
            if D not in cmd and int(p) != ep.pid: continue
            r += ['%s (fd %s)' % ('the endpoint' if int(p) == ep.pid else re.sub(r'.*?(\w+\.sh).*', r'\1', cmd), x) for x in os.listdir('/proc/%s/fd' % p)
                  if os.readlink('/proc/%s/fd/%s' % (p, x)) == 'socket:[%s]' % ino]
        except OSError: pass
    return ', '.join(r) or 'nobody'

try:
    version = re.search(r'^reason_version\((\d+), (\d+), (\d+)\)', open(ROOT + '/reason.pl').read(), re.M).groups()
    print('%s, CODING_ENDPOINT_KEEPALIVE=%s, over %s%s' % (WHAT, KEEP, '.'.join(version), '' if ROOT == REPO else ' (' + os.path.basename(ROOT) + ')'), flush=True)
    if WHAT == 'connection':
        s = conn(); r = ask(s, 30, True); print('  request 1:', r); time.sleep(3); s.setblocking(False)
        try: state = 'closed by the server' if s.recv(1) == b'' else 'data'
        except BlockingIOError: state = 'STILL OPEN'
        print('  3 s later the connection is', state + '; its other end is held by', holders(s.getsockname()[1]))
        print('  request 2 on it:', 'none: a client opens a new one' if state != 'STILL OPEN' or r.endswith('close') else ask(s, 10))
        print('  request 2 on a new connection:', ask(conn(), 30))
    elif WHAT == 'opencode':
        os.makedirs(D + '/.config/opencode'); os.makedirs(D + '/work')
        json.dump({"providers": {"reasoning": {"name": "endpoint", "package": "@opencode/ai/providers/openai-compatible",
                   "settings": {"baseURL": "http://127.0.0.1:%d/v1" % PORT, "apiKey": "t"},
                   "models": {"auto": {"name": "auto", "capabilities": {"tools": True, "input": ["text"], "output": ["text"]}, "limit": {"context": 200000, "output": 8000}}}}}},
                  open(D + '/.config/opencode/opencode.json', 'w'))
        r = subprocess.run([os.environ.get('OPENCODE') or shutil.which('opencode2') or shutil.which('opencode'), 'run', '--standalone', '--auto', '-m', 'reasoning/auto', 'Wait three seconds.'],
                           cwd=D + '/work', capture_output=True, text=True, timeout=700, env={'PATH': env['PATH'], 'HOME': D, 'TERM': 'dumb'})
        S = Stub.seen
        for a, b in zip(S, S[1:]):
            if a[1]: print('  the model answered with a tool call of %s s; the agent\'s next step reached it %.1f s later' % (a[1], b[0] - a[0]))
        print('  OpenCode ended with exit code %d%s' % (r.returncode, '' if len(S) > 1 else ': ' + (r.stderr or r.stdout)[-600:]))
    else:
        exe = os.environ.get(WHAT.upper()) or shutil.which(WHAT)
        print(subprocess.run([exe, HERE + '/client.mjs', str(PORT)], capture_output=True, text=True, timeout=420, env={'PATH': env['PATH'], 'HOME': D}).stdout.rstrip('\n'))
finally:
    ep.kill(); ep.wait(); time.sleep(1.5); shutil.rmtree(D, ignore_errors=True)

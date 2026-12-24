#!/usr/bin/env python3
"""late.py SECONDS PATIENCE [ROOT]: an agent over the endpoint, where the model takes SECONDS for its reply. No model is
called: a stub answers in its place, at once where a request has no tools.

The agent is OpenCode, or Codex with AGENT=codex. PATIENCE is how many seconds it waits for a reply to begin (the
provider's setting headerTimeout, or stream_idle_timeout_ms; 3600 in config/), or `its' for the agent with no setting, or
`none' for OpenCode with no limit. ROOT is the repository whose endpoint runs (this one), a folder named reasoning. The
agent is stopped after STOP seconds (100). COCOLOG names the binary (../cocolog/cocolog beside this repository), OPENCODE
or CODEX the agent's program, and SAID=1 prints what the agent said. Run it by `unshare -rn': the agent then reaches
nothing but this. It needs Linux.
"""
import fcntl, http.server, json, os, re, shutil, signal, socket, struct, subprocess, sys, tempfile, threading, time
REPO = os.path.abspath(os.path.dirname(os.path.abspath(__file__)) + '/../../..')
if len(sys.argv) < 3: sys.exit(__doc__)
T, PATIENCE, AGENT = float(sys.argv[1]), sys.argv[2], os.environ.get('AGENT', 'opencode')
ROOT = os.path.abspath(sys.argv[3]) if len(sys.argv) > 3 else REPO; STOP = float(os.environ.get('STOP', '100'))
COCOLOG = os.environ.get('COCOLOG') or os.path.dirname(REPO) + '/cocolog/cocolog'
NAME, PROGRAM = {'opencode': ('OpenCode', os.environ.get('OPENCODE') or shutil.which('opencode2') or shutil.which('opencode')), 'codex': ('Codex', os.environ.get('CODEX') or shutil.which('codex'))}[AGENT]
if not PROGRAM or not os.path.exists(PROGRAM): sys.exit('no program for ' + NAME)
if AGENT == 'codex' and PATIENCE == 'none': sys.exit('Codex has no setting for no limit')
signal.signal(signal.SIGTERM, lambda *a: sys.exit('stopped'))
with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as q:     # a new network's own address is down
    f = struct.unpack('16sH', fcntl.ioctl(q, 0x8913, struct.pack('16sH14s', b'lo', 0, b''))[:18])[1]
    if not f & 1: fcntl.ioctl(q, 0x8914, struct.pack('16sH14s', b'lo', f | 1, b''))
T0 = time.time(); asked = []
say = lambda *a: print('  %6.1f s ' % (time.time() - T0), *a, flush=True)
class Model(http.server.BaseHTTPRequestHandler):
    def do_POST(s):
        q = json.loads(s.rfile.read(int(s.headers['content-length'])))
        if q.get('tools') and q.get('max_tokens') != 1:
            asked.append(time.time()); n = len(asked); say('the model is asked, time', n); time.sleep(T); say('the model has answered, time', n)
        b = json.dumps({"id": "m", "type": "message", "role": "assistant", "stop_reason": "end_turn", "content": [{"type": "text", "text": "It is done."}],
                        "usage": {"input_tokens": 2, "cache_read_input_tokens": 0, "cache_creation_input_tokens": 0, "output_tokens": 5}}).encode()
        try: s.send_response(200); s.send_header('content-type', 'application/json'); s.send_header('content-length', str(len(b))); s.end_headers(); s.wfile.write(b)
        except OSError: pass
    def log_message(*a): pass
model = http.server.ThreadingHTTPServer(('127.0.0.1', 0), Model); model.daemon_threads = True; threading.Thread(target=model.serve_forever, daemon=True).start()
with socket.socket() as q: q.bind(('127.0.0.1', 0)); PORT = q.getsockname()[1]
version = '.'.join(re.search(r'^reason_version\((\d+), (\d+), (\d+)\)', open(ROOT + '/reason.pl').read(), re.M).groups())
print('endpoint %s; the model takes %g s; %s waits %s' % (version, T, NAME, {'none': 'without a limit', 'its': 'as it does with no setting'}.get(PATIENCE, PATIENCE + ' s')), flush=True)
D = tempfile.mkdtemp(prefix='late-'); started = []
def start(command, **k): started.append(subprocess.Popen(command, start_new_session=True, stdin=subprocess.DEVNULL, stderr=subprocess.STDOUT, **k)); return started[-1]
try:
    env = {k: os.environ[k] for k in ('PATH', 'LD_LIBRARY_PATH') if k in os.environ}; ours = {'PATH': env['PATH'], 'HOME': D, 'TERM': 'dumb'}
    env.update(HOME=D, COCOLOG_LIBRARY=os.path.dirname(ROOT) + ':' + os.path.dirname(COCOLOG) + '/library', REASON_API_CACHE=D + '/cache', CODING_ENDPOINT_PORT=str(PORT), CODING_ENDPOINT_API='anthropic', CODING_ENDPOINT_TRACE=D + '/trace', CODING_ENDPOINT_TIMEOUT='900',
               CODING_ENDPOINT_BACKEND='http://127.0.0.1:%d/v1/messages' % model.server_port, CODING_ENDPOINT_KEY_ENV='none', CODING_ENDPOINT_TOKEN='t', CODING_ENDPOINT_STORE='local', CODING_ENDPOINT_TIMES='off')
    ep = start([COCOLOG, '-s', 'coding/endpoint/httpd.pl'], cwd=ROOT, env=env, stdout=open(D + '/out', 'w'))
    for i in range(300):
        try: socket.create_connection(('127.0.0.1', PORT), 5).close(); break
        except OSError: time.sleep(0.1)
        if ep.poll() is not None or i == 299: sys.exit('the endpoint did not start:\n' + open(D + '/out').read()[-1500:])
    os.makedirs(D + '/work')
    if AGENT == 'codex':
        os.makedirs(D + '/.codex'); open(D + '/.codex/config.toml', 'w').write('model = "c"\nmodel_provider = "reasoning"\nmodel_catalog_json = "%s/coding/endpoint/config/codex-model-catalog.json"\n[model_providers.reasoning]\nname = "endpoint"\nbase_url = "http://127.0.0.1:%d/v1"\nexperimental_bearer_token = "t"\n%s'
            % (ROOT, PORT, '' if PATIENCE == 'its' else 'stream_idle_timeout_ms = %d\n' % (float(PATIENCE) * 1000)))
        command = [PROGRAM, 'exec', '--skip-git-repo-check', '-s', 'read-only', 'Say when it is done.']
    else:
        settings = {"baseURL": "http://127.0.0.1:%d/v1" % PORT, "apiKey": "t"}
        if PATIENCE != 'its': settings['headerTimeout'] = False if PATIENCE == 'none' else int(float(PATIENCE) * 1000)
        os.makedirs(D + '/.config/opencode')
        json.dump({"providers": {"reasoning": {"name": "endpoint", "package": "@opencode/ai/providers/openai-compatible", "settings": settings,
                   "models": {"c": {"name": "c", "capabilities": {"tools": True, "input": ["text"], "output": ["text"]}, "limit": {"context": 200000, "output": 8000}}}}}}, open(D + '/.config/opencode/opencode.json', 'w'))
        command = [PROGRAM, 'run', '--standalone', '--auto', '-m', 'reasoning/c', 'Say when it is done.']
    agent = start(command, cwd=D + '/work', env=ours, stdout=open(D + '/said', 'w'))
    try: agent.wait(STOP); end = 'ended by itself with exit code %d' % agent.returncode
    except subprocess.TimeoutExpired: end = 'was still asking, and is stopped here'
    out = re.sub(r'\x1b\[[0-9;]*m', '', open(D + '/said').read())
    say(NAME, end + ', %.1f s after the model was first asked; it has' % (time.time() - (asked or [time.time()])[0]), 'the reply' if 'It is done.' in out else 'NO reply')
    if os.environ.get('SAID'): print(out)
    modes = [json.loads(l).get('mode') for l in open(D + '/trace')] if os.path.exists(D + '/trace') else []
    print('  the model was asked %d time(s); the endpoint gave a kept reply %d time(s), and passed over %d request(s) whose client had left' % (len(asked), modes.count('again'), modes.count('left')))
finally:
    for p in started:
        try: os.killpg(p.pid, signal.SIGKILL)
        except OSError: pass
        p.wait()
    shutil.rmtree(D, ignore_errors=True)

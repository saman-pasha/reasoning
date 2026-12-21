import json, sys, os
B = '<bench>'
calls = [json.loads(l) for l in open(B + '/calls.jsonl')]
def arm(a):
    cs = [c for c in calls if c['arm'] == a]
    ok = [c for c in cs if c.get('status') == 200]
    start = int(open(f'{B}/{a}/start.txt').read())
    msgs = json.load(open(f'{B}/{a}/msgs.json')).get('data', []) if os.path.exists(f'{B}/{a}/msgs.json') else []
    ends = [m['time'].get('completed') for m in msgs if m.get('type') == 'assistant' and m.get('time', {}).get('completed')]
    end = max(ends) / 1000 if ends else max(c['t1'] for c in cs)
    wait = 0
    if os.path.exists(f'{B}/{a}/forms.log'):
        op = None
        for line in open(f'{B}/{a}/forms.log'):
            t, k, _ = line.split(' ', 2)
            if k == 'open': op = int(t)
            elif op is not None: wait += int(t) - op; op = None
    s = lambda k: sum(c.get(k, 0) or 0 for c in ok)
    prompt = s('input') + s('read') + s('cw5m') + s('cw1h')
    return dict(arm=a, calls=len(cs), ok=len(ok), errors=len(cs) - len(ok),
                tools0=sum(1 for c in ok if not c.get('tools')),
                prompt=prompt, uncached=s('input'), read=s('read'), write5m=s('cw5m'), write1h=s('cw1h'),
                output=s('output'), total_tokens=prompt + s('output'),
                mean_prompt=round(prompt / max(1, len(ok))),
                max_prompt=max((c['input'] + c['read'] + c['cw5m'] + c['cw1h']) for c in ok) if ok else 0,
                cost=round(sum(c.get('cost', 0) for c in cs), 4),
                model_secs=round(sum(c.get('secs', 0) or 0 for c in cs)),
                wall_secs=round(end - start), form_wait_secs=wait,
                work_secs=round(end - start - wait))
for a in sys.argv[1:]:
    print(json.dumps(arm(a)))

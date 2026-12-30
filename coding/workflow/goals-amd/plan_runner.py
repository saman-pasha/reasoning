#!/usr/bin/env python3
"""Run bugyguard E on the 37 plan tasks (coding/plan/tasks.pl) in 3 languages."""
import argparse, json, os, re, shutil, subprocess, sys, time

ROOT = "/root/work/reasoning"
TASKS = os.path.join(ROOT, "coding/workflow/goals-amd/plan_tasks.json")
COCOLOG = "/root/work/cocolog/cocolog"
LIB = "/root/work:/root/work/cocolog/library"
BASE = "/root/work/goals-amd"
KEYFILE = "/root/llm/api-key"
MODEL = "deepseek-v41-flash-1214"
URL = "http://127.0.0.1:8080/v1/chat/completions"

sys.path.insert(0, os.path.dirname(__file__))
import runner as R


def py_test(task):
    entry = task["entry"]
    lines = ["import os, sys, math",
             "sys.path.insert(0, os.getcwd())",
             f"from solution import {entry}",
             "def _eq(got, exp):",
             "    if isinstance(exp, bool): return got is exp",
             "    if isinstance(exp, float): return isinstance(got, (int,float)) and not isinstance(got,bool) and abs(got-exp) <= max(1e-6, abs(exp)*1e-9)",
             "    return got == exp",
             "def _call_ok(fn, args, exp):",
             "    got = fn(*args)",
             "    if not _eq(got, exp): raise AssertionError((got, exp))",
             "def _call_raise(fn, args, name):",
             "    try: fn(*args)",
             "    except Exception as e:",
             "        k = getattr(e, 'kind', None)",
             "        if k == name or type(e).__name__ == name: return",
             "        raise AssertionError('raised ' + repr(k if k is not None else str(e)) + ' expected ' + name)",
             "    raise AssertionError('did not raise ' + name)",
             ""]
    for i, c in enumerate(task["cases"], 1):
        args = ", ".join(repr(a) for a in c["args"])
        if "raised" in c:
            lines.append(f"_call_raise({entry}, [{args}], {c['raised']!r})")
        else:
            lines.append(f"_call_ok({entry}, [{args}], {c['expected']!r})")
    lines.append('print("python ok")')
    return "\n".join(lines) + "\n"


def c_test(task):
    sig = task["signature"]
    if not sig:
        return None
    entry, params, ret = sig
    if not all(R.is_harness_type(t) for _, t in params) or not R.is_harness_type(ret):
        return None
    uses_str = ("string" in ret) or any("string" in t for _, t in params)
    lines = ["#include <stdint.h>", "#include <stdbool.h>", "#include <stdio.h>",
             "#include <string.h>", "#include <math.h>", "#include <setjmp.h>",
             '#include "solution.c"', "#ifndef ENTRY", "#define ENTRY entry", "#endif", ""]
    if uses_str:
        lines += ["static int str_eq(PG_str a, int64_t n, const int32_t *c) {",
                  "    if (a.n != n) return 0;",
                  "    for (int64_t i = 0; i < n; i++) if (a.c[i] != c[i]) return 0;",
                  "    return 1;", "}", ""]
    lines.append("int main(void) { int bad = 0;")
    for i, case in enumerate(task["cases"], 1):
        args = ", ".join(R.c_val(a, t) for a, (_, t) in zip(case["args"], params))
        call = f"ENTRY({args})"
        if "raised" in case:
            name = case["raised"].replace('"', '\\"')
            lines += [f"    {{ jmp_buf jb; PG_handler = &jb; PG_raised = NULL;",
                      f"      if (setjmp(jb) == 0) {{ {call}; fprintf(stderr, \"case {i} did not raise\\n\"); bad = 1; }}",
                      f"      else if (!PG_raised || strcmp(PG_raised, \"{name}\") != 0) {{ fprintf(stderr, \"case {i} raised %s\\n\", PG_raised ? PG_raised : \"?\"); bad = 1; }} }}"]
            continue
        exp = case["expected"]
        if ret == "float":
            cond = f"fabs((double)({call}) - (double){repr(float(exp))}) > 1e-6"
        elif ret == "bool":
            cond = f"(({call}) ? true : false) != {'true' if exp else 'false'}"
        elif ret == "string":
            cps = [ord(ch) for ch in exp]
            arg = ",".join(str(c) for c in cps) if cps else "0"
            cond = f"!str_eq({call}, {len(cps)}, (const int32_t[]){{{arg}}})"
        elif re.fullmatch(r"list\((.+)\)", ret):
            elem = re.fullmatch(r"list\((.+)\)", ret).group(1)
            cond = f"!PG_leq({call}, {R.c_list_expr(exp, elem)}, \"{R.c_type_tag(elem)}\")"
        else:
            cond = f"({call}) != {R.c_val(exp, ret)}"
        lines.append(f"    if ({cond}) {{ fprintf(stderr, \"case {i} failed\\n\"); bad = 1; }}")
    lines += ['    if (bad) return 1;', '    puts("c ok"); return 0;', '}']
    return "\n".join(lines) + "\n"


def coco_test(task):
    sig = task["signature"]
    if not sig:
        return None
    entry, params, ret = sig
    lines = [":- set_prolog_flag(double_quotes, string).", ":- consult('solution.pl').", ""]
    lines.append('check(G) :- ( catch(G, E, (print_message(error, E), fail)) -> true ; format("FAIL ~q~n", [G]), halt(1)).')
    checks = []
    for i, case in enumerate(task["cases"]):
        args = ", ".join(R.coco_value(a) for a in case["args"])
        rv = f"R{i}"
        goal = f"{entry}({args}, {rv})"
        if "raised" in case:
            name = case["raised"]
            checks.append(f"catch(({goal}, fail), program_error(K{i}), K{i} == {name})")
            continue
        exp = case["expected"]
        if ret == "bool":
            cmp = f"{rv} == {R.coco_value(exp)}"
        elif ret == "float":
            cmp = f"abs({rv} - {R.coco_value(exp)}) < 1e-6"
        elif ret == "string" or ret.startswith("list("):
            cmp = f"{rv} = {R.coco_value(exp)}"
        else:
            cmp = f"{rv} =:= {R.coco_value(exp)}"
        checks.append(f"({goal}, {cmp})")
    lines.append("main :- " + ", ".join(f"check({c})" for c in checks) + ', format("cocolog ok~n", []), halt.')
    return "\n".join(lines) + "\n"


def prepare(ws, task):
    if os.path.exists(ws): shutil.rmtree(ws)
    os.makedirs(ws, exist_ok=True)
    open(os.path.join(ws, "test.py"), "w").write(py_test(task))
    ct = c_test(task)
    if ct is not None:
        open(os.path.join(ws, "c_test.c"), "w").write(ct)
    cot = coco_test(task)
    if cot is not None:
        open(os.path.join(ws, "coco_test.pl"), "w").write(cot)
    entry = task["entry"]
    script = """#!/bin/sh
entry=%s
ok=1
py=FAIL; c=NA; co=NA
if [ -f test.py ]; then
  if python3 -B test.py > py.log 2>&1; then py=PASS; else cat py.log; ok=0; fi
fi
if [ -f c_test.c ]; then
  c=FAIL
  cfn="$entry"
  if grep -qE "\\\\b${entry}_[[:space:]]*\\\\(" solution.c; then cfn="${entry}_"
  elif ! grep -qE "\\\\b${entry}[[:space:]]*\\\\(" solution.c; then
    cfn=$(python3 - <<'PYC'
import re
s=open("solution.c").read()
c=[x for x in re.findall(r"\\\\b(?:int64_t|bool|double|PG_str|char\\\\s*\\\\*)\\\\s+([A-Za-z_]\\\\w*)\\\\s*\\\\(", s) if not x.startswith("PG_")]
print(c[-1] if c else "$entry")
PYC
)
  fi
  if gcc -O2 -std=c11 -DENTRY="$cfn" c_test.c -lm -o c_test > c_build.log 2>&1 && ./c_test > c.log 2>&1; then c=PASS; else cat c_build.log c.log 2>/dev/null; ok=0; fi
fi
if [ -f coco_test.pl ]; then
  co=FAIL
  if COCOLOG_LIBRARY=%s %s -s coco_test.pl > coco.log 2>&1; then co=PASS; else cat coco.log; ok=0; fi
fi
echo "RESULT python=$py c=$c cocolog=$co"
if [ $ok -eq 1 ]; then echo "ALL_LANGUAGES_EXTERNAL: PASS"; exit 0; else echo "ALL_LANGUAGES_EXTERNAL: FAIL"; exit 1; fi
""" % (entry, LIB, COCOLOG)
    open(os.path.join(ws, "test_all.sh"), "w").write(script)
    return {"python": True, "c": ct is not None, "cocolog": cot is not None}


def parse_ext(log_tail):
    res = {}
    m = re.search(r"RESULT python=(PASS|FAIL|NA) c=(PASS|FAIL|NA) cocolog=(PASS|FAIL|NA)", log_tail)
    if m:
        for k, v in zip(("python", "c", "cocolog"), m.groups()):
            if v != "NA": res[k] = (v == "PASS")
    return res


def run_task(task, tag, timeout, repairs, test_repairs):
    tid = task["id"]
    base = os.path.join(BASE, tag, tid)
    out = os.path.join(base, "out"); ws = os.path.join(base, "ws")
    if os.path.exists(base): shutil.rmtree(base)
    os.makedirs(out, exist_ok=True)
    external_expected = prepare(ws, task)
    env = os.environ.copy()
    env.update({"COCOLOG_LIBRARY": LIB, "REASON_LIVE_API": "openai", "REASON_LIVE_URL": URL,
                "REASON_LIVE_KEY": open(KEYFILE).read().strip(), "REASON_LIVE_MODEL": MODEL,
                "REASON_LIVE_EFFORT": "low", "REASON_LIVE_MAX_TOKENS": "4096",
                "REASON_LIVE_TIMEOUT": "600", "REASON_LIVE_RETRIES": "2",
                "REASON_LIVE_RETRY_WAIT": "5", "REASON_API_CACHE": "off"})
    cmd = [COCOLOG, "-s", "coding/workflow/bugyguard.pl", "--",
           "--prompt", task["prompt"], "--out", out, "--write-dir", ws,
           "--name", tid, "--method", "derive", "--repairs", str(repairs),
           "--targets", "cocolog,python,c",
           "--python-path", "solution.py", "--c-path", "solution.c", "--cocolog-path", "solution.pl",
           "--test-cmd", "sh test_all.sh", "--test-timeout", "120000",
           "--no-history", "--no-cache", "--test-repairs", str(test_repairs),
           "--random-cases", "32", "--random-seed", "20261230"]
    t0 = time.time(); timed_out = False; rc = None; so = se = ""
    try:
        p = subprocess.run(cmd, cwd=ROOT, env=env, capture_output=True, text=True, timeout=timeout)
        rc = p.returncode; so = "\n".join(p.stdout.splitlines()[-20:]); se = "\n".join(p.stderr.splitlines()[-20:])
    except subprocess.TimeoutExpired as exc:
        timed_out = True; rc = 124
        so = (exc.stdout or "")[-2000:] if isinstance(exc.stdout, str) else ""
        se = (exc.stderr or "")[-2000:] if isinstance(exc.stderr, str) else ""
    wall = round(time.time() - t0, 3)
    report = {}
    rp = os.path.join(out, "report.json")
    if os.path.isfile(rp):
        try: report = json.load(open(rp))
        except Exception: report = {}
    q = report.get("quality", {}) if isinstance(report, dict) else {}
    tests = q.get("test", {}) if isinstance(q, dict) else {}
    execj = {}
    if os.path.isfile(os.path.join(out, "execution.json")):
        try: execj = json.load(open(os.path.join(out, "execution.json")))
        except Exception: execj = {}
    targets = {}
    for r in execj.get("targets", []):
        if isinstance(r, dict):
            targets[str(r.get("target"))] = {"pass": r.get("pass"), "cases_right": r.get("cases_right"), "cases_total": r.get("cases_total")}
    ext = parse_ext(str(tests.get("log_tail", "")))
    return {"id": tid, "difficulty": task.get("difficulty", "plan"), "pass": bool(q.get("pass") is True),
            "exit_code": rc, "timed_out": timed_out, "wall_seconds": wall,
            "proof_pass": q.get("proof_pass"), "execution_pass": q.get("execution_pass"),
            "test_pass": q.get("test_pass"), "external_test_status": q.get("external_test_status"),
            "test": {"status": tests.get("status"), "pass": tests.get("pass"), "exit": tests.get("exit")},
            "external_langs": [k for k, v in external_expected.items() if v],
            "targets": targets, "external": ext, "tokens": report.get("tokens", {}),
            "examples": q.get("examples"), "edge_cases": execj.get("edge_cases"), "random_cases": execj.get("random_cases"),
            "stdout_tail": so, "stderr_tail": se, "out": out, "ws": ws}


def summarize(rows, tag):
    d = os.path.join(BASE, tag); os.makedirs(d, exist_ok=True)
    sp = os.path.join(d, "summary.json")
    prior = []
    if os.path.isfile(sp):
        try: prior = json.load(open(sp)).get("rows", [])
        except Exception: prior = []
    by = {r["id"]: r for r in prior}
    for r in rows: by[r["id"]] = r
    allrows = [by[k] for k in sorted(by)]
    n = len(allrows); passed = sum(1 for r in allrows if r["pass"])
    tp = {l: sum(1 for r in allrows if r.get("targets", {}).get(l, {}).get("pass") is True) for l in ("cocolog", "python", "c")}
    ep = {l: sum(1 for r in allrows if l in r.get("external_langs", []) and r.get("external", {}).get(l) is True) for l in ("python", "c", "cocolog")}
    total_l = {l: sum(1 for r in allrows if l in r.get("external_langs", [])) for l in ("python", "c", "cocolog")}
    tok = {"calls": 0, "prompt_tokens": 0, "completion_tokens": 0, "seconds": 0}
    for r in allrows:
        t = r.get("tokens", {})
        for k in tok:
            if isinstance(t.get(k), (int, float)): tok[k] += t[k]
    s = {"tag": tag, "total": n, "passed": passed, "pass_rate": round(passed/n, 4) if n else 0,
         "targets_pass": tp, "external_pass": ep, "external_total": total_l, "tokens": tok, "rows": allrows}
    json.dump(s, open(sp, "w"), indent=2)
    md = [f"# bugyguard plan-task E run — {tag}", "",
          f"Tasks: {n}; pass: {passed}/{n} ({s['pass_rate']})",
          f"Internal target pass: cocolog {tp['cocolog']}/{n}, python {tp['python']}/{n}, c {tp['c']}/{n}",
          f"External: python {ep['python']}/{total_l['python']}, c {ep['c']}/{total_l['c']}, cocolog {ep['cocolog']}/{total_l['cocolog']}",
          f"Tokens: {tok}", "",
          "| task | pass | cocolog | python | c | external | calls | tokens | wall s |",
          "|---|---|---|---|---|---|---|---|---|"]
    for r in allrows:
        tg = r.get("targets", {})
        mark = lambda l: "PASS" if tg.get(l, {}).get("pass") is True else ("FAIL" if tg.get(l, {}).get("pass") is False else "-")
        ex = ",".join(f"{k}:{'ok' if v else 'fail'}" for k, v in sorted(r.get("external", {}).items()))
        t = r.get("tokens", {})
        md.append(f"| {r['id']} | {'PASS' if r['pass'] else 'FAIL'} | {mark('cocolog')} | {mark('python')} | {mark('c')} | {ex} | {t.get('calls','-')} | {t.get('prompt_tokens','-')}+{t.get('completion_tokens','-')} | {r.get('wall_seconds','-')} |")
    open(os.path.join(d, "report.md"), "w").write("\n".join(md) + "\n")
    return s


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--ids", default="")
    ap.add_argument("--skip-existing", action="store_true")
    ap.add_argument("--tag", default="plan-all")
    ap.add_argument("--repairs", type=int, default=2)
    ap.add_argument("--test-repairs", type=int, default=2)
    ap.add_argument("--timeout", type=int, default=900)
    args = ap.parse_args()
    tasks = json.load(open(TASKS))["tasks"]
    if args.ids:
        wanted = set(x.strip() for x in args.ids.split(",") if x.strip())
        tasks = [t for t in tasks if t["id"] in wanted]
    if args.skip_existing:
        ev = json.load(open(os.path.join(ROOT, "coding/workflow/suites/evm_tasks.json")))["tasks"]
        ex = {t["id"] for t in ev}
        tasks = [t for t in tasks if t["id"] not in ex]
    rows = []
    for t in tasks:
        print(f"RUN {t['id']}", flush=True)
        r = run_task(t, args.tag, args.timeout, args.repairs, args.test_repairs)
        rows.append(r)
        print(f"DONE {t['id']} pass={r['pass']} targets={ {k: v.get('pass') for k, v in r['targets'].items()} } test={r['test_pass']} ext={r['external']} wall={r['wall_seconds']}s", flush=True)
        summarize(rows, args.tag)
    s = summarize(rows, args.tag)
    print(json.dumps({k: s[k] for k in ("total", "passed", "pass_rate", "targets_pass", "external_pass", "tokens")}, indent=2))


if __name__ == "__main__":
    main()

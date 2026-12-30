#!/usr/bin/env python3
"""Three-language bugyguard goal runner (Cocolog, Python, C).

Runs the bugyguard prompt workflow on the E-vs-M programming task bank with the
AMD endpoint as the model backend.  The model supplies facts only; the reasoning
rules write Cocolog, Python and C implementations.  For scalar int/bool/float
tasks this script also builds independent external harnesses for all three
languages and runs them through bugyguard's test_cmd.

Usage:
  python3 amd-goals-runner.py --difficulty easy --tag easy
  python3 amd-goals-runner.py --ids double,is_even --tag sample
"""
import argparse
import ast
import json
import os
import re
import shutil
import subprocess
import sys
import time

ROOT = "/root/work/reasoning"
COCOLOG = "/root/work/cocolog/cocolog"
BANK = os.path.join(ROOT, "coding/workflow/suites/evm_tasks.json")
LIB = "/root/work:/root/work/cocolog/library"
KEYFILE = "/root/llm/api-key"
MODEL = "deepseek-v41-flash-1214"
URL = "http://127.0.0.1:8080/v1/chat/completions"

SCALAR = {"int", "bool", "float"}
HARNESS_TYPES = {"int", "bool", "float", "string"}


def norm_type(t):
    t = t.strip()
    t = re.sub(r"\s+", "", t)
    return t


def parse_signature(prompt):
    m = re.match(r"^([a-zA-Z_][a-zA-Z0-9_]*)\((.*)\)\s*->\s*([^:]+):", prompt.strip())
    if not m:
        return None
    name = m.group(1)
    params = []
    for p in m.group(2).split(","):
        p = p.strip()
        if not p:
            continue
        if ":" not in p:
            return None
        pn, pt = p.split(":", 1)
        params.append((pn.strip(), norm_type(pt)))
    ret = norm_type(m.group(3))
    return name, params, ret


def parse_cases(task):
    entry = task["entry"]
    cases = []
    for src in task["tests"]:
        try:
            tree = ast.parse(src)
            assert isinstance(tree.body[0], ast.Assert)
            test = tree.body[0].test
            # assert abs(entry(a) - val) < tol
            if isinstance(test, ast.Compare) and isinstance(test.left, ast.Call):
                fn = test.left.func
                if isinstance(fn, ast.Name) and fn.id == "abs" and len(test.left.args) == 1:
                    arg = test.left.args[0]
                    if isinstance(arg, ast.BinOp) and isinstance(arg.op, ast.Sub) and isinstance(arg.left, ast.Call):
                        call = arg.left
                        val = ast.literal_eval(arg.right)
                        if isinstance(call.func, ast.Name) and call.func.id == entry:
                            args = [ast.literal_eval(a) for a in call.args]
                            cases.append({"args": args, "expected": val, "kind": "approx"})
                            continue
            if not (isinstance(test, ast.Compare) and len(test.ops) == 1):
                raise ValueError("unsupported comparison")
            call = test.left
            if not (isinstance(call, ast.Call) and isinstance(call.func, ast.Name) and call.func.id == entry):
                raise ValueError("unsupported call")
            args = [ast.literal_eval(a) for a in call.args]
            op = test.ops[0]
            raw = test.comparators[0]
            expected = ast.literal_eval(raw)
            if isinstance(op, ast.Eq):
                kind = "eq"
            elif isinstance(op, ast.Is):
                kind = "eq"
            else:
                raise ValueError("unsupported op")
            cases.append({"args": args, "expected": expected, "kind": kind})
        except Exception as exc:
            raise ValueError(f"{task['id']}: cannot parse test {src!r}: {exc}")
    return cases


def py_repr(v):
    if isinstance(v, bool):
        return "True" if v else "False"
    if isinstance(v, float):
        return repr(v)
    return repr(v)


def c_string_expr(v):
    cps = [ord(ch) for ch in v]
    if not cps:
        return "((PG_str){0, NULL})"
    arr = ",".join(str(c) for c in cps)
    return f"((PG_str){{{len(cps)}, (const int32_t[]){{{arr}}}}})"

def c_int_literal(v):
    if v == -9223372036854775808:
        return "INT64_MIN"
    if v == 9223372036854775807:
        return "INT64_MAX"
    return f"((int64_t){v}LL)"

def c_val(v, typ):
    if typ == "bool":
        return "true" if v else "false"
    if typ == "int":
        return c_int_literal(v)
    if typ == "float":
        return f"((double){repr(float(v))})"
    if typ == "string":
        return c_string_expr(v)
    m = re.fullmatch(r"list\((.+)\)", typ)
    if m:
        return c_list_expr(v, m.group(1))
    raise ValueError(typ)

def c_pgval(v, typ):
    if typ == "int":
        return f"((PG_val){{.i={c_int_literal(v)}}})"
    if typ == "float":
        return f"((PG_val){{.f=((double){repr(float(v))})}})"
    if typ == "bool":
        return f"((PG_val){{.b={'true' if v else 'false'}}})"
    if typ == "string":
        return f"((PG_val){{.s={c_string_expr(v)}}})"
    m = re.fullmatch(r"list\((.+)\)", typ)
    if m:
        return f"((PG_val){{.l={c_list_expr(v, m.group(1))}}})"
    raise ValueError(typ)

def c_list_expr(vals, elem_type):
    if not vals:
        return "((PG_list){0, NULL})"
    arr = ",".join(c_pgval(x, elem_type) for x in vals)
    return f"PG_list_of({len(vals)}, (const PG_val[]){{{arr}}})"

def c_type_tag(typ):
    if typ == "int": return "i"
    if typ == "float": return "f"
    if typ == "bool": return "b"
    if typ == "string": return "s"
    m = re.fullmatch(r"list\((.+)\)", typ)
    if m: return "l" + c_type_tag(m.group(1))
    raise ValueError(typ)

def is_harness_type(typ):
    if typ in HARNESS_TYPES: return True
    m = re.fullmatch(r"list\((.+)\)", typ)
    return bool(m and is_harness_type(m.group(1)))


def c_harness(sig, cases):
    entry, params, ret = sig
    uses_str = ("string" in ret) or any("string" in t for _, t in params)
    lines = ['#include "solution.c"', '#include <stdio.h>', '#include <math.h>', '#include <setjmp.h>', '#ifndef ENTRY', '#define ENTRY entry', '#endif', '']
    if uses_str:
        lines += ['static int str_eq(PG_str a, int64_t n, const int32_t *c) {',
                  '    if (a.n != n) return 0;',
                  '    for (int64_t i = 0; i < n; i++) if (a.c[i] != c[i]) return 0;',
                  '    return 1;', '}', '']
    lines.append('int main(void) {')
    lines.append('    jmp_buf jb; PG_handler = &jb;')
    lines.append('    if (setjmp(jb)) { fprintf(stderr, "unexpected raise: %s\\n", PG_raised ? PG_raised : "?"); return 2; }')
    lines.append('    int bad = 0;')
    for i, case in enumerate(cases, 1):
        args = ", ".join(c_val(a, t) for a, (_, t) in zip(case["args"], params))
        call = f"ENTRY({args})"
        exp = case["expected"]
        if ret == "float":
            cond = f"fabs((double)({call}) - (double){repr(float(exp))}) > 1e-6"
        elif ret == "bool":
            cond = f"(({call}) ? true : false) != {'true' if exp else 'false'}"
        elif ret == "string":
            cps = [ord(ch) for ch in exp]
            arr = ",".join(str(c) for c in cps) if cps else "0"
            cond = f"!str_eq({call}, {len(cps)}, (const int32_t[]){{{arr}}})"
        elif re.fullmatch(r"list\((.+)\)", ret):
            elem = re.fullmatch(r"list\((.+)\)", ret).group(1)
            cond = f"!PG_leq({call}, {c_list_expr(exp, elem)}, \"{c_type_tag(elem)}\")"
        else:
            cond = f"({call}) != {c_val(exp, ret)}"
        lines.append(f'    if ({cond}) {{ fprintf(stderr, "case {i} failed\\n"); bad = 1; }}')
    lines.append('    if (bad) return 1;')
    lines.append('    puts("c ok"); return 0;')
    lines.append('}')
    return "\n".join(lines) + "\n"


def coco_value(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, float):
        return repr(v)
    if isinstance(v, str):
        esc = v.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n").replace("\r", "\\r").replace("\t", "\\t")
        return '"' + esc + '"'
    if isinstance(v, list):
        return "[" + ",".join(coco_value(x) for x in v) + "]"
    return str(v)


def coco_harness(sig, cases):
    entry, params, ret = sig
    lines = [":- consult('solution.pl').", '']
    lines.append('check(G) :- ( catch(G, E, (print_message(error, E), fail)) -> true ; format("FAIL ~q~n", [G]), halt(1)).')
    checks = []
    for i, case in enumerate(cases):
        vars_ = [f"A{i}_{j}" for j in range(len(params))]
        args = ", ".join(vars_)
        rv = f"R{i}"
        callargs = ", ".join(coco_value(a) for a in case["args"])
        exp = case["expected"]
        goal = f"{entry}({callargs}, {rv})"
        if ret == "bool":
            cmp = f"{rv} == {coco_value(exp)}"
        elif ret == "float":
            cmp = f"abs({rv} - {coco_value(exp)}) < 1e-6"
        elif ret == "string" or ret.startswith("list("):
            cmp = f"{rv} = {coco_value(exp)}"
        else:
            cmp = f"{rv} =:= {coco_value(exp)}"
        checks.append(f"({goal}, {cmp})")
    lines.append("main :- " + ", ".join(f"check({c})" for c in checks) + ', format("cocolog ok~n", []), halt.')
    return "\n".join(lines) + "\n"


def write_all(lang_dir, text):
    with open(lang_dir, "w") as f:
        f.write(text)


def prepare_workspace(ws, task, sig, cases):
    os.makedirs(ws, exist_ok=True)
    # python external test script
    entry = task["entry"]
    tests = "\n".join(task["tests"])
    py = "import os, sys\nsys.path.insert(0, os.getcwd())\nfrom solution import %s\n%s\n" % (entry, tests)
    write_all(os.path.join(ws, "test.py"), py)
    external = ["python"]
    if sig and all(is_harness_type(t) for _, t in sig[1]) and is_harness_type(sig[2]):
        ch = c_harness(sig, cases)
        write_all(os.path.join(ws, "c_test.c"), ch)
        coh = coco_harness(sig, cases)
        write_all(os.path.join(ws, "coco_test.pl"), coh)
        external = ["python", "c", "cocolog"]
    script = """#!/bin/sh
entry=%s
ok=1
py=FAIL; c=FAIL; co=FAIL
if [ -f test.py ]; then
  if python3 -B test.py > py.log 2>&1; then py=PASS; else cat py.log; ok=0; fi
fi
if [ -f c_test.c ]; then
  cfn="$entry"
  if grep -qE "\\b${entry}_[[:space:]]*\\(" solution.c; then cfn="${entry}_"
  elif ! grep -qE "\\b${entry}[[:space:]]*\\(" solution.c; then
    cfn=$(python3 - <<'PYC'
import re
s=open("solution.c").read()
c=[x for x in re.findall(r"\\b(?:int64_t|bool|double|PG_str|char\\s*\\*)\\s+([A-Za-z_]\\w*)\\s*\\(", s) if not x.startswith("PG_")]
print(c[-1] if c else "$entry")
PYC
)
  fi
  if gcc -O2 -std=c11 -DENTRY="$cfn" c_test.c -lm -o c_test > c_build.log 2>&1 && ./c_test > c.log 2>&1; then c=PASS; else cat c_build.log c.log 2>/dev/null; ok=0; fi
fi
if [ -f coco_test.pl ]; then
  if COCOLOG_LIBRARY=%s %s -s coco_test.pl > coco.log 2>&1; then co=PASS; else cat coco.log; ok=0; fi
fi
echo "RESULT python=$py c=$c cocolog=$co"
if [ $ok -eq 1 ]; then echo "ALL_LANGUAGES_EXTERNAL: PASS"; exit 0; else echo "ALL_LANGUAGES_EXTERNAL: FAIL"; exit 1; fi
""" % (entry, LIB, COCOLOG)
    write_all(os.path.join(ws, "test_all.sh"), script)
    return external


def clean_dir(d):
    if os.path.exists(d):
        shutil.rmtree(d)
    os.makedirs(d, exist_ok=True)


def source_stats(ws):
    out = {}
    for lang, fn in (("cocolog", "solution.pl"), ("python", "solution.py"), ("c", "solution.c")):
        p = os.path.join(ws, fn)
        if os.path.isfile(p):
            try:
                txt = open(p, encoding="utf-8", errors="replace").read()
                lines = [ln for ln in txt.splitlines() if ln.strip() and not ln.lstrip().startswith(("#", "%%", "/*", "*"))]
                out[lang] = {"file": fn, "bytes": os.path.getsize(p), "lines": len(txt.splitlines()), "code_lines": len(lines)}
            except Exception as exc:
                out[lang] = {"file": fn, "error": str(exc)}
    return out


def parse_external(log_tail):
    res = {}
    m = re.search(r"RESULT python=(PASS|FAIL) c=(PASS|FAIL) cocolog=(PASS|FAIL)", log_tail)
    if m:
        return {"python": m.group(1) == "PASS", "c": m.group(2) == "PASS", "cocolog": m.group(3) == "PASS"}
    for key, pat in (("python", r"python: (PASS|FAIL)"), ("c", r"c: (PASS|FAIL)"), ("cocolog", r"cocolog: (PASS|FAIL)")):
        mm = re.search(pat, log_tail)
        if mm:
            res[key] = mm.group(1) == "PASS"
    return res


def run_e_task(task, root_tag, repair_budget, timeout_s, random_cases, effort, test_repairs=2):
    tid = task["id"]
    sig = parse_signature(task["prompt"])
    cases = parse_cases(task) if sig else None
    base = os.path.join("/root/work/goals-amd", root_tag, tid)
    out = os.path.join(base, "out")
    ws = os.path.join(base, "ws")
    clean_dir(out)
    clean_dir(ws)
    external_expected = prepare_workspace(ws, task, sig, cases) if sig else ["python"]
    env = os.environ.copy()
    env.update({
        "COCOLOG_LIBRARY": LIB,
        "REASON_LIVE_API": "openai",
        "REASON_LIVE_URL": URL,
        "REASON_LIVE_KEY": open(KEYFILE).read().strip(),
        "REASON_LIVE_MODEL": MODEL,
        "REASON_LIVE_EFFORT": effort,
        "REASON_LIVE_MAX_TOKENS": "4096",
        "REASON_LIVE_TIMEOUT": "600",
        "REASON_LIVE_RETRIES": "2",
        "REASON_LIVE_RETRY_WAIT": "5",
        "REASON_API_CACHE": "off",
    })
    cmd = [COCOLOG, "-s", "coding/workflow/bugyguard.pl", "--",
           "--prompt", task["prompt"], "--out", out, "--write-dir", ws,
           "--name", tid, "--method", task.get("method", "derive"),
           "--repairs", str(repair_budget),
           "--targets", "cocolog,python,c",
           "--python-path", "solution.py", "--c-path", "solution.c",
           "--cocolog-path", "solution.pl",
           "--test-cmd", "sh test_all.sh", "--test-timeout", "120000",
           "--no-history", "--no-cache", "--test-repairs", str(test_repairs)]
    if random_cases > 0:
        cmd += ["--random-cases", str(random_cases), "--random-seed", "20261230"]
    t0 = time.time()
    timed_out = False
    stdout_tail = stderr_tail = ""
    exit_code = None
    try:
        p = subprocess.run(cmd, cwd=ROOT, env=env, capture_output=True, text=True, timeout=timeout_s)
        exit_code = p.returncode
        stdout_tail = "\n".join(p.stdout.splitlines()[-20:])
        stderr_tail = "\n".join(p.stderr.splitlines()[-20:])
    except subprocess.TimeoutExpired as exc:
        timed_out = True
        stdout_tail = (exc.stdout or b"").decode(errors="replace")[-2000:] if isinstance(exc.stdout, bytes) else (exc.stdout or "")[-2000:]
        stderr_tail = (exc.stderr or b"").decode(errors="replace")[-2000:] if isinstance(exc.stderr, bytes) else (exc.stderr or "")[-2000:]
    wall = round(time.time() - t0, 3)
    report = {}
    rp = os.path.join(out, "report.json")
    if os.path.isfile(rp):
        try:
            report = json.load(open(rp))
        except Exception as exc:
            report = {"parse_error": str(exc)}
    q = report.get("quality", {}) if isinstance(report, dict) else {}
    tests = q.get("test", {}) if isinstance(q, dict) else {}
    execj = {}
    ep = os.path.join(out, "execution.json")
    if os.path.isfile(ep):
        try:
            execj = json.load(open(ep))
        except Exception:
            execj = {}
    targets = {}
    for row in execj.get("targets", []):
        if isinstance(row, dict):
            targets[str(row.get("target"))] = {"pass": row.get("pass"), "cases_right": row.get("cases_right"), "cases_total": row.get("cases_total")}
    ext = parse_external(str(tests.get("log_tail", "")))
    for lang in external_expected:
        if lang not in ext:
            # non-scalar cases: Python only is expected
            pass
    pass_all = bool(q.get("pass") is True)
    row = {
        "id": tid,
        "difficulty": task.get("difficulty"),
        "category": task.get("category"),
        "signature": sig[0] if sig else None,
        "params": [list(p) for p in sig[1]] if sig else None,
        "return": sig[2] if sig else None,
        "external_langs": external_expected,
        "pass": pass_all,
        "exit_code": exit_code,
        "timed_out": timed_out,
        "wall_seconds": wall,
        "proof_pass": q.get("proof_pass"),
        "execution_pass": q.get("execution_pass"),
        "test_pass": q.get("test_pass"),
        "external_test_status": q.get("external_test_status"),
        "test": {"status": tests.get("status"), "pass": tests.get("pass"), "exit": tests.get("exit")},
        "targets": targets,
        "external": ext,
        "tokens": report.get("tokens", {}),
        "examples": q.get("examples"),
        "edge_cases": execj.get("edge_cases"),
        "random_cases": execj.get("random_cases"),
        "evidence_counts": report.get("evidence", {}).get("counts") if isinstance(report.get("evidence"), dict) else None,
        "sources": source_stats(ws),
        "stdout_tail": stdout_tail,
        "stderr_tail": stderr_tail,
        "out": out,
        "ws": ws,
    }
    return row


def summarize(rows, tag):
    outdir = os.path.join("/root/work/goals-amd", tag)
    with open(os.path.join(outdir, "rows.jsonl"), "a" if os.path.exists(os.path.join(outdir, "rows.jsonl")) and False else "w") as f:
        pass
    sumj = os.path.join(outdir, "summary.json")
    existing = []
    if os.path.isfile(sumj):
        try:
            existing = json.load(open(sumj)).get("rows", [])
        except Exception:
            existing = []
    byid = {r["id"]: r for r in existing}
    for r in rows:
        byid[r["id"]] = r
    allrows = [byid[k] for k in sorted(byid)]
    n = len(allrows)
    passed = sum(1 for r in allrows if r["pass"])
    targets_pass = {lang: sum(1 for r in allrows if r.get("targets", {}).get(lang, {}).get("pass") is True) for lang in ("cocolog", "python", "c")}
    test_pass = sum(1 for r in allrows if r.get("test_pass") is True)
    ext = {lang: sum(1 for r in allrows if lang in r.get("external_langs", []) and r.get("external", {}).get(lang) is True) for lang in ("python", "c", "cocolog")}
    tok = {"calls": 0, "prompt_tokens": 0, "completion_tokens": 0, "seconds": 0}
    for r in allrows:
        t = r.get("tokens", {})
        for k in tok:
            v = t.get(k, 0)
            if isinstance(v, (int, float)):
                tok[k] += v
    summary = {
        "tag": tag, "total": n, "passed": passed,
        "pass_rate": round(passed / n, 4) if n else 0,
        "targets_pass": targets_pass,
        "external_pass": ext,
        "test_pass": test_pass,
        "tokens": tok,
        "rows": allrows,
    }
    json.dump(summary, open(sumj, "w"), indent=2)
    # markdown
    md = [f"# bugyguard three-language E run — {tag}", "",
          f"Tasks: {n}; pass: {passed}/{n} ({summary['pass_rate']})",
          f"Internal target pass: cocolog {targets_pass['cocolog']}/{n}, python {targets_pass['python']}/{n}, c {targets_pass['c']}/{n}",
          f"External test pass: python {ext['python']}/{n}, c {ext['c']}/{sum(1 for r in allrows if 'c' in r.get('external_langs', []))}, cocolog {ext['cocolog']}/{sum(1 for r in allrows if 'cocolog' in r.get('external_langs', []))}",
          f"Model tokens: {tok}", "",
          "| task | difficulty | pass | cocolog | python | c | external | calls | tokens | wall s |",
          "|---|---|---|---|---|---|---|---|---|---|"]
    for r in allrows:
        tg = r.get("targets", {})
        def mark(lang):
            return "PASS" if tg.get(lang, {}).get("pass") is True else ("FAIL" if tg.get(lang, {}).get("pass") is False else "-")
        ex = ",".join(f"{k}:{'ok' if v else 'fail'}" for k, v in sorted(r.get("external", {}).items()) if k in r.get("external_langs", []))
        t = r.get("tokens", {})
        md.append(f"| {r['id']} | {r.get('difficulty','-')} | {'PASS' if r['pass'] else 'FAIL'} | {mark('cocolog')} | {mark('python')} | {mark('c')} | {ex} | {t.get('calls','-')} | {t.get('prompt_tokens','-')}+{t.get('completion_tokens','-')} | {r.get('wall_seconds','-')} |")
    open(os.path.join(outdir, "report.md"), "w").write("\n".join(md) + "\n")
    return summary


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--task-bank", default=BANK)
    ap.add_argument("--difficulty", default="")
    ap.add_argument("--ids", default="")
    ap.add_argument("--tag", default="run")
    ap.add_argument("--repairs", type=int, default=2)
    ap.add_argument("--timeout", type=int, default=600)
    ap.add_argument("--random-cases", type=int, default=32)
    ap.add_argument("--effort", default="low")
    ap.add_argument("--test-repairs", type=int, default=2)
    ap.add_argument("--skip-master", action="store_true", default=True)
    args = ap.parse_args()
    bank = json.load(open(args.task_bank))
    tasks = bank["tasks"]
    if args.ids:
        wanted = set(x.strip() for x in args.ids.split(",") if x.strip())
        tasks = [t for t in tasks if t["id"] in wanted]
    elif args.difficulty:
        ds = set(x.strip() for x in args.difficulty.split(",") if x.strip())
        tasks = [t for t in tasks if t["difficulty"] in ds]
    # Master class-API prompts do not fit the function charter/derive path yet.
    tasks = [t for t in tasks if parse_signature(t["prompt"]) is not None]
    if not tasks:
        print("no tasks selected")
        sys.exit(2)
    os.makedirs(os.path.join("/root/work/goals-amd", args.tag), exist_ok=True)
    rows = []
    for t in tasks:
        print(f"RUN {t['id']} ({t['difficulty']})", flush=True)
        row = run_e_task(t, args.tag, args.repairs, args.timeout, args.random_cases, args.effort, args.test_repairs)
        rows.append(row)
        print(f"DONE {t['id']} pass={row['pass']} targets={ {k: v.get('pass') for k, v in row['targets'].items()} } test={row['test_pass']} ext={row['external']} wall={row['wall_seconds']}s", flush=True)
        summarize(rows, args.tag)
    s = summarize(rows, args.tag)
    print(json.dumps({k: s[k] for k in ("total", "passed", "pass_rate", "targets_pass", "external_pass", "tokens")}, indent=2))


if __name__ == "__main__":
    main()

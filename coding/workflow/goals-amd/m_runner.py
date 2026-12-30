#!/usr/bin/env python3
"""M (model-only) baseline for the bugyguard three-language benchmark.

One direct model call per (task, language), same backend model/effort as the E
runner.  Generated code is tested with independent harnesses for Python, C and
Cocolog.  E evidence is joined from phase1b+phase2 summaries.
"""
import argparse, ast, json, os, re, shutil, subprocess, sys, time, urllib.request

ROOT = "/root/work/reasoning"
BANK = os.path.join(ROOT, "coding/workflow/suites/evm_tasks.json")
COCOLOG = "/root/work/cocolog/cocolog"
LIB = "/root/work:/root/work/cocolog/library"
KEYFILE = "/root/llm/api-key"
MODEL = "deepseek-v41-flash-1214"
URL = "http://127.0.0.1:8080/v1/chat/completions"

sys.path.insert(0, os.path.dirname(__file__))
import runner as R


def c_abi_type(t):
    if t == "int": return "int64_t"
    if t == "bool": return "bool"
    if t == "float": return "double"
    if t == "string": return "const char *"
    m = re.fullmatch(r"list\((.+)\)", t)
    if m: return None
    raise ValueError(t)


def abi_for(task, sig):
    entry, params, ret = sig
    idn = task["id"]
    fname = "bugy_%s" % idn
    if ret.startswith("list("):
        elem = re.fullmatch(r"list\((.+)\)", ret).group(1)
        if elem != "int":
            raise ValueError("unsupported list return " + ret)
        args = []
        for pn, pt in params:
            m = re.fullmatch(r"list\((.+)\)", pt)
            if m:
                if m.group(1) != "int": raise ValueError(pt)
                args += [f"const int64_t *{pn}", f"int64_t {pn}_n"]
            else:
                args.append(f"{c_abi_type(pt)} {pn}")
        return f"int64_t *{fname}({', '.join(args)}, int64_t *out_n)"
    if any(pt.startswith("list(") for _, pt in params):
        args = []
        for pn, pt in params:
            m = re.fullmatch(r"list\((.+)\)", pt)
            if m:
                if m.group(1) != "int": raise ValueError(pt)
                args += [f"const int64_t *{pn}", f"int64_t {pn}_n"]
            else:
                args.append(f"{c_abi_type(pt)} {pn}")
        return f"{c_abi_type(ret)} {fname}({', '.join(args)})"
    rett = c_abi_type(ret)
    return f"{rett} {fname}({', '.join(c_abi_type(pt) + ' ' + pn for pn, pt in params)})"


def m_prompt(task, lang, sig, abi):
    tid = task["id"]
    if lang == "python":
        return task["m_prompt"]
    if lang == "c":
        return ("Write a C11 implementation of this task:\n\n" + task["prompt"] +
                "\n\nUse this exact ABI and function name:\n" + abi +
                "\n\nReply with only the complete C source code (no main function, no markdown fences).")
    if lang == "cocolog":
        entry, params, ret = sig
        ids = [p[0] for p in params]
        cargs = ", ".join(ids + ["Return"]) if ids else "Return"
        return ("Write a Cocolog predicate implementing this task:\n\n" + task["prompt"] +
                f"\n\nUse this exact predicate name and shape:\nbuggy_{tid}({cargs}) where Return is {ret}.\n"
                "Reply with only the Cocolog source code (no markdown fences).")
    raise ValueError(lang)


def extract_code(text, lang, tid, entry):
    fences = re.findall(r"```[^\n]*\n(.*?)```", text, re.S)
    if fences:
        # pick the longest fence, or one naming the entry
        best = max(fences, key=lambda s: (("buggy_" + tid in s) or (entry in s), len(s)))
        return best.strip() + "\n"
    lines = text.splitlines()
    if lang == "python":
        starts = ("def ", "import ", "from ", "class ", "#!")
        i = next((k for k, l in enumerate(lines) if l.startswith(starts)), 0)
    elif lang == "c":
        starts = ("#include", "typedef", "static", "int64_t", "bool", "double", "char", "const")
        i = next((k for k, l in enumerate(lines) if l.strip().startswith(starts) or ("buggy_" + tid) in l), 0)
    else:
        starts = (":-", "buggy_", "set_prolog")
        i = next((k for k, l in enumerate(lines) if l.strip().startswith(starts) or ("buggy_" + tid) in l), 0)
    return "\n".join(lines[i:]).strip() + "\n"


def c_str_literal(s):
    out = []
    for b in s.encode("utf-8"):
        ch = chr(b)
        if ch == '"': out.append('\\"')
        elif ch == '\\': out.append('\\\\')
        elif ch == '\n': out.append('\\n')
        elif ch == '\r': out.append('\\r')
        elif ch == '\t': out.append('\\t')
        elif 32 <= b < 127: out.append(ch)
        else: out.append("\\x%02x" % b)
    return '"' + "".join(out) + '"'


def c_arg(v, typ):
    if typ == "int":
        if v == -9223372036854775808: return "INT64_MIN"
        if v == 9223372036854775807: return "INT64_MAX"
        return "((int64_t)%dLL)" % v
    if typ == "bool": return "true" if v else "false"
    if typ == "float": return "((double)%r)" % float(v)
    if typ == "string": return c_str_literal(v)
    m = re.fullmatch(r"list\((.+)\)", typ)
    if m:
        if not v: return "NULL, 0"
        return ", ".join(["((const int64_t[]){%s})" % ",".join(str(x) for x in v), str(len(v))])
    raise ValueError(typ)


def c_call(task, sig, cases):
    entry, params, ret = sig
    idn = task["id"]
    fn = "bugy_%s" % idn
    lines = ["#include <stdint.h>", "#include <stdbool.h>", "#include <stdio.h>",
             "#include <string.h>", "#include <math.h>", '#include "solution.c"', ""]
    lines.append("int main(void) { int bad = 0;")
    for i, case in enumerate(cases, 1):
        call_args = []
        li = 0
        for val, (_, typ) in zip(case["args"], params):
            if typ.startswith("list("):
                m = re.fullmatch(r"list\((.+)\)", typ)
                if m.group(1) != "int":
                    raise ValueError("unsupported list param " + typ)
                arrname = "a%d_%d" % (i, li)
                if val:
                    lines.append("    int64_t %s[] = {%s};" % (arrname, " ".join(str(x) for x in val)))
                    call_args += [arrname, str(len(val))]
                else:
                    call_args += ["NULL", "0"]
                li += 1
            else:
                call_args.append(c_arg(val, typ))
        exp = case["expected"]
        if ret.startswith("list("):
            elem = re.fullmatch(r"list\((.+)\)", ret).group(1)
            if elem != "int":
                raise ValueError("unsupported list return " + ret)
            lines.append("    int64_t outn%d = -1;" % i)
            lines.append("    int64_t *got%d = %s(%s, &outn%d);" % (i, fn, ", ".join(call_args), i))
            lines.append("    int64_t exp%d[] = {%s};" % (i, " ".join(str(x) for x in exp) if exp else "0"))
            lines.append("    if (outn%d != %d || memcmp(got%d, exp%d, sizeof(int64_t)*%d) != 0) { fprintf(stderr, \"case %d failed\\n\"); bad = 1; }"
                         % (i, len(exp), i, i, len(exp), i))
        elif ret == "string":
            lines.append("    const char *got%d = %s(%s);" % (i, fn, ", ".join(call_args)))
            lines.append("    if (!got%d || strcmp(got%d, %s) != 0) { fprintf(stderr, \"case %d failed\\n\"); bad = 1; }"
                         % (i, i, c_str_literal(exp), i))
        elif ret == "float":
            lines.append("    double got%d = %s(%s);" % (i, fn, ", ".join(call_args)))
            lines.append("    if (fabs(got%d - (double)%r) > 1e-6) { fprintf(stderr, \"case %d failed\\n\"); bad = 1; }" % (i, float(exp), i))
        elif ret == "bool":
            lines.append("    bool got%d = %s(%s);" % (i, fn, ", ".join(call_args)))
            lines.append("    if ((got%d ? true : false) != %s) { fprintf(stderr, \"case %d failed\\n\"); bad = 1; }" % (i, "true" if exp else "false", i))
        else:
            lines.append("    int64_t got%d = %s(%s);" % (i, fn, ", ".join(call_args)))
            lines.append("    if (got%d != %s) { fprintf(stderr, \"case %d failed\\n\"); bad = 1; }" % (i, c_arg(exp, "int"), i))
    lines += ['    if (bad) return 1;', '    puts("c ok"); return 0;', '}']
    return "\n".join(lines) + "\n"

def coco_m_harness(task, sig, cases):
    entry, params, ret = sig
    tid = task["id"]
    lines = [":- set_prolog_flag(double_quotes, string).", ":- consult('solution.pl').", ""]
    lines.append('check(G) :- ( catch(G, E, (print_message(error, E), fail)) -> true ; format("FAIL ~q~n", [G]), halt(1)).')
    checks = []
    for i, case in enumerate(cases):
        args = ", ".join(R.coco_value(a) for a in case["args"])
        rv = "R%d" % i
        exp = case["expected"]
        goal = f"buggy_{tid}({args}, {rv})" if args else f"buggy_{tid}({rv})"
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


def call_model(prompt, timeout=600):
    key = open(KEYFILE).read().strip()
    body = {
        "model": MODEL,
        "messages": [{"role": "user", "content": prompt}],
        "max_tokens": 8192,
        "chat_template_kwargs": {"reasoning_effort": "low"},
    }
    req = urllib.request.Request(URL, data=json.dumps(body).encode(), headers={
        "Content-Type": "application/json", "Authorization": "Bearer " + key})
    t0 = time.time()
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            data = json.loads(resp.read().decode())
        wall = round(time.time() - t0, 3)
        msg = data["choices"][0]["message"]
        return msg.get("content") or "", data.get("usage", {}), wall, None
    except Exception as exc:
        return "", {}, round(time.time() - t0, 3), str(exc)


def run_one(task, lang, tag, timeout, effort_ignored="low"):
    tid = task["id"]
    sig = R.parse_signature(task["prompt"])
    cases = R.parse_cases(task)
    abi = abi_for(task, sig) if lang == "c" else ""
    prompt = m_prompt(task, lang, sig, abi)
    base = os.path.join("/root/work/goals-amd", tag, tid, lang)
    ws = os.path.join(base, "ws")
    if os.path.exists(base): shutil.rmtree(base)
    os.makedirs(ws, exist_ok=True)
    reply, usage, wall, err = call_model(prompt, timeout)
    code = extract_code(reply, lang, tid, sig[0]) if reply else ""
    fname = {"python": "solution.py", "c": "solution.c", "cocolog": "solution.pl"}[lang]
    open(os.path.join(ws, fname), "w").write(code)
    log = ""
    pass_ = False
    if err:
        stage = "model_error:" + err
    elif not code.strip():
        stage = "empty_code"
    else:
        if lang == "python":
            tests = "\n".join(task["tests"])
            open(os.path.join(ws, "test.py"), "w").write(
                "import os, sys\nsys.path.insert(0, os.getcwd())\nfrom solution import %s\n%s\n" % (task["entry"], tests))
            p = subprocess.run(["python3", "-B", "test.py"], cwd=ws, capture_output=True, text=True, timeout=120)
            log = (p.stdout + p.stderr)[-1500:]; pass_ = p.returncode == 0
            stage = "ok" if pass_ else "test_fail"
        elif lang == "c":
            open(os.path.join(ws, "c_test.c"), "w").write(c_call(task, sig, cases))
            p = subprocess.run(["gcc", "-O2", "-std=c11", "c_test.c", "-lm", "-o", "c_test"], cwd=ws, capture_output=True, text=True, timeout=120)
            if p.returncode != 0:
                stage = "compile_fail"; log = (p.stdout + p.stderr)[-1500:]
            else:
                p2 = subprocess.run(["./c_test"], cwd=ws, capture_output=True, text=True, timeout=60)
                log = (p2.stdout + p2.stderr)[-1500:]; pass_ = p2.returncode == 0
                stage = "ok" if pass_ else "test_fail"
        else:
            open(os.path.join(ws, "coco_test.pl"), "w").write(coco_m_harness(task, sig, cases))
            cmd = [COCOLOG, "-s", "coco_test.pl"]
            env = os.environ.copy(); env["COCOLOG_LIBRARY"] = LIB
            p = subprocess.run(cmd, cwd=ws, env=env, capture_output=True, text=True, timeout=120)
            log = (p.stdout + p.stderr)[-1500:]; pass_ = p.returncode == 0
            stage = "ok" if pass_ else "test_fail"
    code_lines = [l for l in code.splitlines() if l.strip() and not l.lstrip().startswith(("#", "%%", "/*", "*"))]
    row = {
        "id": tid, "lang": lang, "difficulty": task["difficulty"],
        "pass": pass_, "stage": stage, "wall_seconds": wall,
        "tokens": {"prompt_tokens": usage.get("prompt_tokens", 0),
                   "completion_tokens": usage.get("completion_tokens", 0)},
        "code_lines": len(code_lines), "code_chars": len(code),
        "prompt": prompt[:4000], "reply_chars": len(reply), "log": log,
        "ws": ws, "file": fname,
    }
    return row


def summarize(rows, tag):
    d = os.path.join("/root/work/goals-amd", tag)
    os.makedirs(d, exist_ok=True)
    prior = []
    sp = os.path.join(d, "summary.json")
    if os.path.isfile(sp):
        try: prior = json.load(open(sp)).get("rows", [])
        except Exception: prior = []
    by = {(r["id"], r["lang"]): r for r in prior}
    for r in rows: by[(r["id"], r["lang"])] = r
    allrows = [by[k] for k in sorted(by)]
    langs = ("python", "c", "cocolog")
    pass_by = {l: sum(1 for r in allrows if r["lang"] == l and r["pass"]) for l in langs}
    total_by = {l: sum(1 for r in allrows if r["lang"] == l) for l in langs}
    tok = {"prompt_tokens": 0, "completion_tokens": 0, "wall_seconds": 0}
    for r in allrows:
        tok["prompt_tokens"] += r["tokens"].get("prompt_tokens", 0)
        tok["completion_tokens"] += r["tokens"].get("completion_tokens", 0)
        tok["wall_seconds"] += r.get("wall_seconds", 0)
    summary = {"tag": tag, "total": len(allrows), "passed": sum(1 for r in allrows if r["pass"]),
               "pass_by_lang": pass_by, "total_by_lang": total_by, "tokens": tok, "rows": allrows}
    json.dump(summary, open(sp, "w"), indent=2)
    md = [f"# bugyguard M (model-only) baseline — {tag}", "",
          f"Total cells: {len(allrows)}; passed: {summary['passed']}",
          "Pass by language: " + ", ".join(f"{l} {pass_by[l]}/{total_by[l]}" for l in langs),
          f"Tokens: {tok}", "",
          "| task | lang | pass | stage | prompt tok | completion tok | wall s | code lines |",
          "|---|---|---|---|---|---|---|---|"]
    for r in allrows:
        md.append(f"| {r['id']} | {r['lang']} | {'PASS' if r['pass'] else 'FAIL'} | {r['stage']} | {r['tokens'].get('prompt_tokens',0)} | {r['tokens'].get('completion_tokens',0)} | {r.get('wall_seconds',0)} | {r['code_lines']} |")
    open(os.path.join(d, "report.md"), "w").write("\n".join(md) + "\n")
    return summary


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--ids", default="")
    ap.add_argument("--difficulty", default="")
    ap.add_argument("--langs", default="python,c,cocolog")
    ap.add_argument("--tag", default="m-phase1")
    ap.add_argument("--timeout", type=int, default=600)
    args = ap.parse_args()
    bank = json.load(open(BANK))["tasks"]
    tasks = [t for t in bank if R.parse_signature(t["prompt"]) is not None]
    if args.ids:
        wanted = set(x.strip() for x in args.ids.split(",") if x.strip())
        tasks = [t for t in tasks if t["id"] in wanted]
    if args.difficulty:
        ds = set(x.strip() for x in args.difficulty.split(",") if x.strip())
        tasks = [t for t in tasks if t["difficulty"] in ds]
    langs = [x.strip() for x in args.langs.split(",") if x.strip()]
    rows = []
    for t in tasks:
        for lang in langs:
            print(f"RUN {t['id']} [{lang}]", flush=True)
            r = run_one(t, lang, args.tag, args.timeout)
            rows.append(r)
            print(f"DONE {t['id']} [{lang}] pass={r['pass']} stage={r['stage']} tok={r['tokens']} wall={r['wall_seconds']}s", flush=True)
            summarize(rows, args.tag)
    s = summarize(rows, args.tag)
    print(json.dumps({k: s[k] for k in ("total", "passed", "pass_by_lang", "total_by_lang", "tokens")}, indent=2))


if __name__ == "__main__":
    main()

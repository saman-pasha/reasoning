#!/usr/bin/env python3
"""Join E (reasoning) and M (model-only) three-language evidence."""
import json, os, sys

BASE = "/root/work/goals-amd"
LANGS = ("cocolog", "python", "c")

def load_e():
    rows = {}
    for tag in ("phase1b", "phase2"):
        d = json.load(open(os.path.join(BASE, tag, "summary.json")))
        for r in d["rows"]:
            rows[r["id"]] = r
    return rows

def load_m(tag):
    p = os.path.join(BASE, tag, "summary.json")
    return json.load(open(p)) if os.path.exists(p) else {"rows": []}

def main(tag):
    e = load_e()
    m = load_m(tag)
    mrows = {(r["id"], r["lang"]): r for r in m.get("rows", [])}
    ids = sorted(e)
    langs = ("python", "c", "cocolog")
    e_pass = {l: 0 for l in langs}
    m_pass = {l: 0 for l in langs}
    e_tok = {"prompt_tokens": 0, "completion_tokens": 0, "seconds": 0}
    m_tok = {"prompt_tokens": 0, "completion_tokens": 0, "seconds": 0}
    tasks = []
    for tid in ids:
        er = e[tid]
        mt = {}
        mtok = {"prompt_tokens": 0, "completion_tokens": 0, "seconds": 0}
        for l in langs:
            mr = mrows.get((tid, l))
            mt[l] = {"pass": bool(mr and mr.get("pass")), "stage": mr.get("stage") if mr else "missing",
                     "wall_seconds": mr.get("wall_seconds", 0) if mr else 0,
                     "prompt_tokens": mr["tokens"].get("prompt_tokens", 0) if mr else 0,
                     "completion_tokens": mr["tokens"].get("completion_tokens", 0) if mr else 0}
            mtok["prompt_tokens"] += mt[l]["prompt_tokens"]
            mtok["completion_tokens"] += mt[l]["completion_tokens"]
            mtok["seconds"] += mt[l]["wall_seconds"]
            if mt[l]["pass"]: m_pass[l] += 1
        epass = all(er.get("external", {}).get(l) is True for l in langs)
        for l in langs:
            if er.get("external", {}).get(l) is True: e_pass[l] += 1
        t = er.get("tokens", {})
        e_tok["prompt_tokens"] += t.get("prompt_tokens", 0)
        e_tok["completion_tokens"] += t.get("completion_tokens", 0)
        e_tok["seconds"] += t.get("seconds", 0)
        m_tok["prompt_tokens"] += mtok["prompt_tokens"]
        m_tok["completion_tokens"] += mtok["completion_tokens"]
        m_tok["seconds"] += mtok["seconds"]
        tasks.append({"id": tid, "difficulty": er.get("difficulty"), "e_pass": epass,
                      "e_tokens": t, "e_wall": er.get("wall_seconds", 0),
                      "m": mt, "m_tokens": mtok})
    summary = {"tag": tag, "tasks": len(ids),
               "e_pass_by_lang": e_pass, "m_pass_by_lang": m_pass,
               "e_tokens": e_tok, "m_tokens_three_lang": m_tok, "rows": tasks}
    out = os.path.join(BASE, tag)
    os.makedirs(out, exist_ok=True)
    json.dump(summary, open(os.path.join(out, "comparison.json"), "w"), indent=2)
    md = ["# E vs M three-language comparison — %s" % tag, "",
          "Tasks: %d (easy+medium+hard+expert function bank)" % len(ids), "",
          "| arm | Python | C | Cocolog |", "|---|---|---|---|",
          "| E (reasoning facts-only, all 3 targets per task) | %d/%d | %d/%d | %d/%d |" %
          (e_pass["python"], len(ids), e_pass["c"], len(ids), e_pass["cocolog"], len(ids)),
          "| M (model-only, one call per language) | %d/%d | %d/%d | %d/%d |" %
          (m_pass["python"], len(ids), m_pass["c"], len(ids), m_pass["cocolog"], len(ids)),
          "", "## Token/time",
          "- E tasks (all 3 languages): prompt %d, completion %d, model seconds %.1f" %
          (e_tok["prompt_tokens"], e_tok["completion_tokens"], e_tok["seconds"]),
          "- M three languages: prompt %d, completion %d, wall seconds %.1f" %
          (m_tok["prompt_tokens"], m_tok["completion_tokens"], m_tok["seconds"]),
          "", "## Per task", "",
          "| task | E pass all3 | E prompt+comp | E sec | M py | M c | M cocolog | M prompt+comp | M sec |",
          "|---|---|---|---|---|---|---|---|---|"]
    for t in tasks:
        e = t["e_tokens"]
        mt = t["m_tokens"]
        def mark(l): return "PASS" if t["m"][l]["pass"] else "FAIL:" + str(t["m"][l]["stage"])
        md.append("| %s | %s | %d+%d | %.1f | %s | %s | %s | %d+%d | %.1f |" % (
            t["id"], "PASS" if t["e_pass"] else "FAIL",
            e.get("prompt_tokens", 0), e.get("completion_tokens", 0), e.get("seconds", 0),
            mark("python"), mark("c"), mark("cocolog"),
            mt["prompt_tokens"], mt["completion_tokens"], mt["seconds"]))
    open(os.path.join(out, "comparison.md"), "w").write("\n".join(md) + "\n")
    print(json.dumps({k: summary[k] for k in ("tasks", "e_pass_by_lang", "m_pass_by_lang", "e_tokens", "m_tokens_three_lang")}, indent=2))

if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "m-all")

#!/usr/bin/env python3
# accept.py CHECKOUT [NAME...] -- the acceptance checks of library(andpar)'s `A & B', written
# before the arms of the second round ran and the same for each. A check is a small program run in
# a process of its own (cocolog -s FILE, the checkout's binary and library), with a ceiling. PLAIN
# means: what the same program prints with `,' in place of `&'; else the text is given here, from
# the prompt's words. Each is run with 1, 2, 4 and 8 workers, RUNS times each, since what tasks do
# together can go wrong once in a while.
import os, re, subprocess, sys, tempfile, json, time
PLAIN = object()
ROOT = os.path.abspath(sys.argv[1]); ONLY = sys.argv[2:]
RUNS = int(os.environ.get("RUNS", "2")); CEIL = float(os.environ.get("CEIL", "20"))
WORKERS = os.environ.get("WORKERS", "1 2 4 8").split()
HEAD = """
sols(T, G) :- catch(findall(T, G, L), E, L = raised(E)), ball(L, B), writeq(B), nl.
ball(raised(error(F, _)), raised(error(F))) :- !.
ball(B, B).
try(G) :- ( catch(G, E, (ball(raised(E), B), writeq(B), nl, fail)) -> writeq(yes) ; writeq(no) ), nl.
first(N, T, G) :- findnsols(N, T, G, L), !, writeq(L), nl.
first(_, _, _) :- writeq(none), nl.
"""
C = []
def check(name, what, body, want=PLAIN, ceil=None):
    C.append((name, what, body, want, ceil or CEIL))

# ---- the surface ---------------------------------------------------------------------
check("op", "`&' is an operator, 950 xfy, once the library is loaded",
      "main :- ( current_op(P, T, &) -> writeq(P-T) ; writeq(none) ), nl.", "950-xfy\n")
check("reads", "a & b & c, and its place under the comma",
      "main :- X = (a & b & c, d), write_canonical(X), nl.", "','(&(a,&(b,c)),d)\n")
check("quiet", "the library loads with no word", "main :- writeq(ok), nl.", "ok\n")

# ---- answers: the plain conjunction's, in its order -------------------------------------
check("order", "every answer, in Prolog's order", "main :- sols(X-Y, (member(X,[1,2,3]) {&} member(Y,[a,b]))).")
check("three", "three goals", "main :- sols(X/Y/Z, (member(X,[1,2]) {&} member(Y,[a,b]) {&} member(Z,[p,q]))).")
check("left_nest", "a conjunction on the left", "main :- sols(X/Y/Z, ((member(X,[1,2]) {&} member(Y,[a,b])) {&} member(Z,[p,q]))).")
check("mixed", "a plain conjunction inside each side", "main :- sols(X/Y/Z/W, ((member(X,[1,2]), Y is X*10) {&} (member(Z,[p,q]), W = f(Z)))).")
check("shared", "a variable of both sides", "main :- sols(X-Y, (member(X,[1,2]) {&} Y = X)).")
check("aliased", "two names of one variable", "main :- sols(X-Y, (X = Y, (X = 1 {&} Y = 2))), sols(X2-Y2, (X2 = Y2, (X2 = 1 {&} Y2 = 1))).")
check("hidden", "a variable shared inside bound terms", "main :- sols(T, (T = f(Z), U = g(Z, 7), (T = f(1) {&} U = g(W, _), W == 1))).")
check("ground", "ground terms shared", "main :- L = [3,1,2], sols(S-M, (sum_list(L, S) {&} max_list(L, M))).")
check("fails", "a side that fails", "main :- sols(X, (member(X,[1,2]) {&} fail)), sols(X1, (fail {&} member(X1,[1,2]))), sols(x, (fail {&} fail)).")
check("late_var", "a variable made in B lives on outside", "main :- ( true {&} Y = p(V, V) ), Y = p(1, W), writeq(Y-W), nl.")
check("b_vars", "two answers of B that share a variable of the clause", "main :- ( true {&} (P = q(K), Q = r(K)) ), K = 5, writeq(P-Q), nl.")
check("a_vars", "the same on A's side", "main :- ( (P = q(K), Q = r(K)) {&} true ), K = 5, writeq(P-Q), nl.")
check("cut_local", "a cut inside a side is that side's", "main :- sols(X-Y, ((member(X,[1,2,3]), !) {&} member(Y,[a,b]))), sols(Y1, (true {&} (member(Y1,[a,b]), !))).")
check("cut_clause", "the clause's other choices stand", "p(1) :- true {&} true.\np(2).\nmain :- sols(X, p(X)).")
check("ite", "an if-then-else inside a side", "main :- sols(X-Z-Y, ((member(X,[1,2]), ( X > 1 -> Z = big ; Z = small )) {&} Y = 1)).")
check("numbers", "numbers of every kind out of B", "main :- ( true {&} Y = [1r3, 2.5, -0.0, 9223372036854775807, -7] ), writeq(Y), nl.")
check("atoms", "atoms that want quotes out of B", "main :- ( true {&} Y = ['a b', [], '[]', {}, {x}, 'X', '\\n', - 1, a:b, f(;), 'don''t'] ), writeq(Y), nl.")
check("strings", "a string out of B is a string", "main :- atom_string(abc, S0), ( true {&} atom_string(abc, S) ), ( string(S) -> writeq(string) ; writeq(no_string(S)) ), nl, ( S == S0 -> writeq(same) ; writeq(other) ), nl.",
      "string\nsame\n")
check("big", "a large answer out of B", "main :- ( true {&} numlist(1, 100000, L) ), length(L, N), last(L, E), writeq(N/E), nl.")
check("endless_b", "B with no end of answers gives its first ones", "main :- first(3, X-Y, (member(X,[1,2]) {&} between(1, inf, Y))).")
check("endless_a", "A with no end of answers gives its first ones", "main :- first(3, X-Y, (between(1, inf, X) {&} member(Y,[a,b]))).")
check("once", "one answer of many", "main :- try((once((member(X,[1,2]) {&} member(Y,[a,b]))), X-Y == 1-a)).")
check("naf", "under \\+, call/1 and forall/2", "main :- try(\\+ (fail {&} true)), try(\\+ (true {&} true)), G = (X = 1 {&} Y = 2), try((call(G), X+Y =:= 3)), try(forall((member(A,[1,2]) {&} member(B,[1,2])), A*B < 5)).")

# ---- errors: the plain conjunction's ---------------------------------------------------
check("fail_err", "a failure before an error fails (outside a world)", "main :- try((fail {&} throw(x))).")
check("fail_err_in", "the same inside async_run/1", "main :- async_run(try((fail {&} throw(x)))).")
check("err_a", "A's error", "main :- try((throw(a) {&} true)), try((throw(a) {&} throw(b))), try((throw(a) {&} fail)).")
check("err_b", "B's error after A's answer", "main :- try((true {&} throw(b))), try((member(_,[1,2]) {&} throw(b))), sols(X, (member(X,[1,2]) {&} throw(b))).")
check("err_iso", "an error's own term", "main :- try((_ is foo+1 {&} true)), try((true {&} _ is foo+1)), try((true {&} no_such_pred_xyz)), try((atom_length(_, _) {&} true)).")
check("err_late", "an error past B's first answer is met only on backtracking",
      "main :- try((once((member(X,[1,2]) {&} ( Y = a ; throw(late) ))), X-Y == 1-a)), sols(X1-Y1, (member(X1,[1,2]) {&} ( Y1 = a ; throw(late) ))).")
check("unbound", "a side that is no goal", "main :- G = _, try((G {&} true)), H = 3, try((H {&} true)).", "raised(error(instantiation_error))\nno\nraised(error(type_error(callable,3)))\nno\n")
check("err_after", "the conjunction works on after an error", "main :- try((true {&} throw(b))), try((fail {&} true)), sols(X-Y, (member(X,[1,2]) {&} member(Y,[a]))).")

# ---- the prompt's own words ---------------------------------------------------------------
check("b_cuts", "a failing B cuts the whole conjunction: A is not asked again",
      ":- dynamic(seen/1).\nmain :- try(((member(X,[1,2,3]), assertz(seen(X))) & fail)), findall(S, seen(S), L), length(L, N), ( N =< 1 -> writeq(asked_once) ; writeq(asked(N)) ), nl.", "no\nasked_once\n")
check("b_cuts_endless", "a failing B ends an A that has no end of answers", "main :- try((repeat & fail)).", "no\n")
check("a_fails_endless", "a failing A does not wait for a B with no end", "loop :- loop.\nmain :- try((fail {&} loop)).")
check("a_fails_endless_in", "the same inside async_run/1", "loop :- loop.\nmain :- async_run(try((fail {&} loop))).")
check("together", "B runs while A runs: A waits for what B sends",
      "main :- async_run(( channel(C), ( channel_recv(C, X) & channel_send(C, hello) ), writeq(X), nl )).", "hello\n")
check("together_2", "and A sends what B waits for",
      "main :- async_run(( channel(C), channel(D), ( (channel_send(C, one), channel_recv(D, Y)) & (channel_recv(C, X), channel_send(D, two)) ), writeq(X-Y), nl )).", "one-two\n")
check("not_together", "goals that share a variable run in order",
      ":- dynamic(log/1).\nmain :- try(( (assertz(log(a1)), async_yield_some, X = 1, assertz(log(a2))) & (assertz(log(b1)), X = 1, assertz(log(b2))) )), findall(L, log(L), Ls), writeq(Ls), nl.\nasync_yield_some :- catch(async_run((yield, yield, yield)), _, true).",
      "yes\n[a1,a2,b1,b2]\n")
check("in_place", "A runs in place: it sees its own task's b_setval/2 (in a world)", "main :- async_run(( b_setval(k, 41), ( (b_getval(k, V), W is V+1) & true ), writeq(W), nl )).", "42\n")
check("in_place_out", "the same outside a world", "main :- b_setval(k, 41), ( (b_getval(k, V), W is V+1) & true ), writeq(W), nl.", "42\n")

# ---- many, deep, nested ----------------------------------------------------------------------
check("many_in", "3000 conjunctions in one world", "main :- async_run(forall(between(1, 3000, I), ( (X = I & Y = I), X == Y ))), writeq(done), nl.", "done\n", 60)
check("many_out", "300 conjunctions, each outside a world", "main :- forall(between(1, 300, I), ( (X = I & Y = I), X == Y )), writeq(done), nl.", "done\n", 60)
FIB = "f(N, N) :- N < 2, !.\nf(N, F) :- A is N-1, B is N-2, ( f(A, X) & f(B, Y) ), F is X+Y.\n"
check("tree", "a tree of conjunctions", FIB + "main :- f(13, F), writeq(F), nl.", "233\n", 60)
check("tree_in", "the same inside async_run/1", FIB + "main :- async_run((f(13, F), writeq(F), nl)).", "233\n", 60)
check("wide", "twenty goals in one conjunction", "main :- ( A1=1 & A2=2 & A3=3 & A4=4 & A5=5 & A6=6 & A7=7 & A8=8 & A9=9 & A10=10 & A11=11 & A12=12 & A13=13 & A14=14 & A15=15 & A16=16 & A17=17 & A18=18 & A19=19 & A20=20 ), sum_list([A1,A2,A3,A4,A5,A6,A7,A8,A9,A10,A11,A12,A13,A14,A15,A16,A17,A18,A19,A20], S), writeq(S), nl.", "210\n")
check("in_task", "inside another green task", "main :- async_run(( go(findall(X-Y, (member(X,[1,2]) & member(Y,[a,b])), _), F), await(F, G), G = findall(_, _, L), writeq(L), nl )).", None)

# ---- the program's own clauses ------------------------------------------------------------------
check("own", "each side calls the program's predicates and facts", "f(1). f(2).\ng(X, Y) :- Y is X*X.\nmain :- sols(X-Z, (f(X) {&} (f(Y), g(Y, Z)))).")
check("asserts", "both sides assert", ":- dynamic(q/1).\nmain :- ( forall(between(1,50,I), assertz(q(I))) {&} forall(between(51,100,J), assertz(q(J))) ), findall(X, q(X), L), msort(L, M), length(M, N), sum_list(M, S), writeq(N/S), nl.")

BIN = os.path.join(ROOT, "cocolog"); D = tempfile.mkdtemp(prefix="accept-")
def run(prog, w, ceil):
    f = os.path.join(D, "t%d.pl" % os.getpid()); open(f, "w").write(prog)
    e = {"PATH": os.environ["PATH"], "HOME": os.environ.get("HOME", "/root"), "COCOLOG_LIBRARY": os.path.join(ROOT, "library")}
    if w: e["COCOLOG_GREEN_WORKERS"] = w
    t = time.time()
    try:
        r = subprocess.run([BIN, "-s", f], cwd=D, env=e, stdin=subprocess.DEVNULL, capture_output=True, timeout=ceil)
        return r.stdout.decode("utf-8", "replace"), r.stderr.decode("utf-8", "replace"), r.returncode, time.time() - t
    except subprocess.TimeoutExpired as x:
        return (x.stdout or b"").decode("utf-8", "replace") + "<no end in %gs>" % ceil, "", 124, ceil
LOAD = os.environ.get("ANDPAR_HEAD", ":- use_module(library(andpar)).\n")
bad = 0; out = []
for name, what, body, want, ceil in C:
    if ONLY and name not in ONLY: continue
    if want is PLAIN:
        exp = run(HEAD + body.replace("{&}", ","), None, ceil)[0]; src = "plain"
    elif want is None:
        exp = "[1-a,1-b,2-a,2-b]\n"; src = "given"
    else: exp = want; src = "given"
    prog = LOAD + HEAD + body.replace("{&}", "&"); got = {}; worst = 0
    for w in WORKERS:
        for _ in range(RUNS):
            o, er, rc, s = run(prog, w, ceil); worst = max(worst, s)
            k = "ok" if o == exp and rc == 0 and (name != "quiet" or not er.strip()) else (o.strip()[:300] + (" | " + er.strip()[:200] if er.strip() else "") + " | exit %d" % rc)
            got.setdefault(k, []).append(w)
    n = sum(len(v) for v in got.values()); ok = len(got.get("ok", []))
    v = "ok" if ok == n else "WRONG" if ok == 0 else "SOMETIMES"
    bad += v != "ok"; out.append({"check": name, "what": what, "verdict": v, "ok": ok, "runs": n, "want": exp, "got": {k: v2 for k, v2 in got.items() if k != "ok"}, "worst_s": round(worst, 2)})
    print("%-9s %-18s %d/%d  %.2fs  %s" % (v, name, ok, n, worst, what), flush=True)
    if v != "ok":
        print("            want (%s): %s" % (src, exp.strip()[:300].replace("\n", " / ")))
        for k, v2 in got.items():
            if k != "ok": print("            got, workers %s: %s" % (",".join(v2), k.replace("\n", " / ")))
print("%d checks, %d not right" % (len(out), bad))
if os.environ.get("JSON"): json.dump(out, open(os.environ["JSON"], "w"), indent=1)

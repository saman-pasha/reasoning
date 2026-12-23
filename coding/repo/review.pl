%% coding/repo/review.pl -- THE REVIEW THE LOOP MAKES OF ITS OWN WORK (2.101.0).
%%
%% The owner: "The way you guide agent to correct these four points should be
%% the part of loop itself." What a reviewer outside the session had done
%% by hand over three of cicilang's steps, with no model in it:
%%
%%   1. THE QUICK GATES. Each test script the repository's instructions
%%      name, whole, that ends in two minutes (1.6.193 turned one of 17
%%      seconds RED and was committed).
%%   2. THE REPORTED FORMS THEMSELVES. A program the task's text gives is
%%      run as it stands (one was called done and was not: the agent's own
%%      file held another beside it).
%%   3. THE FORMS BESIDE THE CHANGE. Each program the change adds or edits,
%%      and the task's, in the variants c_forms.pl makes; two of them as one
%%      program; names of the two that are one.
%%   Each runs on the reference, on the tree as it is and on the tree the
%%   work began at. The reference says which variant is a program and what
%%   it prints. What the tree answers otherwise is a finding:
%%        broken    the old tree was right: a fault of the change
%%        wrong     another answer, or a crash, with no word
%%        refused   a valid program is not taken
%%   4. EACH FINDING IS MADE SMALL, one unit or element less while it stays
%%      the same finding, and told once.
%%
%% review(+Options, -Report): repo(Dir), base(Commit), seconds(S) (180),
%% jobs(J) (the processors less one), text(Atom) the task's text, work(Dir)
%% where it writes, seed(N), gates(true|false), most(N) findings told (8),
%% old(Dir) the tree the work began at, where there is one that is built.
%% Report: review(Counts, Gates, Findings); review_text/2 says it.
%%
%% What it can judge is said by review_target/2: a repository that is a C
%% and C++ compiler with a reference beside it (cicilang and clang).

:- use_module(library(process)).
:- use_module(library(os)).
:- use_module('coding/repo/discover.pl').
:- use_module('coding/repo/c_forms.pl').

%% review_target(+Repo, -Target): compilers(lang, New, Ref) for each
%% language, New below the tree that is judged
review_target(Repo, target(cc('bin/cicilang', 'bin/cicilang++'), ref(C, Cxx), 'module')) :-
    review_file(Repo, 'library/ccl_driver.pl'), review_file(Repo, 'bin/cicilang'),
    ( getenv('LLVM', L), L \== '' -> atom_concat(L, '/bin/clang', C), atom_concat(L, '/bin/clang++', Cxx) ; C = clang, Cxx = 'clang++' ).

review_file(D, F) :- atomic_list_concat([D, '/', F], P), exists_file(P).

review(Opts, review(Counts, Gates, Findings)) :-
    review_opt(repo(Repo), Opts, '.'), review_opt(base(Base), Opts, 'HEAD'), review_opt(seconds(Secs), Opts, 180),
    os_cpus(Cpus), J0 is max(1, Cpus - 1), review_opt(jobs(J), Opts, J0),
    os_pid(Pid), format(atom(W0), '/tmp/review_~w', [Pid]), review_opt(work(W), Opts, W0),
    review_opt(text(Text), Opts, ''), review_opt(seed(Seed), Opts, 1), review_opt(most(Most), Opts, 8), review_opt(gates(G), Opts, true),
    review_sh('rm -rf ''~w'' && mkdir -p ''~w/p''', [W, W], 60000, _, 0),
    ( G == true -> review_gates(Repo, W, Gates) ; Gates = [] ),
    get_time(T0), End is T0 + Secs,
    (   review_target(Repo, Target)
    ->  ( review_opt(old(Old0), Opts, none), Old0 \== none -> Old = Old0 ; review_old(Repo, Base, Target, W, Old) ),
        review_seeds(Repo, Base, Text, Seeds),
        nb_setval('$rv', rv(W, Repo, Old, Target, J)), nb_setval('$rv_n', 0), nb_setval('$rv_seen', []), nb_setval('$rv_counts', []), nb_setval('$rv_signs', []), nb_setval('$rv_exact', no),
        review_first(Seeds, Good, F0),
        review_runs(Seeds, F0),
        review_pools(Good, Seed, Pools),
        MakeEnd is T0 + Secs * 0.65,
        review_rounds(Pools, MakeEnd, F0, F1),
        review_pick(F1, Most, F2),
        nb_setval('$rv_exact', yes),
        review_small(F2, End, F3),
        review_unlike(F3, Findings0), review_order(Findings0, Findings),
        nb_getval('$rv_counts', Cs), length(Seeds, NS), Counts = [programs-NS|Cs]
    ;   Counts = [], Findings = []
    ).

%% a tree where no program of the change is right is a tree this process
%% cannot run (a variable not set, a library not built): no finding
review_runs(Seeds, Fs) :-
    nb_getval('$rv_counts', Cs),
    (   ( Seeds == [] ; memberchk(ok-_, Cs) ; Fs == [] ) -> true
    ;   Fs = [f(_, _, _, _, Id)|_], nb_getval('$rv', rv(W, _, _, _, _)),
        review_sh('head -c 300 ''~w/p/~w.nlog''', [W, Id], 5000, O, _),
        throw(error(review_cannot_run(O), _)) ).

review_opt(T, Opts, D) :- T =.. [N, V], ( G =.. [N, X], memberchk(G, Opts) -> V = X ; V = D ).

review_sh(F, As, Ms, Out, Exit) :- format(atom(C), F, As), proc_run(C, Ms, Cs, Exit), atom_codes(Out, Cs).

%% ---- the tree the work began at -------------------------------------------------

%% a checkout of Base with its build output: the module's, copied where the
%% change left the module alone, else built there. `none' where it does not
%% answer: then nothing is called broken
review_old(Repo, Base, target(cc(C, _), _, Mod), W, Old) :-
    format(atom(Dir), '~w/old', [W]),
    (   review_sh('cd ''~w'' && git archive --format=tar ~w | (mkdir -p ''~w'' && cd ''~w'' && tar xf - 2>/dev/null); test -f ''~w/~w''', [Repo, Base, Dir, Dir, Dir, C], 120000, _, 0),
        review_sh('cd ''~w'' && if git diff --quiet ~w -- ~w; then cp library/*.so ''~w/library/''; else cd ''~w'' && sh ~w/build.sh; fi', [Repo, Base, Mod, Dir, Dir, Mod], 900000, _, 0),
        review_sh('cd ''~w'' && HOME=''~w'' ./~w --version', [Dir, W, C], 60000, _, 0)
    ->  Old = Dir
    ;   Old = none ).

%% ---- the programs ----------------------------------------------------------------

%% seed(From, Lang, Flags, Nodes): the task's own programs, then the files
%% of the change that have a main
review_seeds(Repo, Base, Text, Seeds) :-
    findall(seed(reported, L, [], Ns), review_told(Text, L, Ns), S1),
    review_sh('cd ''~w'' && ( git diff --name-only --diff-filter=AM ~w ; git ls-files --others --exclude-standard ) | grep -E ''\\.(c|cpp|cc|cxx)$'' | sort -u | head -200', [Repo, Base], 60000, O, _),
    atomic_list_concat(Fs, '\n', O),
    findall(seed(F, L, Fl, Ns), ( member(F, Fs), F \== '', review_program(Repo, F, L, Fl, Ns) ), S2),
    append(S1, S2, Seeds).

review_program(Repo, F, L, Flags, Ns) :-
    atomic_list_concat([Repo, '/', F], P), catch(read_file_to_codes(P, Cs), _, fail), length(Cs, N), N < 12000,
    c_tokens(Cs, Ts), append(_, [main, '('|_], Ts), !,
    \+ ( member(pp(D), Ts), sub_atom(D, _, _, _, 'include'), sub_atom(D, _, _, _, '"') ),
    ( atom_concat(_, '.c', F) -> L = c ; L = cpp ),
    atom_codes(A, Cs),
    (   sub_atom(A, 0, _, _, '// FLAGS: '), sub_atom(A, B, _, _, '\n'), Len is B - 10, sub_atom(A, 10, Len, _, Fl)
    ->  atomic_list_concat(Fl0, ' ', Fl), exclude(==(''), Fl0, Flags) ; Flags = [] ),
    c_tree(Ts, Ns).

%% a program of the text: what stands between backquotes and has a main.
%% printf is declared where it is used and is not
review_told(Text, L, Ns) :-
    atomic_list_concat(Ps, '`', Text), member(P, Ps), once(sub_atom(P, _, _, _, 'main(')), once(sub_atom(P, _, _, _, '{')),
    once(review_told_one(P, L, Ns)).

review_told_one(P, L, Ns) :-
    atom_codes(P, Cs), c_tokens(Cs, Ts), append(_, [main, '('|_], Ts), memberchk('{', Ts),
    (   ( memberchk('::', Ts) ; memberchk(namespace, Ts) ; memberchk(class, Ts) ; memberchk(template, Ts) ; append(_, [auto, '&'|_], Ts) ; append(_, [int, '&'|_], Ts) ; append(_, [')', '{', return|_], Ts), memberchk(struct, Ts) ; append(_, [int, main, '(', ')'|_], Ts) ) -> L = cpp ; L = c ),
    (   memberchk(printf, Ts), \+ append(_, [int, printf|_], Ts), \+ member(pp(_), Ts)
    ->  ( L == cpp -> D = 'extern "C" int printf(const char *, ...);' ; D = 'int printf(const char *, ...);' ), c_program(D, DNs) ; DNs = [] ),
    c_tree(Ts, Ns0), append(DNs, Ns0, Ns).

%% ---- the variants, dealt out -----------------------------------------------------------
%%
%% A pool is one program under one rule, its variants made and dealt in
%% another order for another seed when its turn first comes. The next
%% variant is the pool's whose key is the least: a program's length over
%% 300 characters, the rule's weight, and one more for each variant it has
%% given. So the small programs give the most, as a small program that
%% goes wrong says the most, and none is left out for long.

%% Key-pool(From, Rule, Lang, Flags, Source)
review_pools(Seeds, Seed, Pools) :-
    findall(K-pool(F, R, L, Fl, make(Ns, Seed)),
            ( member(seed(F, L, Fl, Ns), Seeds), review_size(F, Ns, Z), c_rule(R), ( L == c -> \+ memberchk(R, [bind, alias, space]) ; true ), review_weight(R, We), K is Z + We ), P1),
    findall(K-pool(both(FA, FB), meet, L, Fl, meet(A, B, Seed)),
            ( append(_, [seed(FA, L, Fl, A)|Rest], Seeds), review_size(FA, A, ZA), ZA < 3, findall(seed(FB, B), member(seed(FB, L, Fl, B), Rest), Bs),
              member(D, [1, 2, 5, 11]), nth1(D, Bs, seed(FB, B)), review_size(FB, B, ZB), ZB < 3, review_weight(meet, We), K is ZA + ZB + We ), P2),
    append(P1, P2, P3), keysort(P3, Pools).

review_size(F, Ns, Z) :- c_text(Ns, A), atom_length(A, N), ( F == reported -> Z is N / 600 ; Z is N / 300 ).

review_weight(collide, 0). review_weight(apart, 0.5). review_weight(shadow, 0). review_weight(without, 0). review_weight(bind, 0.2). review_weight(meet, 0.5).
review_weight(another, 0.5). review_weight(hoist, 0.2). review_weight(named, 0.5). review_weight(alias, 0.2). review_weight(retype, 0.7). review_weight(swap, 0.7). review_weight(wrap, 0.7). review_weight(space, 0.7).

review_made(make(Ns, Seed), R, L, Vs) :- findall(W-V, c_form(R, L, Ns, W, V), Vs0), review_deal(Vs0, Seed, Vs).
review_made(meet(A, B, Seed), _, _, Vs) :-
    c_merge(A, B, M), c_names(A, As), c_names(M, Ms), subtract(Ms, As, Bs0), subtract(Bs0, [main_b_], Bs),
    findall(X-Y, ( member(X, As), member(Y, Bs) ), XYs0), review_deal(XYs0, Seed, XYs1), ( length(P, 30), append(P, _, XYs1) -> XYs = P ; XYs = XYs1 ),
    findall(W-V, ( member(X-Y, XYs), c_rename(M, Y, X, V), format(atom(W), 'two programs as one, `~w` of the second named `~w`', [Y, X]) ), Vs), !.
review_made(_, _, _, []).

review_deal([], _, []) :- !.
review_deal(Vs, Seed, Ds) :-
    length(Vs, N), S0 is (N * 5) // 8 + Seed, review_step(S0, N, S),
    findall(K-V, ( nth0(I, Vs, V), K is (I * S + Seed) mod N ), KVs), keysort(KVs, Ks), pairs_values(Ks, Ds).

review_step(S0, N, S) :- ( S0 < 1 -> S1 = 1 ; S1 = S0 ), G is gcd(S1, N), ( G =:= 1 -> S = S1 ; S2 is S1 + 1, review_step(S2, N, S) ).

review_rounds(Pools, End, F0, F) :-
    get_time(T),
    (   ( T >= End ; Pools == [] ) -> F = F0
    ;   nb_getval('$rv', rv(_, _, _, _, J)), Size is J * 32,
        review_take(Pools, Size, Batch, Pools1),
        ( Batch == [] -> F = F0 ; review_run(Batch, F1), append(F0, F1, F2), review_rounds(Pools1, End, F2, F) )
    ).

review_take(Pools, 0, [], Pools) :- !.
review_take([], _, [], []) :- !.
review_take([K-pool(F, R, L, Fl, Src)|Ps], N, Batch, Pools) :-
    (   is_list(Src) -> Vs0 = Src ; review_made(Src, R, L, Vs0) ),
    (   Vs0 = [W-Ns|Vs]
    ->  ( review_new(L, Ns, A) -> Batch = [try(F, R, W, L, Fl, Ns, A)|B1], N1 is N - 1, K1 is K + 1 ; Batch = B1, N1 = N, K1 = K ),
        ( Vs == [] -> Ps1 = Ps ; review_in(Ps, K1, pool(F, R, L, Fl, Vs), Ps1) )
    ;   Batch = B1, N1 = N, Ps1 = Ps ),
    review_take(Ps1, N1, B1, Pools).

review_in([], K, P, [K-P]).
review_in([K0-P0|Ps0], K, P, Ps) :- ( K0 =< K -> Ps = [K0-P0|Ps1], review_in(Ps0, K, P, Ps1) ; Ps = [K-P, K0-P0|Ps0] ).

%% a text not run before
review_new(L, Ns, A) :-
    c_text(Ns, A0), atomic_list_concat([L, ':', A0], H), nb_getval('$rv_seen', S), \+ memberchk(H, S), nb_setval('$rv_seen', [H|S]), A = A0.

%% ---- a batch judged ------------------------------------------------------------------

%% the seeds as they stand: what the reference takes goes on; one of the
%% task's that is not right is a finding of its own
review_first(Seeds, Good, Fs) :-
    findall(try(F, itself, 'as it stands', L, Fl, Ns, A), ( member(seed(F, L, Fl, Ns), Seeds), c_text(Ns, A) ), Ts),
    review_judge(Ts, Js),
    findall(seed(F, L, Fl, Ns), ( member(j(try(F, _, _, L, Fl, Ns, _), C, _, _), Js), \+ memberchk(C, [invalid, unsure]) ), Good),
    review_findings(Js, Fs).

review_run(Ts, Fs) :- review_judge(Ts, Js), review_findings(Js, Fs).

review_findings(Js, Fs) :-
    ( getenv('REVIEW_DEBUG', '1') -> forall(( member(j(try(Fr, _, Wh, _, _, _, _), C0, O0, I0), Js), \+ memberchk(C0, [ok, invalid]) ), format(user_error, '~w ~w ~w ~w: ~w~n', [I0, C0, O0, Fr, Wh])) ; true ),
    findall(f(K, T, C, O, Id), ( member(j(T, C, O, Id), Js), memberchk(C, [wrong, crash, refused, hang]), O \== known, review_kind(C, O, K) ), Fs).

review_kind(_, ok, broken) :- !.
review_kind(refused, _, refused) :- !.
review_kind(_, _, wrong).

%% review_judge(+Tries, -Judged): j(Try, Class, Old, Id). The fast pass
%% takes sixteen programs a call, and what is not right in it is judged
%% alone; the counts are the programs'
review_judge([], []) :- !.
review_judge(Ts, Js) :-
    nb_getval('$rv', rv(W, Repo, Old, target(cc(C, Cxx), ref(RC, RCxx), _), J)),
    nb_getval('$rv_n', N0),
    review_write(Ts, W, N0, N, Its), nb_setval('$rv_n', N),
    absolute_file_name('coding/repo/review_one.sh', One),
    review_fast(Its, Repo, Rs1),
    findall(Id-(Cl/(-)), ( member([IdA, Cl], Rs1), memberchk(Cl, [invalid, ok]), atom_number(IdA, Id) ), Fast0),
    %% a refusal whose message two programs have given already is counted
    review_refused(Rs1, Fast1), append(Fast0, Fast1, Fast),
    findall(Line, ( member(it(Id, try(_, _, _, L, Fl, _, _)), Its), \+ memberchk(Id-_, Fast),
                    ( L == c -> X = c, R = RC, B = C ; X = cpp, R = RCxx, B = Cxx ),
                    ( Old == none -> OldC = '-' ; atomic_list_concat([Old, '/', B], OldC) ),
                    atomic_list_concat(Fl, ' ', FlA),
                    format(atom(Line), 'sh ~w ~w/p ~w ~w ~w ~w/~w ~w ~w', [One, W, Id, X, R, Repo, B, OldC, FlA]) ), Lines2),
    review_lines(Lines2, W, J, Rs2),
    findall(Id-(Cl/Ol), ( member([IdA, Cl, Ol], Rs2), atom_number(IdA, Id) ), Slow),
    append(Fast, Slow, Rs),
    findall(j(T, Cl, Ol, Id), ( member(it(Id, T), Its), memberchk(Id-(Cl/Ol), Rs) ), Js),
    forall(member(j(_, Cl, _, _), Js), review_count(Cl)).

review_refused([], []).
review_refused([R|Rs], Fs) :-
    (   R = [IdA, refused|Ws], atom_number(IdA, Id), atomic_list_concat(Ws, ' ', M), review_plain(M, P),
        nb_getval('$rv_signs', S0), ( select(P-N0, S0, S1) -> true ; N0 = 0, S1 = S0 ), N is N0 + 1, nb_setval('$rv_signs', [P-N|S1]),
        N0 >= 2, nb_getval('$rv_exact', no)
    ->  Fs = [Id-(refused/known)|Fs1] ; Fs = Fs1 ),
    review_refused(Rs, Fs1).

review_group([], []).
review_group([K-I|KIs], [K-[I|Is]|Gs]) :- review_same_key(KIs, K, Is, R), review_group(R, Gs).
review_same_key([K0-I|KIs], K, [I|Is], R) :- K0 == K, !, review_same_key(KIs, K, Is, R).
review_same_key(R, _, [], R).

review_chunk(Ids, C) :- ( length(C0, 16), append(C0, R, Ids), R \== [] -> ( C = C0 ; review_chunk(R, C) ) ; C = Ids ).

%% the commands, J at a time; each line they print, its words
review_lines([], _, _, []) :- !.
review_lines(Cs, W, J, Rs) :-
    atomic_list_concat(Cs, '\n', A0), atom_concat(A0, '\n', A), atom_codes(A, ACs),
    format(atom(F), '~w/batch', [W]), write_file_from_codes(F, ACs),
    review_sh('nice -n 5 xargs -P ~w --process-slot-var=SLOT -d ''\\n'' -n 1 sh -c < ''~w'' 2>/dev/null', [J, F], 1800000, O, _),
    atomic_list_concat(Ls, '\n', O),
    findall(Ws, ( member(L, Ls), L \== '', atomic_list_concat(Ws, ' ', L) ), Rs).

review_write([], _, N, N, []).
review_write([T|Ts], W, N0, N, [it(N0, T)|Is]) :-
    T = try(_, _, _, L, _, _, A), ( L == c -> X = c ; X = cpp ),
    format(atom(F), '~w/p/~w.~w', [W, N0, X]), atom_codes(A, Cs), write_file_from_codes(F, Cs),
    N1 is N0 + 1, review_write(Ts, W, N1, N, Is).

review_count(C) :- nb_getval('$rv_counts', Cs0), ( select(C-N0, Cs0, Cs1) -> true ; N0 = 0, Cs1 = Cs0 ), N is N0 + 1, nb_setval('$rv_counts', [C-N|Cs1]).

%% ---- what is told ---------------------------------------------------------------------

%% what a finding is one of: a refusal its message, names and numbers out;
%% another answer the rule that made it
review_sign(f(K, try(_, R, _, _, _, _, _), C, _, Id), S) :-
    (   C == refused -> review_message(Id, M), review_plain(M, P), S = s(K, P)
    ;   S = s(K, C, R) ).

review_message(Id, M) :-
    nb_getval('$rv', rv(W, _, _, _, _)), format(atom(F), '~w/p/~w.nlog', [W, Id]),
    (   catch(read_file_to_codes(F, Cs), _, fail), atom_codes(A, Cs), atomic_list_concat(Ls, '\n', A),
        member(L, Ls), sub_atom(L, B, _, _, 'error: ') -> B1 is B + 7, sub_atom(L, B1, _, 0, M0), ( atom_length(M0, N), N > 160 -> sub_atom(M0, 0, 160, _, M) ; M = M0 )
    ;   M = 'no message' ).

%% a message with its quoted names and numbers out, up to what a compiler
%% tells of its own inside (`no_member(' and a term)
review_plain(M, P) :-
    atom_codes(M, Cs), review_plain_(Cs, Ps1), ( append(Ps0, [C1, 0'(|_], Ps1), c_word_code(C1) -> append(Ps0, [C1], Ps) ; Ps = Ps1 ), atom_codes(P0, Ps), ( atom_length(P0, N), N > 60 -> sub_atom(P0, 0, 60, _, P) ; P = P0 ).
c_word_code(C) :- ( C >= 0'a, C =< 0'z ; C == 0'_ ), !.

review_plain_([], []).
review_plain_([0''|Cs], [0'?|Ps]) :- append(_, [0''|R], Cs), !, review_plain_(R, Ps).
review_plain_([C|Cs], Ps) :- C >= 0'0, C =< 0'9, !, review_plain_(Cs, Ps).
review_plain_([C|Cs], [C|Ps]) :- review_plain_(Cs, Ps).

%% the ones worth making small: the broken first, then the wrong, the
%% task's own before all; two of a sign, the shortest programs
review_pick(Fs, Most, Ps) :-
    findall(k(R, S, L)-F, ( member(F, Fs), F = f(K, T, _, _, _), T = try(_, Rule, _, _, _, _, A), review_rank(K, Rule, R), review_sign(F, S), atom_length(A, L) ), KFs0),
    msort(KFs0, KFs), review_two(KFs, [], Ps0),
    M2 is Most * 2, ( length(P, M2), append(P, [_|_], Ps0) -> Ps = P ; Ps = Ps0 ).

review_rank(_, itself, 0) :- !.
review_rank(broken, _, 1).
review_rank(wrong, _, 2).
review_rank(refused, _, 3).

review_two([], _, []).
review_two([k(_, S, _)-F|KFs], Seen, Ps) :-
    findall(x, member(S, Seen), Xs), length(Xs, N), F = f(K, _, _, _, _), ( K == refused -> Max = 1 ; Max = 2 ),
    ( N >= Max -> Ps = Ps1 ; Ps = [F|Ps1] ), review_two(KFs, [S|Seen], Ps1).

%% ---- made small --------------------------------------------------------------------------

review_small([], _, []).
review_small([F0|Fs0], End, [F|Fs]) :-
    get_time(T), length([F0|Fs0], N), Share is T + max(6, (End - T) / N),
    review_smaller(F0, Share, F), review_small(Fs0, End, Fs).

%% the way down is made on the fast pass, a program's every smaller form a
%% call or two; the smallest is judged as any finding is, and where that
%% does not hold it, the program is told as it was
review_smaller(F0, End, F) :-
    F0 = f(K, T0, C, _, Id0),
    ( C == refused -> review_message(Id0, M0), review_plain(M0, P0) ; P0 = none ),
    review_down(T0, K, C, P0, End, T1),
    (   T1 \== T0, review_judge([T1], [j(_, C1, O1, Id1)]), review_same(C, C1), review_kind(C1, O1, K)
    ->  F = f(K, T1, C1, O1, Id1) ; F = F0 ).

review_down(T0, K, C, P0, End, T) :-
    get_time(Now),
    (   Now >= End -> T = T0
    ;   T0 = try(Fr, R, What, L, Fl, Ns, A), atom_length(A, Len0),
        findall(Len-try(Fr, R, What, L, Fl, N1, A1), ( c_smaller(Ns, N1), c_text(N1, A1), atom_length(A1, Len), Len < Len0 ), LTs0),
        keysort(LTs0, LTs), pairs_values(LTs, Ts0), review_distinct(Ts0, [], Ts),
        ( review_smaller_of(Ts, K, C, P0, End, T1) -> review_down(T1, K, C, P0, End, T) ; T = T0 )
    ).

review_distinct([], _, []).
review_distinct([T|Ts], Seen, Ds) :- T = try(_, _, _, _, _, _, A), ( memberchk(A, Seen) -> Ds = Ds1 ; Ds = [T|Ds1] ), review_distinct(Ts, [A|Seen], Ds1).

%% the shortest that is the same finding still, a batch at a time
review_smaller_of(Ts, K, C, P0, End, T) :-
    Ts \== [], get_time(Now), Now < End,
    nb_getval('$rv', rv(_, _, _, _, J)), Size is J * 16,
    ( length(B, Size), append(B, R, Ts) -> true ; B = Ts, R = [] ),
    review_quick(B, K, Js),
    (   member(q(T, C1, P1), Js), review_same(C, C1), ( C == refused -> P1 == P0 ; true ) -> true
    ;   review_smaller_of(R, K, C, P0, End, T) ).

%% the fast pass alone: q(Try, Class, Message) of each that is not right --
%% and, where the finding is that the old tree is, right there
review_quick(Ts, K, Qs) :-
    nb_getval('$rv', rv(W, Repo, Old, _, _)), nb_getval('$rv_n', N0),
    review_write(Ts, W, N0, N, Its), nb_setval('$rv_n', N),
    review_fast(Its, Repo, Rs1),
    findall(it(Id, T), ( member([IdA, V|_], Rs1), memberchk(V, [suspect, refused]), atom_number(IdA, Id), memberchk(it(Id, T), Its) ), Bad),
    (   K == broken, Bad \== [] -> review_fast(Bad, Old, Rs2), findall(Id, ( member([IdA, ok], Rs2), atom_number(IdA, Id) ), Rights) ; findall(Id, member(it(Id, _), Bad), Rights) ),
    findall(q(T, C, P), ( member(it(Id, T), Its), memberchk(Id, Rights), atom_number(IdA, Id), member([IdA, V|Ws], Rs1),
                          ( V == refused -> C = refused, atomic_list_concat(Ws, ' ', M), review_plain(M, P) ; C = wrong, P = none ) ), Qs).

review_fast(Its, Tree, Rs) :-
    nb_getval('$rv', rv(W, _, _, target(cc(C, Cxx), ref(RC, RCxx), _), J)),
    absolute_file_name('coding/repo/review_batch.sh', Many),
    findall(k(L, Fl)-Id, member(it(Id, try(_, _, _, L, Fl, _, _)), Its), KIs), keysort(KIs, KS), review_group(KS, Gs),
    findall(Line, ( member(k(L, Fl)-Ids, Gs), ( L == c -> X = c, R = RC, B = C ; X = cpp, R = RCxx, B = Cxx ),
                    atomic_list_concat(Fl, ' ', FlA), review_chunk(Ids, Chunk), atomic_list_concat(Chunk, ' ', IdsA),
                    format(atom(Line), 'sh ~w ~w/p ~w ~w ~w/~w ~w -- ~w', [Many, W, X, R, Tree, B, FlA, IdsA]) ), Lines),
    review_lines(Lines, W, J, Rs).

review_same(C, C) :- !.
review_same(wrong, crash).
review_same(crash, wrong).

%% two that are one program but for its names are told once
review_unlike(Fs, Us) :- review_unlike(Fs, [], Us).
review_unlike([], _, []).
review_unlike([F|Fs], Seen, Us) :-
    F = f(K, try(_, _, _, _, _, Ns, _), _, _, _), c_shape(Ns, Sh),
    ( memberchk(K-Sh, Seen) -> Us = Us1 ; Us = [F|Us1] ), review_unlike(Fs, [K-Sh|Seen], Us1).

review_order(Fs, Os) :- findall(R-F, ( member(F, Fs), F = f(K, try(_, Rule, _, _, _, _, _), _, _, _), review_rank(K, Rule, R) ), KFs), keysort(KFs, Ks), pairs_values(Ks, Os).

%% ---- the quick gates ------------------------------------------------------------------------

%% gate(Script, Verdict, Seconds, Lines): each test/NAME.sh the
%% instructions name, two minutes each; one that takes longer is not run
%% to its end, and said so
review_gates(Repo, W, Gates) :-
    review_gates_named(Repo, Gs),
    findall(R, ( member(G, Gs), review_gate_run(Repo, W, G, R) ), Gates).

%% of the scripts that the instructions name the gates: one that says a
%% verdict, and that is no chain, a script that runs three of the others
%% or more. A chain is its owner's to run, and its parts are here
review_gates_named(Repo, Gs) :-
    findall(G, review_gate(Repo, G), Gs0), sort(Gs0, All),
    findall(G, ( member(G, All), review_code_lines(Repo, G, Ls), review_verdict_said(Ls), findall(H, ( member(H, All), H \== G, review_calls(Ls, H) ), Hs), length(Hs, N), N < 3 ), Gs).
review_code_lines(Repo, G, Ls) :- atomic_list_concat([Repo, '/', G], P), read_file_to_codes(P, Cs), atom_codes(A, Cs), atomic_list_concat(Ls0, '\n', A), findall(L, ( member(L, Ls0), atomic_list_concat(Ws, ' ', L), once(( member(W, Ws), W \== '' )), \+ sub_atom(W, 0, _, _, '#') ), Ls).
review_verdict_said(Ls) :- member(L, Ls), ( sub_atom(L, _, _, _, 'echo') ; sub_atom(L, _, _, _, 'printf') ; sub_atom(L, _, _, _, 'print') ), member(V, ['GREEN', 'RED', 'PASS', 'FAIL', ' passed']), sub_atom(L, _, _, _, V), !.
review_calls(Ls, H) :- file_base_name(H, B), member(L, Ls), sub_atom(L, I, _, _, B), sub_atom(L, 0, I, _, X), sub_atom(X, J, 3, _, 'sh '), K is J + 3, sub_atom(X, K, _, 0, Y), \+ sub_atom(Y, _, _, _, ' '), !.

review_gate(Repo, G) :-
    member(I, ['CLAUDE.md', 'AGENTS.md']), atomic_list_concat([Repo, '/', I], P), exists_file(P),
    read_file_to_codes(P, Cs), atom_codes(A, Cs),
    sub_atom(A, B, _, After, 'test/'), Len is 5 + min(After, 60), sub_atom(A, B, Len, _, X), atom_codes(X, XCs), review_script(XCs, SCs), atom_codes(G, SCs),
    atom_concat(_, '.sh', G), review_file(Repo, G).

review_script([C|Cs], [C|S]) :- ( C >= 0'a, C =< 0'z ; C >= 0'A, C =< 0'Z ; C >= 0'0, C =< 0'9 ; memberchk(C, [0'_, 0'-, 0'/, 0'.]) ), !, review_script(Cs, S).
review_script(_, []).

review_gate_run(Repo, W, G, gate(G, V, S, Ls)) :-
    review_long(Repo, G, Long), Long \== true,
    get_time(T0), file_base_name(G, B),
    review_sh('mkdir -p ''~w/gate/~w'' && cd ''~w'' && HOME=''~w/gate/~w'' timeout 120 sh ~w > ''~w/gate/~w.log'' 2>&1 < /dev/null', [W, B, Repo, W, B, G, W, B], 180000, _, E),
    get_time(T1), S is round(T1 - T0),
    ( E =:= 0 -> V = green ; E =:= 124 -> V = long ; V = red ),
    (   V == red
    ->  review_sh('grep -a -A2 -E ''^(FAIL|RED|.*error)'' ''~w/gate/~w.log'' | head -12 | cut -c1-400', [W, B], 10000, O, _), atomic_list_concat(Ls0, '\n', O), exclude(==(''), Ls0, Ls)
    ;   Ls = [] ).

%% a gate known to take longer (times.pl's file): not begun
review_long(Repo, G, L) :-
    file_base_name(G, B), atom_concat('sh:', B, K),
    (   catch(( current_predicate(ep_time_load/0), ep_time_load, ep_time_longest(Repo, [K], S, _), S > 110 ), _, fail) -> L = true ; L = false ).

%% ---- the report as a text ----------------------------------------------------------------------

review_text(review(Counts, Gates, Findings), Text) :-
    ( memberchk(programs-NP, Counts) -> true ; NP = 0 ),
    findall(N, ( member(C-N, Counts), memberchk(C, [ok, wrong, crash, refused, hang]) ), Ns), sum_list(Ns, Valid),
    ( memberchk(ok-NOk, Counts) -> true ; NOk = 0 ),
    format(atom(H), 'THE REVIEW: ~w programs of the task and the change, ~w forms of them and beside them that the reference takes, ~w right.~n', [NP, Valid, NOk]),
    findall(T, ( member(gate(G, V, S, Ls), Gates), V \== long, ( V == red -> atomic_list_concat(Ls, '\n    ', L), format(atom(T), 'RED: `sh ~w` (~w s)~n    ~w~n', [G, S, L]) ; format(atom(T), 'green: `sh ~w` (~w s)~n', [G, S]) ) ), GTs),
    ( Findings == [] -> FT = ['No finding.\n'] ; findall(T, ( nth1(I, Findings, F), review_said(I, F, T) ), FT) ),
    append([[H], GTs, FT], All), atomic_list_concat(All, Text).

review_said(I, f(K, try(From, R, What, L, Fl, _, A), C, O, Id), T) :-
    nb_getval('$rv', rv(W, _, _, _, _)),
    review_output(W, Id, want, Want),
    (   C == refused -> review_message(Id, M), format(atom(Got), 'refused: ~w', [M])
    ;   C == hang -> Got = 'the compiler does not end'
    ;   review_output(W, Id, ngot, Got0), format(atom(Got), 'prints ~w', [Got0]) ),
    ( K == broken -> KT = 'BROKEN BY THE CHANGE (the tree it began at is right)' ; K == wrong -> KT = 'WRONG WITH NO WORD' ; KT = 'REFUSED' ),
    ( K \== broken, O \== '-' -> ( O == C -> OT = ', before the change too' ; format(atom(OT), ', ~w before the change', [O]) ) ; OT = '' ),
    ( R == itself -> ( From == reported -> FT = 'the task''s own program' ; format(atom(FT), '~w as it stands', [From]) )
    ; From = both(FA, FB) -> format(atom(FT), '~w and ~w: ~w', [FA, FB, What]) ; format(atom(FT), '~w: ~w', [From, What]) ),
    ( L == c -> LT = 'C' ; LT = 'C++' ), ( Fl == [] -> FlT = '' ; atomic_list_concat(Fl, ' ', F1), format(atom(FlT), ' ~w', [F1]) ),
    format(atom(T), '~n~w. ~w~w (~w~w; from ~w)~n~w   the reference prints ~w~n   yours ~w~n', [I, KT, OT, LT, FlT, FT, A, Want, Got]).

review_output(W, Id, X, O) :-
    format(atom(F), '~w/p/~w.~w', [W, Id, X]),
    (   catch(read_file_to_codes(F, Cs), _, fail) -> atom_codes(A, Cs), atomic_list_concat(Ls, '\n', A), exclude(==(''), Ls, L1),
        ( append(L2, ['exit 0'], L1), L2 \== [] -> true ; L2 = L1 ), atomic_list_concat(L2, ' | ', O0), ( atom_length(O0, N), N > 200 -> sub_atom(O0, 0, 200, _, O) ; O = O0 )
    ;   O = '?' ).

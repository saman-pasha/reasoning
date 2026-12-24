%% coding/repo/pick.pl -- THE LOOP SELECTS ITS OWN TASK (2.105.0).
%%
%% Nobody says here what to do. A repository has a list of what is open
%% (todo.pl reads it and runs its pieces of code). The loop finds out by
%% experiment which of it it can do, takes the task that gives the most,
%% and says of all the others why not. No model is asked.
%%
%%   the means     each rule of same_rules.pl, at its widest, over each open
%%                 program: the text that it makes must be the same program
%%                 for the reference, and right for the repository's
%%                 compiler. A program for which no rule alone does it is
%%                 asked about with all of them, one after the other
%%   wider means   where no rule has a place: a rule without one of its
%%                 tests (same_learn.pl). The programs that the test had
%%                 kept out are asked about by the reference; where some are
%%                 other programs then, a test is looked for that keeps
%%                 these out and leaves the open program in. What is left of
%%                 such a rule is asked about again, by programs that it has
%%                 not seen, and one that is wrong there is none
%%   the reasons   of the rest: a form of c_same.pl that the reference says
%%                 is the same program, and that is right there, names a
%%                 rule that the data lacks. Where none is, no other
%%                 writing of the program helps that the loop knows, and the
%%                 change is one of a clause of the compiler's own
%%   the choice    all the programs that one change can make right: the rules
%%                 go into one file and are proved together, and a proof
%%                 takes as long for one of them as for ten. The rules are
%%                 few: none of them can be left out
%%
%%   pick(+Repo, +Opts, -Picked)
%%       Opts      work(Dir)   an empty directory      jobs(J) (2)      wider(yes|no) (yes)
%%                 leave([Lang-Text, ...]) ([])        open programs that are not to be asked about
%%       Picked    picked(Task, Left)
%%                 Task     task(Items, Programs, Rules), or none: Programs [p(Id, Lang, Flags, Text), ...]
%%                 Left     [left(Item, Program, Why), ...]       Why form(Names), clause, or tried (one of leave)
%%   pick_say(+Picked)
%%   pick_do(+Repo, +Opts, -Done)     the task selected, mended (mend.pl) and made a step (mend_step.pl)
%%       Opts      and those of mend/4, and of mend_step/4: commit(Do), gates(Gs), review(Secs)
%%       Done      done(Picked, Mended, Step), Step as mend_step/4 has it; nothing(Picked) where no task can be done;
%%                 no_change(Picked) or no_step(Picked, Mended) where it was not, stopped(Error) where the round ended by an error
%%   pick_rounds(+Repo, +Opts, +N, -Dones)     task after task, N at most: each round reads the list that the last one's step has
%%                 left, until there is no task that the loop can do; the directories are Dir/1, Dir/2 and so on. A program that
%%                 a round's change does not make right is left out of the next
%%   pick_files(+Dir, +Programs)      each as a file Dir/task_ID.c or .cpp, its name on standard output

:- use_module('coding/repo/todo.pl').
:- use_module('coding/repo/mend.pl').
:- use_module('coding/repo/mend_step.pl').
:- use_module('coding/repo/same_write.pl').
:- use_module('coding/repo/same_prove.pl').
:- use_module('coding/repo/same_watch.pl').
:- use_module('coding/repo/same_learn.pl').

pick(Repo0, Opts, picked(Task, Left)) :-
    absolute_file_name(Repo0, Repo), mend_opt(work('.'), Opts, work(W0)), absolute_file_name(W0, W), mend_opt(jobs(2), Opts, jobs(J)), mend_opt(wider(yes), Opts, wider(Wd)), mend_opt(leave([]), Opts, leave(Lv)),
    mend_unknown, nb_setval('$md_class', first), nb_setval('$md_all', none), nb_setval('$md_langs', [c, cpp]), nb_setval('$md_wider', []), nb_setval('$pk_small', none), sw_fresh,
    todo_state(Repo, [work(W), jobs(J)], Sts), todo_say(Sts), findall(o(It, P, V), ( member(state(It, open, Qs), Sts), member(q(P, V), Qs) ), Os0), pick_once(Os0, [], Os9), length(Os9, NO), mend_say('~w open programs', [NO]),
    findall(O, ( member(O, Os9), O = o(_, p(_, L, _, A), _), \+ memberchk(L-A, Lv) ), Os), findall(left(It, P, tried), ( member(o(It, P, _), Os9), P = p(_, L, _, A), memberchk(L-A, Lv) ), Left0), ( Left0 == [] -> true ; length(Left0, NL0), mend_say('~w of them are left out: the rounds before this one could not make them right', [NL0]) ),
    mend_names(all, Ns), findall(N:K, ( member(N, Ns), sw_wide(N, K) ), Rs), sp_ready(Rs), pick_means(Repo, Os, Rs, Fits0), findall(Id, member(fit(Id, _), Fits0), Is0), sort(Is0, Is), length(Is, NF), mend_say('for ~w of them a rule, or some together, makes a text that is the same program and that the compiler has right', [NF]),
    findall(O, ( member(O, Os), O = o(_, p(Id, _, _, _), _), \+ memberchk(Id, Is) ), Os1), ( Wd == yes -> pick_wider(Repo, Os1, Ns, Fits1) ; Fits1 = [] ), append(Fits0, Fits1, Fits),
    findall(P, ( member(o(_, P, _), Os1), P = p(Id, _, _, _), \+ member(fit(Id, _), Fits1) ), Ps), mend_left(Ps, Repo, Hs), findall(left(It, P, Why), ( member(P, Ps), P = p(Id, _, _, _), member(o(It, p(Id, _, _, _), _), Os), memberchk(h(Id, Fs), Hs), ( Fs == [] -> Why = clause ; Why = form(Fs) ) ), Left1), append(Left1, Left0, Left),
    pick_task(Os, Fits, Task).
%% a program that two items have is the first one's
pick_once([], _, []).
pick_once([o(It, p(Id, L, Fl, A), V)|Os], Seen, R) :- ( memberchk(L-A, Seen) -> R = R1 ; R = [o(It, p(Id, L, Fl, A), V)|R1] ), pick_once(Os, [L-A|Seen], R1).

%% ---- the means --------------------------------------------------------------------------------------------------

%% fit(Id, Rules): one for each rule that does it alone; for a program that needs several, the rules that have a place, one
%% after the other, less each without which the text stays right
pick_means(Repo, Os, Rs, Fits) :-
    findall(t(Id-[R], L, Fl, A0, A1), ( member(o(_, p(Id, L, Fl, A), _), Os), sp_words(A, Pre, Ws), member(R, Rs), sp_lang(R, L), sp_pass(R, L, Ws, Vs), Vs \== Ws, sp_text(Pre, Ws, A0), sp_text(Pre, Vs, A1) ), Ts1), pick_right(Repo, Ts1, G1),
    findall(t(Id-Us, L, Fl, A0, A1), ( member(o(_, p(Id, L, Fl, A), _), Os), \+ member(Id-_, G1), sp_words(A, Pre, Ws), pick_after(Rs, L, Ws, W1, U1), pick_after(Rs, L, W1, _, U2), append(U1, U2, U3), sort(U3, Us0), Us0 = [_|_], findall(R, ( member(R, Rs), memberchk(R, Us0) ), Us), sp_pass_all(Us, L, Ws, W3), W3 \== Ws, sp_text(Pre, Ws, A0), sp_text(Pre, W3, A1) ), Ts2), pick_right(Repo, Ts2, G2), pick_fewer(Repo, Os, G2, G3),
    append(G1, G3, Gs), findall(fit(Id, Us), member(Id-Us, Gs), Fits0), pick_named(Fits0, Fits).
pick_fewer(Repo, Os, Gs0, Gs) :-
    findall(t(k(Id, Us, Vs), L, Fl, A0, A1), ( member(Id-Us, Gs0), Us = [_, _|_], once(( member(o(_, P, _), Os), P = p(Id, L, Fl, A) )), sp_words(A, Pre, Ws), member(R, Us), findall(V, ( member(V, Us), V \== R ), Vs), sp_pass_all(Vs, L, Ws, W2), W2 \== Ws, sp_text(Pre, Ws, A0), sp_text(Pre, W2, A1) ), Ts), pick_right(Repo, Ts, Ks),
    ( Ks == [] -> Gs = Gs0 ; findall(G, ( member(Id-Us, Gs0), ( memberchk(k(Id, Us, Vs), Ks) -> G = Id-Vs ; G = Id-Us ) ), Gs1), pick_fewer(Repo, Os, Gs1, Gs) ).
pick_after([], _, Ws, Ws, []).
pick_after([R|Rs], L, Ws0, Ws, Us) :- ( sp_lang(R, L), sp_pass(R, L, Ws0, Ws1), Ws1 \== Ws0 -> Us = [R|Us1] ; Ws1 = Ws0, Us = Us1 ), pick_after(Rs, L, Ws1, Ws, Us1).
pick_named([], []).
pick_named([fit(Id, Us)|Fs], [fit(Id, Ns)|Gs]) :- findall(N, member(N:_, Us), Ns), pick_named(Fs, Gs).
%% of these texts, t(Key, Lang, Flags, Before, After), the keys of those that are the same program for the reference and right for
%% the repository's compiler
pick_right(_, [], []) :- !.
pick_right(Repo, Ts, Ks) :-
    nb_getval('$md', md(W, _, target(_, ref(C, Cxx), _), J)), mend_new(W, 'fit', D), findall(x(L, Fl, D, A0, A1), member(t(_, L, Fl, A0, A1), Ts), Xs), same_texts(Xs, [work(D), jobs(J), ref(C, Cxx)], Vs), findall(p(I, L, Fl, A1), ( nth1(I, Ts, t(_, L, Fl, _, A1)), memberchk(I-same, Vs) ), Ps),
    mend_judge_alone(Repo, Ps, Js), findall(K, ( member(I-ok, Js), nth1(I, Ts, t(K, _, _, _, _)) ), Ks).

%% ---- wider means --------------------------------------------------------------------------------------------------

%% each rule without one of its tests, over the programs that no rule has a place in
pick_wider(_, [], _, []) :- !.
pick_wider(Repo, Os, Ns, Fits) :-
    sw_data(Data), sl_variants(Ns, Vs), length(Vs, NV), findall(P, member(o(_, P, _), Os), Ps),
    findall(t(Id-v(V, N, C), L, Fl, A0, A1), ( member(v(V, N, C), Vs), member(p(Id, L, Fl, A), Ps), sp_words(A, Pre, Ws), sl_pass(V, L, Ws, Us), Us \== Ws, sp_text(Pre, Ws, A0), sp_text(Pre, Us, A1) ), Ts), pick_right(Repo, Ts, Gs),
    findall(V-N, member(_-v(V, N, _), Gs), Cs0), sort(Cs0, Cs1), findall(V-N-C, ( member(V-N, Cs1), once(member(v(V, _, C), Vs)) ), Cs), length(Cs, NC), mend_say('~w rules without one of their tests: ~w of them make a right text of one of the others', [NV, NC]),
    findall(fit(Id, [N1]), ( member(V-N-C, Cs), findall(P, ( member(Id0-v(V0, _, _), Gs), V0 == V, member(P, Ps), P = p(Id0, _, _, _) ), Keep), pick_sound(Repo, V, N, C, Keep, N1, Ids), member(Id, Ids) ), Fits),
    %% of the rules made here only those that stood stay among the data
    findall(N1, member(fit(_, [N1]), Fits), Ns1), sw_data(Data1), findall(T, ( member(T, Data1), T = t(same(N1, _, _, _, _, _, _), _), memberchk(N1, Ns1) ), New), append(Data, New, Data2), nb_setval('$sw_data', Data2).
%% The rule without the test is asked about by the reference over the programs of which it makes another text than the rule with it.
%% Those that become other programs are kept from it by a test of the library, three times at most, each time over other
%% programs. A rule that was given a test writes its programs anew: those that are right by it still are what it is for. The
%% reference must have said of ten texts at least that they are the same: what it was never asked is no proof
pick_sound(Repo, V, N, C, Keep, N1, Ids) :-
    sw_wide(N, K), sp_ready([N:K]), pick_sound(V, N:K, Keep, [], 3, [], W, As, 0, Same), ( Same >= 10 -> true ; mend_say('~w without one of its tests: the reference could be asked about ~w texts alone', [N, Same]), fail ),
    (   As == [] -> findall(Id, member(p(Id, _, _, _), Keep), Ids)
    ;   findall(t(Id, L, Fl, A0, A1), ( member(p(Id, L, Fl, A), Keep), sp_words(A, Pre, Ws), sl_pass(W, L, Ws, Us), Us \== Ws, sp_text(Pre, Ws, A0), sp_text(Pre, Us, A1) ), Ts), pick_right(Repo, Ts, Ids), Ids \== [] ),
    sl_named(W, N, N1), length(Ids, NK), ( C = (\+ [G]) -> functor(G, F, A), X = 'its test for no' ; functor(C, F, A), X = 'its test' ), nb_getval('$md_wider', F0), nb_setval('$md_wider', [N1-w(N, F/A, As)|F0]), ( As == [] -> B = '' ; format(atom(B), ', with ~w instead', [As]) ), mend_say('~w: ~w without ~w ~w/~w~w, for ~w of them', [N1, N, X, F, A, B, NK]).
pick_sound(V, R, Keep, Not0, Left, As0, W, As, S0, S) :-
    pick_wrong(V, R, Keep, Bad, S1), S2 is S0 + S1,
    (   Bad == [] -> W = V, As = As0, S = S2
    ;   Left > 0, findall(P, ( member(P, Not0), \+ memberchk(P, Bad) ), Old), append(Bad, Old, Not1), mend_spread(24, Not1, Not), sl_stronger(V, Keep, Not, 3, V1, A1), L1 is Left - 1, append(As0, A1, As1), pick_sound(V1, R, Keep, Not1, L1, As1, W, As, S2, S) ).
%% programs that V makes another one of, and how many texts it makes that are the same: those that were found against a rule once, forms beside those that it is for, these with
%% each piece that asks about a name, and the repository's own small ones; and texts that are no program, each of those that it
%% is for with one word taken out, that V makes one of
pick_wrong(V, R, Keep, Bad, Same) :-
    nb_getval('$md', md(W, Repo, target(_, ref(C, Cxx), _), J)), mend_new(W, 'wide', D), sp_ready([V:1]),
    findall(p(Id-I, L, Fl, D, T), ( member(p(Id, L, Fl, A), Keep), mend_beside_forms(A, L, Xs), nth1(I, Xs, T) ), Ps1), pick_small(Repo, Ps2), findall(p(Id, L, Fl, D, A), member(p(Id, L, Fl, A), Keep), Ps3), same_cases(Cs), findall(p(Id, L, Fl, D, A), member(p(Id, L, Fl, A), Cs), Ps6), append([Ps3, Ps6, Ps1, Ps2], Ps4),
    findall(P, ( member(P, Ps4), P = p(_, L, _, _, A), sp_words(A, _, Ws), sl_pass(V, L, Ws, Us), Us \== Ws, \+ ( sp_lang(R, L), sp_pass(R, L, Ws, Rs), Rs == Us ) ), Ps5), mend_spread(160, Ps5, Ps),
    same_prove([V:1], Ps, [work(D), jobs(J), ref(C, Cxx)], [proof(_, Sa1, _, B1)]), findall(p(Id, L, Fl, A), ( member(bad(I0, _, _), B1), ( I0 = Id-seen -> true ; Id = I0 ), once(member(p(Id, L, Fl, _, A), Ps)) ), Q1),
    format(atom(D2), '~w/w', [D]), ( length(Pw, 12), append(Pw, _, Ps) -> true ; Pw = Ps ), sa_prove([V:1], Pw, [work(D2), jobs(J), ref(C, Cxx), programs(12)], [proof(_, Sa2, _, B2)]), findall(p(Id, L, Fl, A), member(bad(Id, _, b(L, Fl, A, _)), B2), Q2), Same is Sa1 + Sa2,
    mend_broken(Keep, [V:1], Xs), findall(p(Id, L, Fl, D, A), member(p(Id, L, Fl, A), Xs), Ps7), format(atom(D3), '~w/x', [D]), ( Ps7 == [] -> B3 = [] ; same_prove([V:1], Ps7, [work(D3), jobs(J), ref(C, Cxx), most(120)], [proof(_, _, _, B3)]) ),
    findall(p(Id, L, Fl, A), ( member(bad(I3, _, _), B3), ( I3 = Id-seen -> true ; Id = I3 ), once(member(p(Id, L, Fl, _, A), Ps7)) ), Q3), append([Q1, Q2, Q3], Bad).
%% the repository's programs of a few lines that read no header, once
pick_small(_, Ps) :- nb_current('$pk_small', Ps), Ps \== none, !.
pick_small(Repo, Ps) :-
    review_sh('cd ''~w'' && git ls-files ''*.c'' ''*.cpp'' | xargs wc -c | awk ''$2 != "total" && $1 < 900 { print $2 }'' | xargs grep -L ''#'' | xargs grep -l ''main *(''', [Repo], 60000, O, _), atomic_list_concat(Fs, '\n', O),
    findall(p(F, L, Fl, Dir, A), ( member(F, Fs), F \== '', atomic_list_concat([Repo, '/', F], Q), catch(read_file_to_codes(Q, Cs), _, fail), atom_codes(A, Cs), ( atom_concat(FB, '.c', F) -> L = c ; atom_concat(FB, '.cpp', F), L = cpp ), mend_flags(Repo, FB, A, Fl), mend_dir(Q, Dir) ), Ps), nb_setval('$pk_small', Ps).

%% ---- the choice ------------------------------------------------------------------------------------------------------

pick_task(Os, Fits, Task) :-
    findall(Id, ( member(o(_, p(Id, _, _, _), _), Os), once(member(fit(Id, _), Fits)) ), Ids), ( Ids == [] -> Task = none ; pick_rules(Ids, Fits, [], Rs0), pick_needed(Rs0, Rs0, Ids, Fits, Rs), findall(P, ( member(o(_, P, _), Os), P = p(Id, _, _, _), memberchk(Id, Ids) ), Ps), findall(It, ( member(o(It, p(Id, _, _, _), _), Os), memberchk(Id, Ids) ), Its0), pick_uniq(Its0, [], Its), Task = task(Its, Ps, Rs) ).
%% each time the set of rules that makes the most of the others right, with the fewest rules more
pick_rules([], _, Rs, Rs) :- !.
pick_rules(Ids, Fits, Rs0, Rs) :-
    findall(Us, ( member(Id, Ids), member(fit(Id, Us), Fits) ), Uss0), sort(Uss0, Uss),
    findall(k(M, X, Us), ( member(Us, Uss), append(Rs0, Us, R0), sort(R0, R1), findall(Id, ( member(Id, Ids), member(fit(Id, Vs), Fits), \+ ( member(V, Vs), \+ memberchk(V, R1) ) ), Got0), sort(Got0, Got), length(Got, N), M is -N, length(R1, X) ), Ks), msort(Ks, [k(_, _, Best)|_]),
    append(Rs0, Best, R2), pick_uniq(R2, [], R3), findall(Id, ( member(Id, Ids), \+ ( member(fit(Id, Vs), Fits), \+ ( member(V, Vs), \+ memberchk(V, R3) ) ) ), Ids1), pick_rules(Ids1, Fits, R3, Rs).
%% less each rule without which all of them have one that is there still
pick_needed([], Rs, _, _, Rs).
pick_needed([R|Todo], Rs0, Ids, Fits, Rs) :- findall(Q, ( member(Q, Rs0), Q \== R ), Qs), ( \+ ( member(Id, Ids), \+ ( member(fit(Id, Us), Fits), \+ ( member(U, Us), \+ memberchk(U, Qs) ) ) ) -> Rs1 = Qs ; Rs1 = Rs0 ), pick_needed(Todo, Rs1, Ids, Fits, Rs).
pick_uniq([], _, []).
pick_uniq([X|Xs], Seen, R) :- ( memberchk(X, Seen) -> R = R1 ; R = [X|R1] ), pick_uniq(Xs, [X|Seen], R1).

pick_say(picked(Task, Left)) :-
    ( Task = task(Its, Ps, Rs) -> length(Its, NI), length(Ps, N), mend_say('THE TASK: ~w open programs of ~w items, by the rules ~w', [N, NI, Rs]), forall(member(It, Its), ( pick_item(It, IA), mend_say('   ~w', [IA]) )) ; mend_say('no open program is one that the loop can do', []) ),
    forall(member(left(It2, p(_, _, _, A), Why), Left), ( pick_item(It2, IA2), pick_line(A, AL), ( Why == clause -> W = 'in no form of its meaning that the loop writes: a clause of the compiler''s own must change' ; Why == tried -> W = 'its rules did not stand the proof of a round before this one' ; Why = form(Fs), format(atom(W), 'right in the form of ~w, for which the rules have no exact condition', [Fs]) ), mend_say('left: ~w: `~w`: ~w', [IA2, AL, W]) )).
pick_item(item(F, L, _, T, _), A) :- format(atom(A), '~w:~w ~w', [F, L, T]).
%% a program in one line, without the library's functions that it declares
pick_line(A, B) :- atomic_list_concat(Ls0, '\n', A), findall(L, ( member(L, Ls0), \+ sub_atom(L, 0, _, _, 'extern "C" int printf('), \+ sub_atom(L, 0, _, _, 'int printf(') ), Ls), atomic_list_concat(Ls, ' ', A1), ( sub_atom(A1, 0, 90, _, B0) -> atom_concat(B0, '...', B) ; B = A1 ).

%% ---- the task done -------------------------------------------------------------------------------------------------------

pick_rounds(Repo, Opts, N, Ds) :- pick_rounds(Repo, Opts, 1, N, [], Ds).
pick_rounds(Repo, Opts, I, N, Lv, [D|Ds]) :-
    mend_opt(work('.'), Opts, work(W)), findall(O, ( member(O, Opts), O \= work(_), O \= leave(_) ), Rest), format(atom(Wk), '~w/~w', [W, I]), ( N > 1 -> mend_say('ROUND ~w', [I]) ; true ),
    ( catch(pick_do(Repo, [work(Wk), leave(Lv)|Rest], D0), E, D0 = stopped(E)) -> D = D0 ; D = stopped(failed) ), ( D = stopped(E1) -> mend_say('the round stops: ~q', [E1]) ; true ),
    (   D = done(picked(task(_, Ps, _), _), mended(_, Ids, _, _, _, _), _), I < N, \+ memberchk(commit(false), Opts)
    ->  findall(L-A, ( member(p(Id, L, _, A), Ps), \+ memberchk(Id, Ids) ), Lv1), append(Lv, Lv1, Lv2), I1 is I + 1, pick_rounds(Repo, Opts, I1, N, Lv2, Ds) ; Ds = [] ).

pick_do(Repo0, Opts, Done) :-
    absolute_file_name(Repo0, Repo), mend_opt(work('.'), Opts, work(W0)), absolute_file_name(W0, W), format(atom(Wp), '~w/pick', [W]), format(atom(Wm), '~w/mend', [W]), review_sh('mkdir -p ''~w'' ''~w''', [Wp, Wm], 5000, _, 0),
    findall(O, ( member(O, Opts), O \= work(_) ), Rest), pick(Repo, [work(Wp)|Rest], Picked), pick_say(Picked), Picked = picked(Task, _), ( Task = task(_, Ps0, _) -> pick_files(W, Ps0) ; true ),
    (   Task == none -> Done = nothing(Picked)
    ;   Task = task(_, Ps, _), ( mend(Repo, Ps, [work(Wm)|Rest], M) -> true ; M = none ),
        (   M == none -> Done = no_change(Picked)
        ;   ( catch(mend_step(Repo, Wm, Rest, S), step_stopped, fail) -> Done = done(Picked, M, S) ; Done = no_step(Picked, M) ) ) ).
pick_files(W, Ps) :- forall(member(p(Id, L, Fl, A), Ps), ( term_to_atom(Id, IA0), atomic_list_concat(Xs, '/', IA0), atomic_list_concat(Xs, '_', IA), ( L == c -> X = c ; X = cpp ), format(atom(F), '~w/task_~w.~w', [W, IA, X]), ( Fl == [] -> A1 = A ; atomic_list_concat(Fl, ' ', FA), atomic_list_concat(['// FLAGS: ', FA, '\n', A], A1) ), atom_codes(A1, Cs), write_file_from_codes(F, Cs), format("~w~n", [F]) )).

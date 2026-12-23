%% coding/repo/step.pl -- A CHANGE FINISHED AS A STEP OF ITS OWN REPOSITORY (2.104.0).
%%
%% A change is no step until its repository has it as it has the others: the version raised wherever it stands, the
%% counters that go with it, the programs that hold the change in the tests, the entry, the row, the rule. How that is done
%% stands in no file in one place, and where it does it is prose. But the last commits have done it, each the same way. This
%% file reads the form of a step out of what they changed and does the same once more. No model, and no word here of any
%% repository: what a step changes is what the last ones did.
%%
%%   step_form(+Repo, +K, -Form)      from the last K commits, whose titles begin with a version, each one more than the last
%%       Form    form(Version, Next, Places, Tail)
%%       Places  raise(File, Line, New)           a line with the version, or with a counter that went up with it
%%               reason(File, Line, P, Head, R)   a counter's fact: P the line up to its comment, raised; Head the words that
%%                                                begin this step's reason; R the rest of the line, the reasons before it
%%               row(File, Row, Cells)            a table's row for each step, after the last step's
%%               entry(File, Before, After)       a heading for each step with text below it, at the file's end
%%               group(Dir)                       a directory of each step's own programs
%%               checks(File, Line, Lines, Fs)    a test script's lines about them, up to Line; Fs their files
%%               bullets(File, Width)             items that end with their step's version
%%               leaves(File, Text)               of these the one that says what a step leaves
%%       Tail    the lines that end each message
%%
%%   step_numbers(+Atom, -Parts)      an atom's words t(Text) and numbers v(Atom, [N, ...]), 1.6.194 one number
%%   step_wrap(+Text, +First, +Rest, +Width, -Lines)     words set in lines
%%   step_check(+Lines, +Files, +Dir, +Next, +Title, +NewFiles, -Line)   the script's line for other files
%%   step_put(+Tree, +Place, +What)   one place written, below
%%   step_standing(+Repo, +Places, -Row, -Entry)   what the last steps say alike of what did not run
%%   step_run(+Dir, +Script, +Check, +Runs, +Jobs, -Outs)   the script's checks, some of them or all, in parts
%%   step_lists(+Repo, +New, +Host, -Edits)     the lists of a repository's files that name Host and its neighbours: New has
%%                                              its place in each, after Host

:- use_module('coding/repo/review.pl').

step_git(Repo, F, As, Ls) :- format(atom(A), F, As), review_sh('cd ''~w'' && git ~w', [Repo, A], 120000, O, 0), atomic_list_concat(Ls0, '\n', O), ( append(Ls, [''], Ls0) -> true ; Ls = Ls0 ).

%% ---- numbers ---------------------------------------------------------------------------------------------------

step_numbers(A, Ps) :- atom_codes(A, Cs), step_nums(Cs, [], Ps).
step_nums([], T, Ps) :- step_text(T, Ps, []).
step_nums([C|Cs], T, Ps) :-
    (   step_digit(C) -> step_run([C|Cs], Ds, R), atom_codes(A, Ds), atomic_list_concat(As, '.', A), findall(N, ( member(X, As), atom_number(X, N) ), Ns), step_text(T, Ps, [v(A, Ns)|Ps1]), step_nums(R, [], Ps1)
    ;   step_nums(Cs, [C|T], Ps) ).
step_text([], Ps, Ps) :- !.
step_text(T, [t(A)|Ps], Ps) :- reverse(T, Cs), atom_codes(A, Cs).
step_digit(C) :- C >= 0'0, C =< 0'9.
step_run([C|Cs], [C|Ds], R) :- step_digit(C), !, step_run(Cs, Ds, R).
step_run([0'., C|Cs], [0'., C|Ds], R) :- step_digit(C), !, step_run(Cs, Ds, R).
step_run(R, [], R).

%% one more: the last of a number's parts
step_more(Ns, Ms) :- append(P, [N], Ns), M is N + 1, append(P, [M], Ms).
step_dotted(Ns, A) :- atomic_list_concat(Ns, '.', A).

%% Line with the numbers at Is raised; the version it has becomes the next one, whatever it was
step_raised(Ps, Is, V, V1, A) :- findall(X, ( nth1(I, Ps, P), ( P = t(X) ; P = v(X0, Ns), ( memberchk(I, Is) -> ( length(Ns, K), length(V, K), K > 1 -> step_dotted(V1, X) ; step_more(Ns, Ms), step_dotted(Ms, X) ) ; X = X0 ) ) ), Xs), atomic_list_concat(Xs, A).
%% New is Old with some of its numbers raised by one, and nothing else
step_raises(O, N, Is) :-
    step_numbers(O, Ps), step_numbers(N, Qs), length(Ps, K), length(Qs, K), step_raises_(Ps, Qs, 1, Is), Is \== [].
step_raises_([], [], _, []).
step_raises_([P|Ps], [Q|Qs], I, Is) :- ( P = t(A), Q = t(A) -> Is = Is1 ; P = v(A, _), Q = v(A, _) -> Is = Is1 ; P = v(_, Ns), Q = v(_, Ms), step_more(Ns, Ms), Is = [I|Is1] ), J is I + 1, step_raises_(Ps, Qs, J, Is1).

%% ---- the last commits ------------------------------------------------------------------------------------------------

%% c(Hash, Version, Changed, Message), the newest first; Changed [a|m-File, ...]
step_commits(Repo, K, Cs) :-
    step_git(Repo, 'log -~w --format=%H', [K], Hs),
    findall(c(H, V, Fs, Ms), ( member(H, Hs), H \== '', step_git(Repo, 'log -1 --format=%B ~w', [H], Ms), Ms = [T|_], step_version(T, V),
        step_git(Repo, 'show --no-renames --name-status --format= ~w', [H], Ls), findall(S-F, ( member(L, Ls), atomic_list_concat([X, F], '\t', L), ( X == 'A' -> S = a ; X == 'M', S = m ) ), Fs) ), Cs),
    Cs = [_, _|_], \+ ( append(_, [c(_, V2, _, _), c(_, V1, _, _)|_], Cs), \+ step_more(V1, V2) ).
step_version(T, V) :- step_numbers(T, [v(_, V), t(R)|_]), V = [_, _|_], sub_atom(R, 0, 1, _, ':').

%% h(Line, Old, New): a commit's changes to a file, Line where New begins
step_hunks(Repo, H, F, Hs) :- step_git(Repo, 'show -U0 --no-renames --format= ~w -- ''~w''', [H, F], Ls), step_hunks_(Ls, Hs).
step_hunks_([], []).
step_hunks_([L|Ls], Hs) :-
    (   sub_atom(L, 0, 4, _, '@@ -'), sub_atom(L, B, 2, _, ' +') -> B1 is B + 2, sub_atom(L, B1, _, 0, R), step_numbers(R, [v(_, [S])|_]), step_signed(Ls, Os, Ns, R1), Hs = [h(S, Os, Ns)|Hs1], step_hunks_(R1, Hs1)
    ;   step_hunks_(Ls, Hs) ).
step_signed([L|Ls], Os, Ns, R) :- ( sub_atom(L, 0, 1, _, '-') -> sub_atom(L, 1, _, 0, X), Os = [X|Os1], Ns = Ns1 ; sub_atom(L, 0, 1, _, '+') -> sub_atom(L, 1, _, 0, X), Os = Os1, Ns = [X|Ns1] ; sub_atom(L, 0, 1, _, '\\') -> Os = Os1, Ns = Ns1 ), !, step_signed(Ls, Os1, Ns1, R).
step_signed(R, [], [], R).

%% ---- the form ----------------------------------------------------------------------------------------------------------

step_form(Repo, K, form(V, V1, Places, Tail)) :-
    step_commits(Repo, K, Cs), Cs = [c(H, V, Fs, _), c(H0, V0, Fs0, _)|_], step_more(V, V1),
    findall(d(I, Vi, F, Hs), ( nth1(I, Cs, c(Hi, Vi, Fi, _)), member(m-F, Fi), step_shared(F, Cs), step_hunks(Repo, Hi, F, Hs) ), Ds),
    step_raise_places(Ds, V, V1, Rs), step_reason_places(Ds, V, V1, Es),
    step_dotted(V, VA), step_dotted(V0, V0A),
    findall(row(F, L, N), ( member(d(1, _, F, Hs), Ds), member(h(_, _, Ns), Hs), member(L, Ns), step_row(L, VA, N), member(d(2, _, F, Hs2), Ds), member(h(_, _, Ns2), Hs2), member(L2, Ns2), step_row(L2, V0A, N) ), Rows),
    findall(entry(F, P, S), ( member(d(1, _, F, Hs), Ds), member(h(_, _, Ns), Hs), member(L, Ns), step_heading(L, VA, P, S), member(d(2, _, F, Hs2), Ds), member(h(_, _, Ns2), Hs2), member(L2, Ns2), step_heading(L2, V0A, P, S) ), Ents),
    (   step_group(Fs, V, G, Files) -> Gs = [group(G)], step_checks(Ds, V, G, Files, Ks) ; append(_, [c(_, Vg, Fg, _)|_], Cs), step_group(Fg, Vg, G0, _), !, append(V9, [N9], V), Vg \== V, step_dir_of(G0, Vg, N9, G), Gs = [group(G)], Ks = [], V9 = V9 ; Gs = [], Ks = [] ),
    findall(bullets(F, W), ( member(d(1, _, F, Hs), Ds), step_ended(Hs, VA, W), member(d(2, _, F, Hs2), Ds), step_ended(Hs2, V0A, _) ), Bs),
    findall(leaves(F, T), ( member(d(1, _, F, Hs), Ds), member(h(_, _, Ns), Hs), member(L, Ns), step_leaves(L, VA, T) ), Vs),
    step_first(Rows, R1), step_first(Ents, E1), step_first(Bs, B1), step_first(Vs, L1), append([Rs, Es, R1, E1, Gs, Ks, B1, L1], Places),
    findall(M, member(c(_, _, _, M), Cs), Msgs), step_tail(Msgs, Tail), H \== H0, Fs0 = Fs0.
step_first([X|_], [X]) :- !.
step_first([], []).
%% a file that two of them changed
step_shared(F, Cs) :- findall(x, ( member(c(_, _, Fs, _), Cs), memberchk(m-F, Fs) ), [_, _|_]).

%% a line whose numbers go up: what each of the commits raised of it, together, over its last text
step_raise_places(Ds, V, V1, Rs) :-
    findall(k(F, Sh)-r(I, Vi, N, Is), ( member(d(I, Vi, F, Hs), Ds), member(h(_, Os, Ns), Hs), nth1(J, Os, O), nth1(J, Ns, N), length(Os, X), length(Ns, X), step_raises(O, N, Is), step_numbers(N, Ps), findall(T, member(t(T), Ps), Sh) ), KRs),
    findall(K, member(K-_, KRs), Ks0), sort(Ks0, Ks),
    findall(raise(F, N, N1), ( member(K, Ks), K = k(F, _), findall(R, member(K-R, KRs), Rl), sort(Rl, [r(_, _, N, _)|_]), findall(I, ( member(r(_, _, _, Is), Rl), member(I, Is) ), Is0), sort(Is0, Is1), Rl = [_, _|_], step_numbers(N, Ps), step_raised(Ps, Is1, V, V1, N1) ), Rs).

%% ... and one whose reason stands beside it, the last step's first
step_reason_places(Ds, V, V1, Es) :-
    findall(F-e(I, N, P, H, R), ( member(d(I, Vi, F, Hs), Ds), member(h(_, Os, Ns), Hs), length(Os, X), length(Ns, X), nth1(J, Os, O), nth1(J, Ns, N), step_reason(O, N, Vi, P, H, R) ), Es0),
    findall(F, member(F-_, Es0), Fs0), sort(Fs0, Fs),
    findall(reason(F, N, P1, H1, R1), ( member(F, Fs), findall(E, member(F-E, Es0), El), El = [_, _|_], sort(El, [e(_, N, P, H, R)|_]), step_next(P, V, V1, P1), step_next(H, V, V1, H1), atom_concat(P, R1, N), R = R ), Es).
step_next(A, V, V1, B) :- step_numbers(A, Ps), findall(I, nth1(I, Ps, v(_, _)), Is), step_raised(Ps, Is, V, V1, B).
step_reason(O, N, V, P, H, S) :-
    atom_codes(O, Oc), atom_codes(N, Nc), reverse(Oc, Or), reverse(Nc, Nr), step_common(Or, Nr, Sr), length(Sr, SL), SL > 20, reverse(Sr, Sc), atom_codes(S, Sc), atom_concat(P0, S, O), atom_concat(P1, S, N),
    step_numbers(P0, Ps), findall(I, nth1(I, Ps, v(_, _)), [I1]), step_raised(Ps, [I1], [], [], P), atom_concat(P, Mid, P1), step_dotted(V, VA), sub_atom(Mid, B, L, _, VA), !, E is B + L, sub_atom(Mid, E, _, 0, Md), sub_atom(Md, X, 2, _, ': '), X < 4, !, Hl is E + X + 2, sub_atom(Mid, 0, Hl, _, H).
step_common([C|As], [C|Bs], [C|Cs]) :- !, step_common(As, Bs, Cs).
step_common(_, _, []).

step_row(L, VA, N) :- atom_concat('| ', VA, P), atom_concat(P, ' | ', P1), sub_atom(L, 0, _, _, P1), atomic_list_concat(Cs, ' | ', L), length(Cs, N).
step_heading(L, VA, P, S) :- sub_atom(L, 0, 1, _, '#'), sub_atom(L, B, X, _, VA), !, sub_atom(L, 0, B, _, P), E is B + X, sub_atom(L, E, _, 0, R), atom_codes(R, Rc), step_not_word(Rc, Sc), atom_codes(S, Sc).
step_not_word([C|Cs], [C|Ds]) :- \+ step_alnum(C), !, step_not_word(Cs, Ds).
step_not_word(_, []).
step_alnum(C) :- ( C >= 0'a, C =< 0'z ; C >= 0'A, C =< 0'Z ; step_digit(C) ; C == 0'` ; C == 0'_ ), !.

%% the programs of a step: a new directory whose name ends in the version's last number
step_group(Fs, V, Dir, Files) :- last(V, N), findall(D-B, ( member(a-F, Fs), step_split(F, D, B), step_ends(D, N) ), DBs), DBs = [Dir-_|_], findall(B, member(Dir-B, DBs), Files).
step_split(F, D, B) :- atomic_list_concat(Ps, '/', F), append(Ds, [B], Ps), Ds \== [], atomic_list_concat(Ds, '/', D).
step_ends(D, N) :- atom_concat(P, N, D), P \== '', \+ ( sub_atom(P, _, 1, 0, C), char_code(C, X), step_digit(X) ).
step_dir_of(D0, V0, N, D) :- last(V0, N0), atom_concat(P, N0, D0), atom_concat(P, N, D).

%% the lines a test script got for them, together
step_checks(Ds, _, Dir, Files, [checks(F, L, Ns, Files)]) :- step_split(Dir, _, G), member(d(1, _, F, Hs), Ds), member(h(_, [], Ns), Hs), member(X, Ns), sub_atom(X, _, _, _, G), last(Ns, L), member(Y, Ns), \+ sub_atom(Y, 0, 1, _, '#'), step_names(Y, Files, [_|_]), !.
step_checks(_, _, _, _, []).

%% items that end with the version; the widest line of what stands there
step_ended(Hs, VA, W) :- atomic_list_concat(['(', VA, ')'], E), findall(K, ( member(h(_, _, Ns), Hs), member(L, Ns), sub_atom(L, _, _, 0, E) , K = 1 ), [_|_]), findall(K, ( member(h(_, _, Ns), Hs), member(L, Ns), sub_atom(L, 0, 2, _, '  '), \+ sub_atom(L, 0, 3, _, '   '), atom_length(L, K) ), Ks), Ks \== [], msort(Ks, S), length(S, N), I is max(1, N * 9 // 10), nth1(I, S, W).
step_leaves(L, VA, T) :- sub_atom(L, 0, 2, _, '- '), sub_atom(L, B, X, _, VA), B < 40, !, E is B + X, sub_atom(L, E, _, 0, R), sub_atom(R, 0, 1, _, ' '), sub_atom(R, 1, _, 0, R1), atomic_list_concat([W|_], ' ', R1), atom_codes(W, Wc), step_upper(Wc), sub_atom(L, 2, _, _, _), Y is B - 2, sub_atom(L, 2, Y, _, P), atom_codes(P, Pc), step_upper(Pc), ( sub_atom(W, X1, 1, 0, Y1), memberchk(Y1, [',', ':', '.']) -> sub_atom(W, 0, X1, _, W1) ; W1 = W ), T = P-W1.
step_upper(Cs) :- \+ ( member(C, Cs), C >= 0'a, C =< 0'z ), member(C, Cs), C >= 0'A, C =< 0'Z, !.

step_tail(Ms, Tail) :- findall(R, ( member(M, Ms), reverse(M, R0), step_no_blank(R0, R) ), [R1|Rs]), step_same_start(Rs, R1, T), reverse(T, Tail).
step_no_blank([''|R], S) :- !, step_no_blank(R, S).
step_no_blank(R, R).
step_same_start([], T, T).
step_same_start([R|Rs], T0, T) :- step_common(R, T0, T1), step_same_start(Rs, T1, T).

%% ---- lines of a test script ----------------------------------------------------------------------------------------

%% the names of Files among a line's words, in their order
step_names(L, Files, Ns) :- atomic_list_concat(Ws, ' ', L), findall(F, ( member(W, Ws), step_word_file(W, Files, F, _) ), Ns).
step_word_file(W, Files, F, T) :- member(F, Files), atom_concat(F, T, W), ( T == '' ; sub_atom(T, 0, 1, _, C), memberchk(C, [')', ',', ';', '"']) ), !.

%% the script's line for other files under another title: where the model has its step's files, one after the other, the new
%% ones stand; its title is what its first quotes hold; its step's number is the next one's
step_check(Model, Files, V, V1, Stems, Title, New, Line) :-
    sub_atom(Model, B, 1, _, '"'), !, B1 is B + 1, sub_atom(Model, B1, _, 0, R0), step_closing(R0, E), sub_atom(Model, 0, B1, _, L1), sub_atom(R0, E, _, 0, L3), atomic_list_concat(Ws, ' ', L3), atomic_list_concat(New, ' ', NA), findall(X, ( member(W, Ws), ( step_word_file(W, Files, _, _) -> X = W ; step_renumber(W, V, V1, Stems, X) ) ), Ws1), step_files_put(Ws1, Files, NA, Vs), atomic_list_concat(Vs, ' ', L4), atomic_list_concat([L1, Title, L4], Line).
step_closing(R, E) :- sub_atom(R, E, 1, _, '"'), ( E =:= 0 ; P is E - 1, sub_atom(R, P, 1, _, C), C \== '\\' ), !.
step_files_put([], _, _, []).
step_files_put([W|Ws], Fs, New, Vs) :- ( step_word_file(W, Fs, _, T) -> step_files_end(Ws, Fs, T, T1, R), atom_concat(New, T1, X), Vs = [X|Vs1], step_files_put(R, Fs, New, Vs1) ; Vs = [W|Vs1], step_files_put(Ws, Fs, New, Vs1) ).
step_files_end([W|Ws], Fs, '', T, R) :- step_word_file(W, Fs, _, T0), !, step_files_end(Ws, Fs, T0, T, R).
step_files_end(R, _, T, T, R).
%% the version becomes the next one, and so does the step's number in the names that are this step's own: Stems, `gr194' where its
%% lines define `gr194_r', and the group's directory. Any other number that is the same stays (`2>&1', `md5sum')
step_renumber(A, V, V1, Stems, B) :- last(V, N), last(V1, M), step_numbers(A, Ps), step_renumbered(Ps, '', V, V1, N, M, Stems, Xs), atomic_list_concat(Xs, B).
step_renumbered([], _, _, _, _, _, _, []).
step_renumbered([t(X)|Ps], _, V, V1, N, M, St, [X|Xs]) :- !, step_renumbered(Ps, X, V, V1, N, M, St, Xs).
step_renumbered([v(X0, Ns)|Ps], T, V, V1, N, M, St, [X|Xs]) :- ( Ns == V -> step_dotted(V1, X) ; Ns = [N|R], member(S, St), atom_concat(L, N, S), sub_atom(T, B, _, 0, L), ( B =:= 0 ; B0 is B - 1, sub_atom(T, B0, 1, _, C), \+ step_word_char(C) ) -> ( R == [] -> X = M ; step_dotted([M|R], X) ) ; X = X0 ), step_renumbered(Ps, '', V, V1, N, M, St, Xs).
step_word_char(C) :- atom_codes(C, [K]), ( K >= 0'a, K =< 0'z ; K >= 0'A, K =< 0'Z ; K >= 0'0, K =< 0'9 ; K =:= 0'_ ), !.
%% Stems: up to the number, of the group's directory and of each name that a line defines, a function or a variable
step_stems(Ls, G, V, Stems) :-
    last(V, N), file_base_name(G, G1), findall(S, ( ( X = G1 ; member(L, Ls), step_defined(L, X) ), step_numbers(X, [t(T), v(_, [N])|_]), atom_concat(T, N, S) ), Ss), sort(Ss, Stems).
step_defined(L, X) :- member(E, ['()', '=']), sub_atom(L, B, _, _, E), sub_atom(L, 0, B, _, H), atomic_list_concat(Ws, ' ', H), last(Ws, X0), ( atomic_list_concat(Ys, ';', X0), last(Ys, X) ), X \== '', atom_chars(X, Cs), \+ ( member(C, Cs), \+ step_word_char(C) ).
step_defined(L, X) :- member(K, ['def ', 'function ']), sub_atom(L, 0, _, _, K), atom_length(K, B), sub_atom(L, B, _, 0, R), step_word_of(R, X).
step_word_of(R, X) :- atom_chars(R, Cs), step_word_run(Cs, Ds), Ds = [_|_], atomic_list_concat(Ds, X).
step_word_run([C|Cs], [C|Ds]) :- step_word_char(C), !, step_word_run(Cs, Ds).
step_word_run(_, []).

%% ---- text ------------------------------------------------------------------------------------------------------------------

%% Text's words in lines of Width at most, First before the first line, Rest before the others; what stands between backquotes
%% is broken only where it is longer than a line
step_wrap(Text, First, Rest, Width, Lines) :- atomic_list_concat(Ws, ' ', Text), step_lines(Ws, First, Rest, Width, Lines).
step_lines([], L, _, _, [L]).
step_lines([W|Ws], First, Rest, Width, Ls) :- atom_concat(First, W, L), step_fill(Ws, L, Rest, Width, Ls).
step_fill([], L, _, _, [L]).
step_fill([W|Ws], L, Rest, Width, Ls) :- atomic_list_concat([L, ' ', W], L1), atom_length(L1, K), ( K =< Width -> step_fill(Ws, L1, Rest, Width, Ls) ; Ls = [L|Ls1], atom_concat(Rest, W, L2), step_fill(Ws, L2, Rest, Width, Ls1) ).

%% ---- the places written -------------------------------------------------------------------------------------------------------

step_read(Tree, F, Ls) :- atomic_list_concat([Tree, '/', F], P), read_file_to_codes(P, Cs), atom_codes(A, Cs), atomic_list_concat(Ls, '\n', A).
%% (a tree may hold hard links of another: a file is written anew)
step_save(Tree, F, Ls) :- atomic_list_concat([Tree, '/', F], P), atomic_list_concat(Ls, '\n', A), atom_codes(A, Cs), atom_concat(P, '.new', Q), write_file_from_codes(Q, Cs), review_sh('chmod --reference=''~w'' ''~w'' 2>/dev/null; rm -f ''~w'' && mv ''~w'' ''~w''', [P, Q, P, Q, P], 10000, _, 0).
step_once(X, Ls, P, R) :- append(P, [X|R], Ls), \+ memberchk(X, R), !.

step_put(Tree, raise(F, L, N), _) :- step_read(Tree, F, Ls), step_once(L, Ls, P, R), append(P, [N|R], Ms), step_save(Tree, F, Ms).
step_put(Tree, reason(F, L, P0, H, S), Why) :- step_read(Tree, F, Ls), step_once(L, Ls, P, R), atomic_list_concat([P0, H, Why, '.', S], N), append(P, [N|R], Ms), step_save(Tree, F, Ms).
step_put(Tree, row(F, L, N), Cells) :- length(Cells, N), step_read(Tree, F, Ls), step_once(L, Ls, P, R), Cells = [V|Cs], atomic_list_concat(Cs, ' | ', C), atomic_list_concat(['| ', V, ' | ', C, ' |'], X), append(P, [L, X|R], Ms), step_save(Tree, F, Ms).
step_put(Tree, entry(F, P, S), entry(V, Title, Paras)) :- step_read(Tree, F, Ls0), ( append(Ls, [''], Ls0) -> true ; Ls = Ls0 ), atomic_list_concat([P, V, S, Title], H), findall(X, ( member(Pa, Paras), member(X, [''|Pa]) ), Xs), append(Ls, ['', H|Xs], Ms0), append(Ms0, [''], Ms), step_save(Tree, F, Ms).
step_put(Tree, checks(F, L, _, _), New) :- step_read(Tree, F, Ls), step_once(L, Ls, P, R), append(P, [L|New], P1), append(P1, R, Ms), step_save(Tree, F, Ms).
%% items put after the line at which a goal of the caller says the last one of their topic ends
step_put(Tree, after(F, N), New) :- step_read(Tree, F, Ls), length(P, N), append(P, R, Ls), append(P, New, P1), append(P1, R, Ms), step_save(Tree, F, Ms).

%% ---- the topic of a rule, and the end of an item --------------------------------------------------------------------------------------------

%% the section, between headings, whose items name Word most often; of these the last item that does: the line it ends at
step_topic(Ls, Word, H, End) :-
    step_sections(Ls, 1, none, Ss), findall(M-s(H1, S, E), ( member(s(H1, S, E), Ss), findall(x, ( between(S, E, I), nth1(I, Ls, L), sub_atom(L, _, _, _, Word) ), Xs), length(Xs, K), K > 0, M is -K ), Ms), keysort(Ms, [_-s(H, S1, E1)|_]),
    findall(I, ( between(S1, E1, I), nth1(I, Ls, L), sub_atom(L, _, _, _, Word) ), Is), last(Is, I1), step_item_end(Ls, I1, End).
step_sections([], N, H-S, [s(H, S, E)]) :- !, E is N - 1.
step_sections([], _, none, []).
step_sections([L|Ls], N, H0, Ss) :- N1 is N + 1, ( sub_atom(L, 0, 1, _, '#') -> ( H0 = H-S -> E is N - 1, Ss = [s(H, S, E)|Ss1] ; Ss = Ss1 ), step_sections(Ls, N1, L-N1, Ss1) ; step_sections(Ls, N1, H0, Ss) ).
%% an item goes on while its lines are set in
step_item_end(Ls, I, End) :- J is I + 1, ( nth1(J, Ls, L), sub_atom(L, 0, 2, _, '  ') -> step_item_end(Ls, J, End) ; End = I ).

%% ---- lists of the repository's files ----------------------------------------------------------------------------------------------------------

%% New stands beside Host in the tree. A list that names Host and three of its neighbours in a row, by the same words before
%% and after, names New too, after Host: words(File, N, Old, New), or, a line a file, line(File, N, Prefix): the caller gives its text
step_lists(Repo, New, Host, Edits) :-
    step_split(Host, Dir, HB), step_split(New, Dir, NB), step_base(HB, H, X), step_base(NB, W, X), step_git(Repo, 'ls-files ''~w''', [Dir], Fs), findall(B, ( member(F, Fs), step_split(F, Dir, FB), step_base(FB, B, X) ), Bs),
    step_git(Repo, 'grep -l -I -w -F -- ''~w''', [H], Us), findall(E, ( member(U, Us), U \== Host, U \== '', \+ step_split(U, Dir, _), step_read(Repo, U, Ls), step_list_in(U, Ls, H, W, X, Dir, Bs, E) ), Edits).
step_base(B, N, X) :- atomic_list_concat(Ps, '.', B), Ps = [_, _|_], append(Qs, [X], Ps), atomic_list_concat(Qs, '.', N).
%% a run of bare names on one line
step_list_in(U, Ls, H, W, _, _, Bs, words(U, I, L, N)) :-
    nth1(I, Ls, L), sub_atom(L, _, _, _, H), atomic_list_concat(Ws, ' ', L), append(P, [Y|R], Ws), step_bare(Y, H, Q), R = [A, B, C|_], step_bare(A, A1, _), step_bare(B, B1, _), step_bare(C, C1, _), memberchk(A1, Bs), memberchk(B1, Bs), memberchk(C1, Bs), Q \== none, !, append(P, [Y, W|R], Vs), atomic_list_concat(Vs, ' ', N).
%% a line a file: the path, spaces, and what it is; the lines near it have the same form
step_list_in(U, Ls, H, W, X, Dir, Bs, line(U, End, P)) :-
    atomic_list_concat([Dir, '/', H, '.', X, ' '], HP), nth1(I, Ls, L), sub_atom(L, 0, K, _, HP), !, findall(x, ( member(L1, Ls), member(B, Bs), atomic_list_concat([Dir, '/', B, '.', X, ' '], BP), sub_atom(L1, 0, _, _, BP) ), [_, _, _, _|_]),
    sub_atom(L, K, _, 0, R), atom_codes(R, Rc), step_blanks(Rc, 0, Z), T is K + Z, atomic_list_concat([Dir, '/', W, '.', X], NP), atom_length(NP, NL), findall(' ', ( J0 is max(1, T - NL), between(1, J0, _) ), Sp), atomic_list_concat([NP|Sp], P), step_line_end(Ls, I, T, End).
step_bare(Y, N, Q) :- ( sub_atom(Y, B, 1, 0, '"') -> sub_atom(Y, 0, B, _, Y1), Q = end ; Y1 = Y, Q = in ), ( atomic_list_concat([_, Y2], '="', Y1) -> true ; Y2 = Y1 ), ( var(N) -> N = Y2 ; N == Y2 ).
step_blanks([0' |Cs], N, Z) :- !, N1 is N + 1, step_blanks(Cs, N1, Z).
step_blanks(_, Z, Z).
%% a file's text may go on, set in as far
step_line_end(Ls, I, T, End) :- J is I + 1, ( nth1(J, Ls, L), atom_length(L, K), K > T, sub_atom(L, 0, T, _, A), atom_codes(A, Cs), \+ ( member(C, Cs), C =\= 0'  ) -> step_line_end(Ls, J, T, End) ; End = I ).

%% ---- a test script's checks, some of them or all in parts ------------------------------------------

%% step_run(+Dir, +Script, +Check, +Runs, +Jobs, -Outs)   (step_checks.sh)
%%   Runs   [run(Tree, Home, I, N, Word), ...]: the I-th of N parts of the checks whose words hold Word, all where it is '',
%%          with Home as the home of what it runs: a translator may keep what it read, and two libraries of one version may not
%%          find each other's
%%   Outs   what each says, its own checks alone;  Dir is a directory of the caller's for as long
step_run(D, Script, Ck, Rs, Jobs, Os) :-
    absolute_file_name('coding/repo/step_checks.sh', Sh), length(Rs, N), review_sh('mkdir -p ''~w''', [D], 5000, _, 0),
    forall(nth1(K, Rs, run(Q, H, I, M, W0)), ( step_quoted(W0, W), format(atom(L), 'mkdir -p ''~w''; HOME=''~w'' nice -n 5 bash ''~w'' ''~w'' ''~w'' ~w ~w ~w ~w > ''~w/o.~w'' 2>&1 < /dev/null\n', [H, H, Sh, Q, Script, Ck, I, M, W, D, K]), format(atom(F), '~w/r.~w', [D, K]), atom_codes(L, Cs), write_file_from_codes(F, Cs) )),
    review_sh('seq 1 ~w | xargs -P ~w -I{} sh ''~w/r.{}''', [N, Jobs, D], 7200000, _, _),
    findall(O, ( between(1, N, K), format(atom(F), '~w/o.~w', [D, K]), ( catch(read_file_to_codes(F, Cs), _, fail) -> atom_codes(O0, Cs) ; O0 = '' ), ( sub_atom(O0, B, _, _, '== here\n') -> C is B + 8, sub_atom(O0, C, _, 0, O) ; O = O0 ) ), Os),
    review_sh('rm -rf ''~w''', [D], 60000, _, _).
step_quoted(A, Q) :- atomic_list_concat(Ps, '''', A), atomic_list_concat(Ps, '''\\''''', B), atomic_list_concat(['''', B, ''''], Q).
%% the checks that failed, by their titles; a word by which one is found again: its longest part with nothing that a shell reads
step_failed(O, Ts) :- atomic_list_concat(Ls, '\n', O), findall(T, ( member(L, Ls), atom_concat('FAIL ', T, L) ), Ts).
step_check_word(T, W) :- atom_chars(T, Cs), step_plain_runs(Cs, [], Rs), findall(M-R, ( member(R, Rs), length(R, N), M is -N ), Ks), keysort(Ks, [_-R1|_]), atomic_list_concat(R1, W0), ( step_trimmed(W0, W) -> true ; W = W0 ).
step_plain_runs([], A, [R]) :- reverse(A, R).
step_plain_runs([C|Cs], A, Rs) :- ( memberchk(C, ['"', '\\', '`', '$', '%']) -> reverse(A, R), Rs = [R|Rs1], step_plain_runs(Cs, [], Rs1) ; step_plain_runs(Cs, [C|A], Rs) ).
step_trimmed(A, B) :- ( atom_concat(' ', A1, A) -> step_trimmed(A1, B) ; atom_concat(A1, ' ', A) -> step_trimmed(A1, B) ; B = A ).

%% ---- what the last steps say alike ----------------------------------------------------------------

%% step_standing(+Repo, +Places, -Row, -Entry): a step may end with words that the ones before it end with too, on what did not
%% run and who runs it. Row: the last part of the last cell that the last two rows have alike, where it says that something did
%% not run; Entry: the sentence of the last two entries that begins with it, as far as they are alike. Neither is this step's to
%% drop, as long as nothing that they name was run
step_standing(Repo, Places, Row, Entry) :-
    memberchk(row(F, L, _), Places), step_read(Repo, F, Ls), nth1(I, Ls, L), J is I - 1, nth1(J, Ls, L0), step_last_part(L, Row), step_last_part(L0, Row), upcase_atom(Row, U), sub_atom(U, _, _, _, 'NOT'), sub_atom(U, _, _, _, 'RUN'), !,
    ( memberchk(entry(E, _, _), Places), step_read(Repo, E, Es), atomic_list_concat(Es, ' ', A), findall(X, ( sub_atom(A, B, _, _, Row), sub_atom(A, B, _, 0, R), step_sentence(R, X) ), Xs0), findall(X, ( member(X, Xs0), sub_atom(X, _, _, _, ':') ), Xs), append(_, [X1, X2], Xs) -> step_alike(X1, X2, Entry) ; Entry = Row ).
step_last_part(L, P) :- atomic_list_concat(Cs, '|', L), append(_, [C, _], Cs), !, atomic_list_concat(Ps, '; ', C), last(Ps, P0), atomic_list_concat(Ws0, ' ', P0), findall(W, ( member(W, Ws0), W \== '' ), Ws), atomic_list_concat(Ws, ' ', P1), ( atom_concat(P, '.', P1) -> true ; P = P1 ).
%% up to its full stop, one that no digit stands behind
step_sentence(R, S) :- sub_atom(R, B, 1, A, '.'), ( A =:= 0 ; C is B + 1, sub_atom(R, C, 1, _, ' ') ), !, sub_atom(R, 0, B, _, S0), atomic_list_concat(Ws0, ' ', S0), findall(W, ( member(W, Ws0), W \== '' ), Ws), atomic_list_concat(Ws, ' ', S).
%% the words that two have alike from the beginning, a mark at the end left out
step_alike(A, B, C) :- atomic_list_concat(As, ' ', A), atomic_list_concat(Bs, ' ', B), step_same_words(As, Bs, Cs), atomic_list_concat(Cs, ' ', C).
step_same_words([X|Xs], [Y|Ys], [Z|Zs]) :- ( X == Y -> Z = X, step_same_words(Xs, Ys, Zs) ; step_bare_word(X, Z), step_bare_word(Y, Z) -> Zs = [] ), !.
step_same_words(_, _, []).
step_bare_word(X, Y) :- ( member(M, [',', ';', ':', '.']), atom_concat(Y, M, X) -> true ; Y = X ).

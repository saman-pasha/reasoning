%% coding/repo/todo.pl -- WHAT A REPOSITORY SAYS IS NOT DONE, READ AND RUN (2.105.0).
%%
%% A repository of a translator keeps a list of what is open, in prose. The
%% loop cannot take a sentence at its word and does not ask a model what it
%% means: it takes the pieces of code that stand in it, makes programs of
%% them, and asks the reference and the repository's own compiler. So each
%% item of a list ends in one of these, and the loop says which:
%%
%%   open     a program of it is refused or built wrong by the repository's
%%            compiler and taken by the reference: a task that can be begun
%%   right    all its programs are right now, whatever the item says
%%   none     it has no piece that the reference takes as a program, with
%%            what the item speaks of (a host, a message, a flag, prose)
%%
%% Where the lists are is not written here: a section of a Markdown file
%% whose heading speaks of open work, or a file that is one. A heading with a
%% number of a version or a chapter in it tells of a step that was made, and
%% one that says that all is done has nothing open.
%%
%%   todo_items(+Repo, -Items)
%%       Items    [item(File, Line, Last, Title, Text), ...], Text one line
%%   todo_pieces(+Items, -Pieces)
%%       Pieces   [piece(Item, Code), ...], each once; one with `(done' behind it is none
%%   todo_state(+Repo, +Opts, -States)
%%       Opts     work(Dir), jobs(J) (2)
%%       States   [state(Item, S, Programs), ...]   S open, right or none(Why)
%%                Programs   [q(p(Id, c|cpp, Flags, Text), Verdict), ...], those of an open item that are refused or wrong
%%   todo_say(+States)     a line an item that is open, and how many of the others there are of each kind

:- use_module('coding/repo/review.pl').
:- use_module('coding/repo/step.pl').
:- use_module('coding/repo/mend.pl').
:- use_module('coding/repo/c_forms.pl').

%% ---- the lists --------------------------------------------------------------------------------------------

todo_open_word('not done'). todo_open_word('not yet'). todo_open_word('to do'). todo_open_word(todo). todo_open_word('still open'). todo_open_word('still missing').
todo_open_word('open point'). todo_open_word('open work'). todo_open_word('known issue'). todo_open_word('known fault'). todo_open_word('known bug'). todo_open_word('known problem').

todo_items(Repo, Items) :-
    step_git(Repo, 'ls-files ''*.md''', [], Fs0), findall(F, ( member(F, Fs0), F \== '', \+ sub_atom(F, _, _, _, '/') ), Fs),
    findall(It, ( member(F, Fs), step_read(Repo, F, Ls), todo_lines(Ls, 1, NLs), todo_heads(NLs, Hs), member(h(L, K, T), Hs), todo_open_head(T), todo_until(Hs, L, K, Ls, End), \+ ( member(h(L0, K0, T0), Hs), L0 < L, K0 < K, todo_open_head(T0), todo_until(Hs, L0, K0, Ls, E0), E0 >= End ),
        todo_closed(Hs, L, End, Cs), todo_in(NLs, L, End, Cs, F, It) ), Items0), sort(Items0, Items).
todo_lines([], _, []).
todo_lines([L|Ls], I, [I-L|NLs]) :- I1 is I + 1, todo_lines(Ls, I1, NLs).
%% h(Line, Level, Text in small letters); a line in a block of code is no heading
todo_heads(NLs, Hs) :- todo_heads(NLs, out, Hs).
todo_heads([], _, []).
todo_heads([I-L|NLs], S, Hs) :-
    (   sub_atom(L, 0, 3, _, '```') -> ( S == out -> S1 = in ; S1 = out ), Hs = Hs1
    ;   S1 = S, ( S == out, sub_atom(L, 0, 1, _, '#'), todo_level(L, 0, K), sub_atom(L, K, 1, _, ' ') -> sub_atom(L, K, _, 0, T0), downcase_atom(T0, T), Hs = [h(I, K, T)|Hs1] ; Hs = Hs1 ) ),
    todo_heads(NLs, S1, Hs1).
todo_level(L, K0, K) :- ( sub_atom(L, K0, 1, _, '#') -> K1 is K0 + 1, todo_level(L, K1, K) ; K = K0 ).
%% the words themselves, not a part of others (to do: to download); what somebody is told how or what to do is no list
todo_open_head(T) :- once(( todo_open_word(W), sub_atom(T, B, N, R, W), \+ ( B > 0, B1 is B - 1, sub_atom(T, B1, 1, _, C1), todo_letter(C1) ), E is B + N, \+ ( R > 0, sub_atom(T, E, 1, _, C2), todo_letter(C2), \+ ( C2 == s, R =:= 1 ) ), \+ ( W == 'to do', ( sub_atom(T, _, _, _, 'how to do') ; sub_atom(T, _, _, _, 'what to do') ) ) )), \+ todo_numbered(T), \+ todo_all_done(T).
todo_letter(C) :- C @>= a, C @=< z.
todo_numbered(T) :- atom_codes(T, Cs), append(_, [A, 0'., B|_], Cs), A >= 0'0, A =< 0'9, B >= 0'0, B =< 0'9, !.
%% `all done', or `done' at the end behind a mark; `in the order it is done' says nothing of the kind
todo_all_done(T) :- ( sub_atom(T, _, _, _, 'all done'), \+ sub_atom(T, _, _, _, 'not all done') ; member(X, [', done', ': done', '(done)', '- done', '-- done']), sub_atom(T, _, _, 0, X) ), !.
%% to the line before the next heading of this level or a higher one
todo_until(Hs, L, K, Ls, End) :- ( member(h(L2, K2, _), Hs), L2 > L, K2 =< K -> End is L2 - 1 ; length(Ls, End) ).
%% the parts under a heading that says all of it is done
todo_closed(Hs, L, End, Cs) :- findall(A-B, ( nth1(I, Hs, h(A, K, T)), A > L, A =< End, todo_all_done(T), ( nth1(J, Hs, h(B0, K2, _)), J > I, K2 =< K -> B is B0 - 1 ; B = End ) ), Cs).

%% an item begins with a mark or a number and goes on in lines that are set in
todo_in(NLs, L, End, Cs, F, item(F, I, Last, Title, Text)) :-
    append(_, [I-X|R], NLs), ( I > End -> !, fail ; true ), I > L, todo_mark(X, X1), \+ ( member(A-B, Cs), I >= A, I =< B ),
    todo_rest(R, End, I, Last, Ys), atomic_list_concat([X1|Ys], ' ', Text), todo_title(Text, Title).
todo_mark(L, X) :- ( sub_atom(L, 0, 2, _, M), memberchk(M, ['- ', '* ']) -> sub_atom(L, 2, _, 0, X) ; todo_digits(L, 0, K), K > 0, sub_atom(L, K, 2, _, '. '), K2 is K + 2, sub_atom(L, K2, _, 0, X) ).
todo_digits(L, K0, K) :- ( sub_atom(L, K0, 1, _, C), C @>= '0', C @=< '9' -> K1 is K0 + 1, todo_digits(L, K1, K) ; K = K0 ).
todo_rest([I-L|R], End, _, Last, Ys) :- I =< End, ( L == '' -> R = [_-L2|_], sub_atom(L2, 0, 2, _, '  '), Ys = Ys1 ; sub_atom(L, 0, 2, _, '  '), todo_strip(L, L1), Ys = [L1|Ys1] ), !, todo_rest(R, End, I, Last, Ys1).
todo_rest(_, _, I, I, []).
todo_strip(L, X) :- ( sub_atom(L, 0, 1, _, ' ') -> sub_atom(L, 1, _, 0, L1), todo_strip(L1, X) ; X = L ).
%% its first words, to a stop or a bracket
todo_title(T, X) :- findall(B, ( member(M, [':', ' (', '. ', '`']), once(sub_atom(T, B, _, _, M)), B > 8 ), Bs), ( Bs == [] -> atom_length(T, N) ; min_list(Bs, N) ), N1 is min(N, 90), sub_atom(T, 0, N1, _, X0), ( sub_atom(X0, 0, 2, _, '**') -> sub_atom(X0, 2, _, 0, X1) ; X1 = X0 ), atomic_list_concat(Ps, '**', X1), atomic_list_concat(Ps, X).

%% ---- the pieces --------------------------------------------------------------------------------------------

todo_pieces(Items, Ps) :- findall(piece(It, C), ( member(It, Items), It = item(_, _, _, _, T), atomic_list_concat(Xs, '`', T), todo_odd(Xs, Cs0), sort(Cs0, Cs), member(C, Cs), todo_code(C) ), Ps).
%% what stands between two marks, and does not say after them that it is done
todo_odd([_, X, Y|R], Cs) :- !, ( sub_atom(Y, 0, _, _, ' (done') -> Cs = Cs1 ; Cs = [X|Cs1] ), todo_odd([Y|R], Cs1).
todo_odd(_, []).
%% a flag, a file and a word are no code
todo_code(C) :- atom_length(C, N), N > 5, once(( member(M, [';', '=', '(', '{', '<', '&', '*']), sub_atom(C, _, _, _, M) )), sub_atom(C, 0, 1, _, A), \+ memberchk(A, ['-', '/', '.']).

%% the programs that a piece may be: as it stands where it has a main, else in a file beside one, in its body, or a statement of it
todo_program(C, L, A) :-
    todo_needs(C, L, H), ( todo_has_main(C) -> B = C ; member(F, [file, body, statement]), \+ ( F == statement, sub_atom(C, _, 1, 0, E), memberchk(E, [';', '}']) ), ( F == file -> atom_concat(C, '\nint main(void) { return 0; }', B) ; F == body -> atomic_list_concat(['int main(void) { ', C, ' return 0; }'], B) ; atomic_list_concat(['int main(void) { ', C, '; return 0; }'], B) ) ),
    atomic_list_concat([H, B, '\n'], A).
todo_has_main(C) :- member(M, ['main(', 'main (']), sub_atom(C, B, _, _, M), ( B =:= 0 -> true ; B1 is B - 1, sub_atom(C, B1, 1, _, X), memberchk(X, [' ', '\n']) ), !.
%% the library's functions that it calls and does not declare
todo_needs(C, L, H) :- findall(D, ( todo_library(N, D0), once(sub_atom(C, _, _, _, N)), atomic_list_concat(['int ', N], Q), \+ sub_atom(C, _, _, _, Q), ( L == cpp -> atomic_list_concat(['extern "C" ', D0, '\n'], D) ; atomic_list_concat([D0, '\n'], D) ) ), Ds), atomic_list_concat(Ds, H).
todo_library('printf(', 'int printf(const char *, ...);').
todo_library('puts(', 'int puts(const char *);').

%% ---- what they are ------------------------------------------------------------------------------------------

todo_state(Repo0, Opts, Sts) :-
    absolute_file_name(Repo0, Repo), ( member(work(W0), Opts) -> true ; W0 = '.' ), absolute_file_name(W0, W), ( member(jobs(J), Opts) -> true ; J = 2 ),
    todo_items(Repo, Items), todo_pieces(Items, Pcs), length(Items, NI), length(Pcs, NP), mend_say('~w items are open by the repository''s lists, ~w pieces of code in them', [NI, NP]),
    ( review_target(Repo, T) -> true ; throw(todo_no_translator(Repo)) ), T = target(_, ref(C, CX), _), nb_setval('$md', md(W, Repo, T, J)), nb_setval('$md_n', 0), nb_setval('$rv_seen', []), nb_setval('$rv_counts', []), nb_setval('$rv_signs', []), nb_setval('$rv_exact', yes),
    findall(c(N, L, A), ( nth1(N, Pcs, piece(_, Cd)), member(L, [cpp, c]), todo_program(Cd, L, A) ), Cands), todo_valid(W, J, C, CX, Cands, Vs), length(Vs, NV), mend_say('the reference takes ~w programs made of them', [NV]),
    findall(p(N/I, L, [], A), nth1(I, Vs, c(N, L, A)), Ps), mend_judge_alone(Repo, Ps, Rs),
    findall(state(It, S, Qs), ( member(It, Items), findall(q(P, V), ( nth1(N, Pcs, piece(It1, _)), It1 == It, member(P, Ps), P = p(N/_, _, _, _), P = p(Id, _, _, _), memberchk(Id-V, Rs), V \== invalid ), Qs0),
        findall(q(P, V), ( member(q(P, V), Qs0), V \== ok ), Qs), ( Qs \== [] -> S = open ; Qs0 \== [] -> S = right ; todo_why(It, Y), S = none(Y) ) ), Sts).
%% those that the reference takes, each asked four seconds at most: a constant may be an endless one
todo_valid(W, J, C, CX, Cands, Vs) :-
    mend_new(W, 'v', D), review_sh('mkdir -p ''~w''', [D], 5000, _, 0), forall(nth1(I, Cands, c(_, L, A)), ( ( L == c -> X = c ; X = cpp ), format(atom(F), '~w/~w.~w', [D, I, X]), atom_codes(A, Cs), write_file_from_codes(F, Cs) )),
    review_sh('cd ''~w'' && ls | xargs -P ~w -I{} sh -c ''case {} in (*.c) c="~w" ;; (*) c="~w" ;; esac; timeout 4 $c -w -fsyntax-only {} > /dev/null 2>&1 && echo {}''; rm -rf ''~w''', [D, J, C, CX, D], 1200000, O, _),
    atomic_list_concat(Ls, '\n', O), findall(I, ( member(F, Ls), atomic_list_concat([IA, _], '.', F), atom_number(IA, I) ), Is0), sort(Is0, Is), findall(V, ( member(I, Is), nth1(I, Cands, V) ), Vs).

%% what an item speaks of where it has no program: the first of these that it names
todo_why(item(_, _, _, _, T0), Why) :- downcase_atom(T0, T), ( todo_speaks(Why, Ws), member(W, Ws), sub_atom(T, _, _, _, W) -> true ; Why = prose ).
todo_speaks(host, [macos, 'mac os', darwin, 'on a mac', apple, windows, mingw, msvc, aarch64, arm64, freebsd, 'risc-v', wasm]).
todo_speaks(message, ['clang''s words', 'gcc''s words', 'clang++''s words', warning, ' note ', 'the words of', message, diagnostic]).
todo_speaks(flag, [' `-', '(`-', 'flag']).
todo_speaks(library, ['libc++', 'libstdc++', 'a library''s', 'library class', 'library header']).
todo_speaks(time, [seconds, benchmark, ' faster', ' slower', 'milliseconds']).

todo_say(Sts) :-
    forall(member(state(item(F, L, _, T, _), open, Qs), Sts), ( length(Qs, N), mend_say('open: ~w:~w ~w: ~w programs', [F, L, T, N]) )),
    findall(x, member(state(_, right, _), Sts), Rs), length(Rs, NR), findall(Y, member(state(_, none(Y), _), Sts), Ys0), msort(Ys0, Ys), sort(Ys, Us), findall(Y:N, ( member(Y, Us), findall(x, member(Y, Ys), Xs), length(Xs, N) ), Cs),
    length(Sts, NS), mend_say('of ~w items ~w have only programs that are right now; those with none speak of ~w', [NS, NR, Cs]).

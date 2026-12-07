%% library(reasoning/code) -- a Cocolog clause as IR and English, and back
%% as the same clause (since 1.213.0; STATUS.md, THE REVERSE-ENGINEERING
%% GOAL).
%%
%%     cocolog -s test/code.pl        from this repository's root
%%
%% tools/logic/roundtrip.pl measures the whole corpus (corpus/cocolog/
%% defs.pl, 11 757 lines, about 7 minutes on four processes); this case
%% holds the names, the sentences of one clause to the letter, the shapes
%% a clause can take, and every 50th line of the corpus.

:- use_module('test/prelude.pl').
:- use_module(library(reasoning/typology)).
:- use_module(library(reasoning/code)).

:- dynamic cocolog_def/6, cocolog_op/4.

main :-
    typology_load(english),
    forall(member(S, [escapes, names, sentences, shapes, refused, split, corpus, dataset]), once(S)),
    checks_done.

%% A name's characters escaped and back: a letter or a digit itself, `_'
%% doubled, any other `_' and two hexadecimal digits, past 255 `_u' and
%% six.
escapes :-
    section('the escapes'),
    forall(member(A-Want, ['$skip_list'-'_24skip__list', 'é∀'-'_e9_u002200',
                           ''-'', 'a b'-'a_20b', '[]'-'_5b_5d']),
           (   atom_codes(A, Cs), code_escape(Cs, E),
               format(atom(L1), 'escaped: ~q', [A]), check(L1, E, Want),
               code_escape(Cs2, E), atom_codes(A2, Cs2),
               format(atom(L2), 'back: ~q', [A]), check(L2, A2, A) )).

%% Each kind of name, said in one fact.
names :-
    section('the names'),
    atom_string('ab c', Str),
    forall(member(T-Want, [
               f(must_be)-'It holds for Atom_f and Must_be.',
               g(term, list_, i, 'Term')-'It holds for Atom_g, Term, Atom_list__, Atom_i and Atom_Term.',
               g(-3, 7, -0.0, 1.5e-7)-'It holds for Atom_g, Num_m3, Num_7, Num_fm0p0 and Num_f1p5em7.',
               g(Str, `ab`, [], '[]')-'It holds for Atom_g, Str_ab_20c, Codes_ab, the empty list and Atom__5b_5d.',
               g(X, _, X)-'It holds for Atom_g, A, B and A.' ]),
           (   code_english(english, T, Ss), atomic_list_concat(Ss, ' ', E),
               format(atom(L), 'said: ~q', [T]), check(L, E, Want) )),
    %% the variables: A to Z but I, which reads as the pronoun, then A1
    length(Vs, 27), T2 =.. [g|Vs],
    code_english(english, T2, [S2]),
    check('27 variables: no I, then A1 and B1', S2,
          'It holds for Atom_g, A, B, C, D, E, F, G, H, J, K, L, M, N, O, P, Q, R, S, T, U, V, W, X, Y, Z, A1 and B1.').

%% One clause's sentences to the letter, and the IR they come back to.
sentences :-
    section('the sentences of a clause'),
    code_english(english, (append([H|T], L, [H|R]) :- append(T, L, R)), Ss),
    check('append/3, its second clause', Ss,
          ['It holds for Append, A, B and C if it holds for Append, D, B and E.',
           'It holds for Term, A, Cons_, F and D.',
           'It holds for Term, C, Cons_, F and E.']),
    code_ir((p(X) :- \+ q(X)), IRs),
    check('a negated body: the IR', IRs,
          [sub(if, clause(hold, present, pos, pron(3, sg, n), none, [pp(for, and([name('Atom_p'), name('A')]))]),
                   clause(hold, present, neg, pron(3, sg, n), none, [pp(for, and([name('Atom_q'), name('A')]))]))]).

%% A clause of each shape goes into English and comes back the same term.
shapes :-
    section('each shape of clause, through English and back'),
    forall(member(C, [
               p,
               p(1.0Inf, 10000000000.0, -1.5),
               p([a, b|T], T, [x], [[]]),
               (q(X) :- \+ X),
               (q(X) :- X),
               (q(X, Y) :- \+ r(X, Y)),
               (n(X, Y) :- Y is X * 2 + 1, Y > 0),
               (a --> b, [c], { d }),
               (a(X), X > 0 => b(X)),
               ('$x'(X) :- catch(X, _, true)),
               p('é∀', '', '{}', {}, {x}, 'I', i, z, call_, 'Call_')
           ]),
           (   format(atom(L), 'the same: ~q', [C]),
               (   code_english(english, C, Ss), code_read(english, Ss, C2)
               ->  ( C2 =@= C -> check(L, same, same) ; check(L, C2, C) )
               ;   check(L, none, C) ) )).

%% What code.pl takes no clause from: a variable, a number, a compound of
%% no arguments (no line of the corpus has one).
refused :-
    section('what makes no IR'),
    forall(member(C, [_, 3, (_ :- true), (p :- 3), p(f())]),
           (   format(atom(L), 'no IR: ~q', [C]),
               ( code_ir(C, _) -> check(L, an_ir, none) ; check(L, none, none) ) )).

%% A predicate's sentences cut into its clauses: a head named `term' is
%% Atom_term, so only a compound's sentence starts `It holds for Term,'.
split :-
    section('several clauses in one text'),
    code_english(english, term(a, f(b)), Ts),
    check('a head named term', Ts, ['It holds for Atom_term, Atom_a and A.', 'It holds for Term, A, Atom_f and Atom_b.']),
    code_english(english, (q([X|Y]) :- q(Y)), Qs),
    append(Ts, Qs, All),
    atomic_list_concat(All, ' ', Text),
    code_sentences(Text, Ss),
    check('the text cut into its sentences', Ss, All),
    code_split(Ss, Cs),
    check('the sentences cut into their clauses', Cs, [Ts, Qs]),
    maplist([C, T]>>code_read(english, C, T), Cs, Back),
    (   Back = [B1, B2], B1 =@= term(a, f(b)), B2 =@= (q([X|Y]) :- q(Y))
    ->  check('each clause back the same', same, same)
    ;   check('each clause back the same', Back, [term(a, f(b)), (q([X|Y]) :- q(Y))]) ),
    code_read(english, Qs, _, Ns),
    findall(N, member(N=_, Ns), Names0), msort(Names0, Names),
    check('the variables named as the English names them', Names, ['B', 'C']).

%% Every 50th line of the corpus comes back the same, each read with its
%% source's operators and double_quotes, as roundtrip.pl reads it.
corpus :-
    section('every 50th line of the corpus'),
    (   exists_file('corpus/cocolog/defs.pl')
    ->  open('corpus/cocolog/defs.pl', read, In), corpus_facts(In), close(In),
        findall(d(S, PI, N, O, X), cocolog_def(_, S, PI, N, O, X), Ds),
        findall(D, ( nth0(I, Ds, D), I mod 50 =:= 0 ), Sample),
        length(Sample, NS),
        include(corpus_same, Sample, Same), length(Same, NSame),
        exclude(corpus_same, Sample, Bad),
        forall(member(d(S, PI, N, _, _), Bad), format("     not the same: ~w ~q ~w~n", [S, PI, N])),
        check('every sampled line the same', NSame, NS)
    ;   format("     (skipped: no corpus/cocolog/defs.pl)~n", [])
    ).

corpus_facts(In) :-
    read_term(In, T, []),
    (   T == end_of_file -> true
    ;   ( T = (:- _) -> true ; assertz(T) ), corpus_facts(In)
    ).

corpus_same(d(S, _, _, Opts, Text)) :-
    findall(P-T-N-W, ( cocolog_op(S, P, T, N), findall(P0-T0, current_op(P0, T0, N), W) ), Ops),
    forall(member(P-T-N-_, Ops), catch(op(P, T, N), _, true)),
    (   memberchk(double_quotes(DQ), Opts) -> set_prolog_flag(double_quotes, DQ) ; true ),
    (   catch(read_term_from_atom(Text, C, []), _, fail),
        code_english(english, C, Ss), code_read(english, Ss, C2),
        C2 =@= C
    ->  R = yes ; R = no ),
    set_prolog_flag(double_quotes, codes),
    forall(member(_-T-N-W, Ops),
           ( catch(op(0, T, N), _, true), forall(member(P0-T0, W), catch(op(P0, T0, N), _, true)) )),
    R == yes.

%% THE DATASET (corpus/cocolog/dataset.tsv, roundtrip.pl's dataset=): a row
%% a predicate, and every 40th row's English, cut into its clauses and read,
%% writes its Cocolog to the letter, and that Cocolog reads as the same
%% clauses -- and so does flow_chan_label/2's, whose clause ends with the
%% atom `?' (through 1.214.0 its full stop made `?.', no token).
dataset :-
    section('the dataset'),
    (   exists_file('corpus/cocolog/dataset.tsv')
    ->  read_file_to_codes('corpus/cocolog/dataset.tsv', Cs),
        atom_codes(A, Cs), atomic_list_concat(Ls0, '\n', A), exclude(==(''), Ls0, Ls),
        length(Ls, NL),
        check('a row a predicate of a tier', NL, 4018),
        findall(L, ( nth0(I, Ls, L), ( I mod 40 =:= 0 ; sub_atom(L, _, _, 0, '\tflow_chan_label/2\t') ; sub_atom(L, _, _, _, '\tflow_chan_label/2\t') ) ), Sample),
        aggregate_all(count, ( member(L, Ls), atomic_list_concat(Fs, '\t', L), last(Fs, N), N \== none, length(Fs, 6) ), NN),
        check('rows with natural English (all but flow\'s three generated tables)', NN, 4015),
        length(Sample, NS),
        include(dataset_row, Sample, Good), length(Good, NG),
        exclude(dataset_row, Sample, Bad),
        forall(member(B, Bad), ( sub_atom(B, 0, 120, _, B1) -> format("     not its Cocolog: ~w~n", [B1]) ; format("     not its Cocolog: ~w~n", [B]) )),
        check('every sampled row\'s English writes its Cocolog', NG, NS)
    ;   format("     (skipped: no corpus/cocolog/dataset.tsv)~n", [])
    ).

dataset_row(Row) :-
    atomic_list_concat([En, Co, _, S, _|_], '\t', Row),
    findall(P-T-N-W, ( cocolog_op(S, P, T, N), findall(P0-T0, current_op(P0, T0, N), W) ), Ops),
    forall(member(P-T-N-_, Ops), catch(op(P, T, N), _, true)),
    (   code_sentences(En, Ss), code_split(Ss, Cls),
        maplist([C, X-T1]>>( code_read(english, C, T1, Ns), code_text(T1, Ns, X) ), Cls, XTs),
        findall(X, member(X-_, XTs), Xs), atomic_list_concat(Xs, ' ', Co),
        findall(T1, member(_-T1, XTs), Terms),
        dataset_terms(Co, Terms0), Terms0 =@= Terms
    ->  R = yes ; R = no ),
    forall(member(_-T-N-W, Ops),
           ( catch(op(0, T, N), _, true), forall(member(P0-T0, W), catch(op(P0, T0, N), _, true)) )),
    R == yes.

%% The row's Cocolog read as Cocolog: the clauses its English says.
dataset_terms(Co, Ts) :-
    tmp_file(dataset, F),
    open(F, write, O), write(O, Co), nl(O), close(O),
    open(F, read, In), dataset_read(In, Ts), close(In),
    delete_file(F).

dataset_read(In, Ts) :-
    read_term(In, T, []), ( T == end_of_file -> Ts = [] ; Ts = [T|Ts1], dataset_read(In, Ts1) ).

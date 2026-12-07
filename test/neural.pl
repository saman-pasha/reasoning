%% library(reasoning/neural) -- the network that reads English into the IR:
%% the pure half (tokens, copy candidates, the IR as a prefix sequence and
%% back, the split, the vocabularies) on any box, and where library(torch)
%% answers, the shipped model (neural.rows) read back and held to its
%% held-out lines.
%%
%%     cocolog -s test/neural.pl        from this repository's root
%%
%% The network section is a SECTION, not the case: where a tensor cannot be
%% made it says so, indented, and the pure half still decides.

:- use_module('test/prelude.pl').
:- use_module(library(reasoning/typology)).
:- use_module(library(reasoning/neural)).

main :-
    typology_load(english),
    tokens, candidates, linear, split, vocabulary, code_text, network,
    checks_done.

%% ---- the code kind of text (since 1.215.0) -----------------------------------------

%% English that holds Cocolog's names: a name, a quoted atom and a run of
%% symbols each one token, each offering itself; a compound a c(N) and its
%% name a leaf, so a predicate held out of training can be copied; a
%% variable '$nr_var'(Name) and back. The kind is put back after.
code_text :-
    section('the code kind of text'),
    neural_code_tokens('with_local_clauses(A) holds if \'$store_mute\' holds and A =.. [x|L], 12.', T1),
    check('names, quoted atoms and symbols whole', T1,
          [with_local_clauses, '(', 'A', ')', holds, if, '\'$store_mute\'', holds, and, 'A', =.., '[', x, '|', 'L', ']', ',', '12', '.']),
    neural_code_candidates('\'$store_mute\'', C1),
    check('a quoted atom offers the atom', C1, [slot('$store_mute', 4)]),
    neural_code_candidates('12', C2),
    check('a number offers the number and its text', C2, [slot(12, 6), slot('12', 2)]),
    nb_setval('$nr_text', code),
    T = (p('$nr_var'('A')) :- q('$nr_var'('A'), [b])),
    neural_linear(T, Seq),
    check('a code clause as a sequence', Seq,
          [c(2), a(:-), c(1), a(p), f('$nr_var', 1), a('A'), c(2), a(q), f('$nr_var', 1), a('A'), l(1), a(b)]),
    neural_linear(T2, Seq),
    check('and back', T2, T),
    nb_setval('$nr_text', english).

%% ---- the tokens -----------------------------------------------------------------

tokens :-
    section('tokens'),
    neural_tokens('He bought his brother\'s business.', T1),
    check('a possessive stays in its word, the stop is a token', T1, ['He', bought, his, 'brother\'s', business, '.']),
    neural_tokens('A store-bought cake, "fresh"!', T2),
    check('an inner hyphen stays, quotes and marks are tokens', T2, ['A', 'store-bought', cake, ',', '"', fresh, '"', '!']).

%% ---- the candidates a token offers a copy ---------------------------------------------

candidates :-
    section('candidates'),
    neural_candidates(bought, C1), atoms(C1, A1),
    check('bought offers itself and buy, the irregular verb', A1, [bought, buy]),
    neural_candidates(teeth, C2), atoms(C2, A2),
    check('teeth offers tooth, the irregular plural', A2, [teeth, tooth]),
    neural_candidates(goats, C3), atoms(C3, A3), yes_no(memberchk(goat, A3), G3),
    check('goats offers goat', G3, yes),
    neural_candidates('He', C4), atoms(C4, A4),
    check('a capital offers itself and its lower case', A4, ['He', he]),
    neural_candidates(running, C5), atoms(C5, A5), yes_no(( nth0(I5, A5, run), I5 =< 1 ), G5),
    check('running offers run before what the typology does not know', G5, yes),
    neural_candidates('.', C6),
    check('a mark offers nothing', C6, []),
    findall(L, ( member(W, [leaves, studied, hopped, 'brother\'s', men]), neural_candidates(W, C), length(C, L) ), Ls),
    max_list(Ls, Max), yes_no(Max =< 4, G7),
    check('never more than four', G7, yes).

atoms(Slots, As) :- findall(A, member(slot(A, _), Slots), As).

%% ---- the IR as a prefix sequence ------------------------------------------------------

linear :-
    section('linear'),
    IR1 = clause(smile, past, pos, pron(3, sg, m), none, [adv(shyly)]),
    neural_linear(IR1, S1),
    check('a compound is its name and arity, a list its length, a leaf a(X)', S1,
          [f(clause, 6), a(smile), a(past), a(pos), f(pron, 3), a(3), a(sg), a(m), a(none), l(1), f(adv, 1), a(shyly)]),
    neural_linear(B1, S1), yes_no(B1 =@= IR1, G1),
    check('and back', G1, yes),
    IR2 = rel(np(cat, sg, def, []), clause(chase, past, pos, X, gap(X), [])),
    neural_linear(IR2, S2), neural_linear(B2, S2), yes_no(B2 =@= IR2, G2),
    check('a variable met twice is one variable back', G2, yes),
    yes_no(memberchk(v(0), S2), G2b),
    check('and v(0) in the sequence', G2b, yes),
    neural_linear([], S3), check('the empty list is l(0)', S3, [l(0)]),
    neural_pairs('lexicon/prose-read.tsv', Ps),
    findall(x, ( member(_-IR, Ps), neural_linear(IR, Sq), \+ ( neural_linear(R, Sq), R =@= IR ) ), Bad),
    length(Ps, NP), yes_no(NP > 20000, Big),
    check('over 20 000 pairs in the read file', Big, yes),
    check('every IR of the read file goes to its sequence and back', Bad, []).

%% ---- the split ---------------------------------------------------------------------------

split :-
    section('split'),
    neural_pairs('lexicon/prose-read.tsv', Ps),
    neural_split(Ps, Tr, Dv, Te), neural_split(Ps, Tr2, _, _),
    findall(S, member(S-_, Tr), Ss1), findall(S, member(S-_, Tr2), Ss2),
    check('deterministic', Ss2, Ss1),
    length(Ps, N), length(Dv, ND), length(Te, NT), length(Tr, NTr),
    Sum is NTr + ND + NT, check('every pair in one part', Sum, N),
    FT is NT / N, FD is ND / N,
    yes_no(( FT > 0.04, FT < 0.06 ), GT), check('about 5 % to test', GT, yes),
    yes_no(( FD > 0.015, FD < 0.035 ), GD), check('about 2.5 % to the dev set', GD, yes),
    findall(S, ( member(S-_, Te), memberchk(S-_, Tr) ), Both),
    check('no test sentence trained on', Both, []).

%% ---- the vocabularies ----------------------------------------------------------------------

vocabulary :-
    section('vocabulary'),
    neural_pairs('lexicon/prose-read.tsv', Ps),
    length(Sub, 400), append(Sub, _, Ps),
    nr_build_vocab(Sub, vocab(_, _, TokA, TokList, _)),
    TokList = [P, S, U, C|_],
    check('the four specials first', [P, S, U, C], [pad, start, unk, copy]),
    ( get_assoc(f(clause, 6), TokA, _) -> G = yes ; G = no ),
    check('clause/6 is a token of 400 pairs', G, yes).

%% ---- the network -------------------------------------------------------------------------------

network :-
    section('network'),
    (   catch(( T := zeros([1]), tensor_free(T) ), _, fail)
    ->  network_checks, code_network_checks
    ;   format("     (skipped: no tensors here -- library(torch) needs libtorch)~n", [])
    ).

%% THE CODE MODEL, code.rows (since 1.216.0), read back by
%% neural_code_pretrained/1 and held to clauses of predicates it never saw
%% (corpus/cocolog/clauses.tsv's test set, whole predicates).
code_network_checks :-
    (   exists_file('code.rows')
    ->  neural_code_pretrained(M),
        neural_pairs('corpus/cocolog/clauses.tsv', Ps), neural_split(Ps, _, _, Test),
        length(Sub, 100), append(Sub, _, Test),
        neural_evaluate(M, Sub, report(Ex, Co, N)),
        format("     100 test clauses of unseen predicates: exact ~4f, complete ~4f~n", [Ex, Co]),
        check('100 test clauses', N, 100),
        yes_no(Co >= 0.95, GC), check('one complete term for nearly every clause', GC, yes),
        yes_no(Ex >= 0.35, GE), check('exact on 35 % of the test clauses or more', GE, yes),
        neural_pretrained(_)
    ;   format("     (skipped: no code.rows -- tools/neural/train.pl -- text=code writes it)~n", [])
    ).

%% THE SHIPPED MODEL, neural.rows, as tools/neural/train.pl wrote it, read
%% back by neural_pretrained/1 and held to the test lines it never saw.
network_checks :-
    (   exists_file('neural.rows')
    ->  neural_pretrained(M),
        neural_ir(M, 'He smiled shyly.', IR1),
        check('He smiled shyly.', IR1, clause(smile, past, pos, pron(3, sg, m), none, [adv(shyly)])),
        neural_ir(M, 'Zed owns a bicycle.', IR2),
        yes_no(has_atom(bicycle, IR2), G2),
        check('a word no row holds is copied: bicycle', G2, yes),
        neural_pairs('lexicon/prose-read.tsv', Ps), neural_split(Ps, _, _, Test),
        length(Sub, 100), append(Sub, _, Test),
        neural_evaluate(M, Sub, report(Ex, Co, N)),
        format("     100 test lines: exact ~4f, complete ~4f~n", [Ex, Co]),
        check('100 test lines', N, 100),
        yes_no(Co >= 0.99, GC), check('every reading one complete term, but a few', GC, yes),
        yes_no(Ex >= 0.65, GE), check('exact on 65 % of the test lines or more', GE, yes)
    ;   format("     (skipped: no neural.rows -- tools/neural/train.pl writes it)~n", [])
    ).

has_atom(X, X) :- !.
has_atom(X, T) :- compound(T), T =.. [_|As], member(A, As), has_atom(X, A), !.

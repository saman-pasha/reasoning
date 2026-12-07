%% library(reasoning/code) -- a Cocolog clause as IR, and the IR back as the
%% same clause (since 1.213.0; STATUS.md, THE REVERSE-ENGINEERING GOAL).
%%
%% The goal's round trip is Cocolog -> IR -> English -> IR -> Cocolog, the
%% clause that comes back the same term as the one that went in, with
%% English -> IR and IR -> English (typology.pl, the templates, the
%% lexicon) not changed. So the IR this file makes is only what that
%% grammar already writes and reads back to the same IR: one sentence
%% frame, `It holds for N1, N2 and N3.' (clause(hold, present, pos,
%% pron(3, sg, n), none, [pp(for, and([name(N1), name(N2), name(N3)]))])),
%% its negation (`it does not hold'), a rule as `... if it holds for ...'
%% (sub(if, Head, Body)), every name a capitalized NAME, and the empty
%% list `the empty list'. A word the lexicon does not know reads only as
%% such a name, never as a sentence's first word, and a body of two goals
%% joined by `and' reads nothing: so a compound term is a sentence of its
%% own, and each sentence is read alone.
%%
%% A CLAUSE IS SENTENCES. The first says the clause: a fact `It holds for
%% Name, Arg1, ... and ArgN.' (an atom `It holds for Name.'), a rule the
%% same with `if' and its body's goal after it -- `if it does not hold for
%% ...' where the body is \+ G, `if it holds for Call_ and X' where it is a
%% variable. Each compound argument is a VARIABLE of its own there, and a
%% sentence after says what it stands for, in the order they are met:
%%
%%     It holds for Term, B, Name, Arg1, ... and ArgN.     B = Name(Arg1, ...)
%%     It holds for Term, B, List_, E1, ... and EN.         B = [E1, ..., EN]
%%     It holds for Term, B, Cons_, H and T.                B = [H|T], T no list
%%
%% `append([H|T], L, [H|R]) :- append(T, L, R).' is
%%
%%     It holds for Append, A, B and C if it holds for Append, D, B and E.
%%     It holds for Term, A, Cons_, F and D.
%%     It holds for Term, C, Cons_, F and E.
%%
%% THE NAMES. A variable is a capital and a number (A, B, ..., Z but I,
%% which reads as the pronoun, then A1, ...),
%% each in the order the sentences meet them: the clause comes back the
%% same term, its variables in their places, not their names. An atom of a
%% lower-case letter, then letters, digits and `_', is itself with a
%% capital (`must_be' Must_be); any other atom, and one whose capitalized
%% spelling is a variable's (`p' is Atom_p), a marker's (List_, Cons_,
%% Call_) or starts with a prefix below, is
%% `Atom_' and its characters escaped (code_escape/2: a letter or digit
%% itself, `_' doubled, any other character `_' and two hexadecimal
%% digits, past 255 `_u' and six: '$skip_list' Atom__24skip__list). An
%% integer is `Num_' and its digits (`Num_m' for a negative one), a float
%% `Num_f' and its text with `.' p, `-' m, `+' x (1.5e-10 Num_f1p5em10), a
%% string `Str_' and its characters escaped, and a list of codes of
%% printable ASCII (a "..." text under the default double_quotes) `Codes_'
%% and its characters escaped. The markers List_, Cons_ and Call_ stand
%% only where this file puts them; Term is a marker only as the first name
%% of a sentence after the clause's, so `term' is Term.
%%
%% WHAT IS PUBLIC:
%%
%%     code_ir(+Clause, -IRs)          the IRs of a clause, the clause's
%%                                     sentence first
%%     code_clause(+IRs, -Clause)      the clause the IRs say
%%     code_clause(+IRs, -Clause, -Names)
%%                                     and Name=Var for each variable, named
%%                                     as the IRs name it (A, B, ...)
%%     code_english(+Lang, +Clause, -Sentences)
%%                                     each IR written by typology_write/3
%%     code_read(+Lang, +Sentences, -Clause)
%%                                     each sentence read by typology_read/3,
%%                                     the clause they say
%%     code_read(+Lang, +Sentences, -Clause, -Names)
%%     code_split(+Sentences, -Clauses)  the sentences of several clauses cut
%%                                     into each clause's (a list a clause)
%%     code_sentences(+Text, -Sentences) a text of these sentences, one space
%%                                     between two, cut into them (each
%%                                     starts `It holds for' and no name
%%                                     holds `. ')
%%     code_text(+Clause, +Names, -Text)   the clause written as the dataset
%%                                     writes it: quoted, its variables
%%                                     named, `Head :- Body', and a full
%%                                     stop (` .' after a symbol character,
%%                                     which would join it: `B = ? .')
%%     code_escape(?Codes, ?Escaped)   the escape of a name's characters
%%
%% ONE TEXT, SEVERAL CLAUSES: a sentence after a clause's says a compound,
%% and starts `It holds for Term,'; a clause's own sentence never does --
%% a predicate named `term' is Atom_term where its clause's sentence
%% starts -- so the sentences of a whole predicate cut into its clauses
%% where a sentence starts otherwise (code_split/2).

:- module(code, [code_ir/2, code_clause/2, code_clause/3, code_english/3, code_read/3,
                 code_read/4, code_split/2, code_sentences/2, code_text/3, code_escape/2]).

:- use_module(library(reasoning/typology)).

%% ---- Cocolog into IR ---------------------------------------------------------

code_ir(Clause0, IRs) :-
    copy_term(Clause0, Clause),
    cd_main(Clause, Main, Defs, []),
    maplist([def(P, Items), D]>>cd_hold([name('Term'), P|Items], pos, D), Defs, DIRs),
    IRs = [Main|DIRs],
    term_variables(IRs, Vs),
    cd_name_vars(Vs, 0).

cd_main(Clause, _, _, _) :- var(Clause), !, fail.
cd_main((H :- B), sub(if, HC, BC), D0, D) :- !,
    callable(H),
    cd_head(H, HIs, D0, D1), cd_hold(HIs, pos, HC),
    cd_body(B, BC, D1, D).
cd_main(H, HC, D0, D) :-
    callable(H),
    cd_head(H, HIs, D0, D), cd_hold(HIs, pos, HC).

%% A head's items: its name never Term, which starts a sentence of a
%% compound.
cd_head(H, [name(F)|Is], D0, D) :-
    cd_items(H, [name(F0)|Is], D0, D),
    (   F0 == 'Term' -> cd_escaped_atom(term, F) ; F = F0 ).

cd_body(B, C, D, D) :- var(B), !,
    cd_hold([name('Call_'), B], pos, C).
cd_body((\+ G), C, D0, D) :- !,
    (   var(G) -> cd_hold([name('Call_'), G], neg, C), D = D0
    ;   callable(G), cd_items(G, Is, D0, D), cd_hold(Is, neg, C)
    ).
cd_body(B, C, D0, D) :-
    callable(B), cd_items(B, Is, D0, D), cd_hold(Is, pos, C).

cd_hold(Items, Pol, clause(hold, present, Pol, pron(3, sg, n), none, [pp(for, NP)])) :-
    ( Items = [One] -> NP = One ; NP = and(Items) ).

%% A callable term's items: its name, then its arguments.
cd_items(T, [name(F)], D, D) :- atom(T), !, cd_atom(T, F).
cd_items(T, [name(F)|NPs], D0, D) :-
    compound(T), compound_name_arity(T, N, A), A > 0,
    T =.. [N|As], cd_atom(N, F),
    cd_args(As, NPs, D0, D).

cd_args([], [], D, D).
cd_args([A|As], [NP|NPs], D0, D) :- cd_arg(A, NP, D0, D1), cd_args(As, NPs, D1, D).

cd_arg(X, X, D, D) :- var(X), !.
cd_arg(X, np(list, sg, def, [empty]), D, D) :- X == [], !.
cd_arg(X, name(F), D, D) :- atom(X), !, cd_atom(X, F).
cd_arg(X, name(F), D, D) :- number(X), !, cd_number(X, F).
cd_arg(X, name(F), D, D) :- string(X), !,
    string_codes(X, Cs), code_escape(Cs, E), atom_concat('Str_', E, F).
cd_arg(X, name(F), D, D) :- cd_codes(X, Cs), !,
    code_escape(Cs, E), atom_concat('Codes_', E, F).
cd_arg(X, P, [def(P, Items)|D0], D) :-
    compound(X), compound_name_arity(X, _, A), A > 0,
    (   is_list(X)
    ->  cd_args(X, NPs, D0, D), Items = [name('List_')|NPs]
    ;   X = [H|T]
    ->  cd_args([H, T], NPs, D0, D), Items = [name('Cons_')|NPs]
    ;   cd_items(X, Items, D0, D)
    ).

%% A list of codes of printable ASCII, one at least.
cd_codes(X, Cs) :-
    is_list(X), X = [_|_], Cs = X,
    forall(member(C, Cs), ( integer(C), C >= 32, C =< 126 )).

cd_name_vars([], _).
cd_name_vars([V|Vs], I) :-
    cd_var_name(I, N), V = name(N),
    I1 is I + 1, cd_name_vars(Vs, I1).

%% The I-th variable's name: A..Z but I, then A1..Z1, ...: `I' alone reads
%% as the pronoun (`It holds for P and I.' reads nothing).
cd_var_name(I, N) :-
    J is I mod 25, K is I // 25,
    sub_atom('ABCDEFGHJKLMNOPQRSTUVWXYZ', J, 1, _, C),
    ( K =:= 0 -> N = C ; atom_concat(C, K, N) ).

cd_var_name_like(N) :-
    atom_codes(N, [C|Ds]), C >= 0'A, C =< 0'Z,
    forall(member(D, Ds), code_type(D, digit)),
    ( Ds = [] -> true ; Ds \= [0'0|_] ).

%% ---- the names -----------------------------------------------------------------

cd_atom(A, F) :-
    atom_codes(A, [C|Cs]),
    C >= 0'a, C =< 0'z,
    forall(member(X, Cs), cd_word_code(X)), !,
    C1 is C - 32, atom_codes(F0, [C1|Cs]),
    (   cd_reserved(F0) -> cd_escaped_atom(A, F) ; F = F0 ).
cd_atom(A, F) :- cd_escaped_atom(A, F).

cd_escaped_atom(A, F) :-
    atom_codes(A, Cs), code_escape(Cs, E), atom_concat('Atom_', E, F).

cd_word_code(X) :- code_type(X, alnum), X < 128, !.
cd_word_code(0'_).

cd_reserved(F) :- cd_var_name_like(F), !.
cd_reserved(F) :- memberchk(F, ['List_', 'Cons_', 'Call_']), !.
cd_reserved(F) :- member(P, ['Atom_', 'Num_', 'Str_', 'Codes_']), sub_atom(F, 0, _, _, P), !.

cd_number(X, F) :- integer(X), !,
    (   X >= 0 -> atom_number(A, X), atom_concat('Num_', A, F)
    ;   Y is -X, atom_number(A, Y), atom_concat('Num_m', A, F)
    ).
cd_number(X, F) :- float(X),
    format(atom(T), '~w', [X]),
    atom_codes(T, Cs), maplist(cd_float_code, Cs, Ms),
    atom_codes(M, Ms), atom_concat('Num_f', M, F).

cd_float_code(0'., 0'p) :- !.
cd_float_code(0'-, 0'm) :- !.
cd_float_code(0'+, 0'x) :- !.
cd_float_code(C, C).

%% code_escape(?Codes, ?Escaped): a letter or a digit of ASCII itself, `_'
%% doubled, any other code `_' and two hexadecimal digits, past 255 `_u'
%% and six.
code_escape(Cs, E) :-
    nonvar(Cs), !,
    phrase(cd_esc(Cs), Es), atom_codes(E, Es).
code_escape(Cs, E) :-
    atom_codes(E, Es), phrase(cd_unesc(Cs), Es).

cd_esc([]) --> [].
cd_esc([C|Cs]) --> cd_esc1(C), cd_esc(Cs).

cd_esc1(C) --> { code_type(C, alnum), C < 128 }, !, [C].
cd_esc1(0'_) --> !, "__".
cd_esc1(C) --> { C < 256 }, !, "_", cd_hex(2, C).
cd_esc1(C) --> "_u", cd_hex(6, C).

cd_hex(N, C) --> { format(codes(Hs), '~16r', [C]), length(Hs, L), P is N - L, P >= 0, length(Zs, P), maplist(=(0'0), Zs) }, Zs, Hs.

cd_unesc([]) --> [].
cd_unesc([0'_|Cs]) --> "__", !, cd_unesc(Cs).
cd_unesc([C|Cs]) --> "_u", !, cd_hexn(6, C), cd_unesc(Cs).
cd_unesc([C|Cs]) --> "_", !, cd_hexn(2, C), cd_unesc(Cs).
cd_unesc([C|Cs]) --> [C], cd_unesc(Cs).

cd_hexn(N, C) --> { length(Hs, N) }, Hs, { atom_codes(A, [0'0, 0'x|Hs]), atom_number(A, C) }.

%% ---- IR into Cocolog -----------------------------------------------------------

code_clause(IRs, Clause) :-
    code_clause(IRs, Clause, _).

code_clause([Main|Defs], Clause, Names) :-
    findall(P-Items, ( member(D, Defs), cd_hold_items(D, pos, [name('Term'), name(P)|Items]) ), Ps),
    length(Defs, ND), length(Ps, ND),
    cd_main_back(Main, Ps, [], V, Clause),
    reverse(V, V1),
    maplist([N-X, N=X]>>true, V1, Names).

cd_main_back(sub(if, H, B), Ps, V0, V, (Head :- Body)) :- !,
    cd_hold_items(H, pos, HIs), cd_callable_back(HIs, Ps, V0, V1, Head),
    cd_hold_items(B, Pol, BIs),
    (   BIs = [name('Call_'), X]
    ->  cd_item_back(X, Ps, V1, V, G)
    ;   cd_callable_back(BIs, Ps, V1, V, G)
    ),
    ( Pol == neg -> Body = (\+ G) ; Body = G ).
cd_main_back(H, Ps, V0, V, Head) :-
    cd_hold_items(H, pos, HIs), cd_callable_back(HIs, Ps, V0, V, Head).

cd_hold_items(clause(hold, present, Pol0, pron(3, sg, n), none, [pp(for, NP)]), Pol, Items) :-
    Pol = Pol0,
    ( nonvar(NP), NP = and(Items) -> true ; Items = [NP] ).

cd_callable_back([name(F)|Is], Ps, V0, V, T) :-
    atom(F), F \== 'Call_',
    cd_atom_back(F, N),
    (   Is == [] -> T = N, V = V0
    ;   cd_items_back(Is, Ps, V0, V, As), T =.. [N|As]
    ).

cd_items_back([], _, V, V, []).
cd_items_back([I|Is], Ps, V0, V, [X|Xs]) :- cd_item_back(I, Ps, V0, V1, X), cd_items_back(Is, Ps, V1, V, Xs).

cd_item_back(np(list, sg, def, [empty]), _, V, V, []) :- !.
cd_item_back(name(N), Ps, V0, V, X) :- atom(N),
    (   memberchk(N-Items, Ps)
    ->  cd_def_back(N, Items, Ps, V0, V, X)
    ;   cd_var_name_like(N)
    ->  ( memberchk(N-X0, V0) -> X = X0, V = V0 ; V = [N-X|V0] )
    ;   cd_value_back(N, X), V = V0
    ).

%% A defined variable is what its sentence says, each met once: a
%% definition that names itself is no term.
cd_def_back(N, Items, Ps, V0, V, X) :-
    \+ memberchk(N-busy, V0),
    V1 = [N-busy|V0],
    (   Items = [name('List_')|Es] -> cd_items_back(Es, Ps, V1, V2, X)
    ;   Items = [name('Cons_'), H, T] -> cd_items_back([H, T], Ps, V1, V2, [XH, XT]), X = [XH|XT]
    ;   Items = [name(F), _|_], F \== 'List_', F \== 'Cons_' -> cd_callable_back(Items, Ps, V1, V2, X)
    ),
    selectchk(N-busy, V2, V).

cd_value_back(N, X) :- sub_atom(N, 0, _, _, 'Num_'), !,
    sub_atom(N, 4, _, 0, R),
    (   sub_atom(R, 0, 1, _, f)
    ->  sub_atom(R, 1, _, 0, M), atom_codes(M, Ms), maplist(cd_float_back, Ms, Cs),
        atom_codes(T, Cs), atom_number(T, X), float(X)
    ;   sub_atom(R, 0, 1, _, m)
    ->  sub_atom(R, 1, _, 0, D), cd_digits(D), atom_number(D, Y), X is -Y
    ;   cd_digits(R), atom_number(R, X)
    ).
cd_value_back(N, X) :- sub_atom(N, 0, _, _, 'Str_'), !,
    sub_atom(N, 4, _, 0, E), code_escape(Cs, E), string_codes(X, Cs).
cd_value_back(N, X) :- sub_atom(N, 0, _, _, 'Codes_'), !,
    sub_atom(N, 6, _, 0, E), code_escape(X, E), X = [_|_].
cd_value_back(N, X) :- cd_atom_back(N, X).

cd_digits(D) :- atom_codes(D, [C|Cs]), forall(member(X, [C|Cs]), code_type(X, digit)).

cd_float_back(0'p, 0'.) :- !.
cd_float_back(0'm, 0'-) :- !.
cd_float_back(0'x, 0'+) :- !.
cd_float_back(C, C).

cd_atom_back(F, A) :- sub_atom(F, 0, _, _, 'Atom_'), !,
    sub_atom(F, 5, _, 0, E), code_escape(Cs, E), atom_codes(A, Cs).
cd_atom_back(F, A) :-
    \+ cd_reserved(F),
    atom_codes(F, [C|Cs]), C >= 0'A, C =< 0'Z,
    forall(member(X, Cs), cd_word_code(X)),
    C1 is C + 32, atom_codes(A, [C1|Cs]).

%% ---- through English -----------------------------------------------------------

code_english(L, Clause, Sentences) :-
    code_ir(Clause, IRs),
    maplist([IR, S]>>typology_write(L, IR, S), IRs, Sentences).

code_read(L, Sentences, Clause) :-
    code_read(L, Sentences, Clause, _).

code_read(L, Sentences, Clause, Names) :-
    maplist([S, IR]>>once(typology_read(L, S, IR)), Sentences, IRs),
    code_clause(IRs, Clause, Names).

%% code_split(+Sentences, -Clauses): each clause's sentences, its own first.
code_split([], []).
code_split([S|Ss], [[S|Ds]|Cs]) :-
    \+ cd_compound_sentence(S),
    cd_compounds(Ss, Ds, Rest),
    code_split(Rest, Cs).

cd_compounds([S|Ss], [S|Ds], Rest) :- cd_compound_sentence(S), !, cd_compounds(Ss, Ds, Rest).
cd_compounds(Ss, [], Ss).

cd_compound_sentence(S) :- sub_atom(S, 0, _, _, 'It holds for Term, ').

code_text(C, Ns, Text) :-
    Os = [quoted(true), variable_names(Ns), spacing(next_argument)],
    Ps = [priority(1199)|Os],
    (   nonvar(C), C = (H :- B), nonvar(H) -> format(atom(T0), '~W :- ~W', [H, Ps, B, Ps])
    ;   format(atom(T0), '~W', [C, Os])
    ),
    sub_atom(T0, _, 1, 0, Last), char_code(Last, L),
    (   memberchk(L, `#$&*+-./:<=>?@^~\\`) -> atom_concat(T0, ' .', Text)
    ;   atom_concat(T0, '.', Text)
    ).

code_sentences(Text, Ss) :-
    atomic_list_concat(Ps, '. It holds for ', Text),
    cd_sentences(Ps, first, Ss).

cd_sentences([P], W, [S]) :- !, cd_sentence(W, P, S0), S = S0.
cd_sentences([P|Ps], W, [S|Ss]) :-
    cd_sentence(W, P, S1), atom_concat(S1, '.', S),
    cd_sentences(Ps, next, Ss).

cd_sentence(first, P, P).
cd_sentence(next, P, S) :- atom_concat('It holds for ', P, S).

%% tools/answer/support.pl -- how well the answer loop's checks tell a true
%% sentence from a false one, and how well a noun the calls left finds its
%% sense (since 1.232.0; library(reasoning/answer)).
%%
%%     COCOLOG_LIBRARY="$(dirname "$PWD"):$PWD/../cocolog/library" \
%%         ../cocolog/cocolog -s tools/answer/support.pl -- [FILE]
%%
%% FILE is tools/answer/support.txt unless named: `+ S' a true sentence,
%% `- S' a false one, `~ N | S | W' a noun, a sentence that names it and a
%% word the sense's gloss should have. Each sentence is read and checked
%% as the loop checks a model's sentence (aq_check/4): the kind it gets
%% (checked, supported, kind, core, model, or dropped by a tool) is
%% counted for the true and the false sentences apart, and every false
%% sentence a check holds is named. Each noun's sense is chosen as the
%% loop chooses one for a noun the calls left (the fitting sense, the
%% ranked one in common use, the related one) and held to its word.

:- use_module(library(reasoning/typology)).
:- use_module(library(reasoning/expand)).
:- use_module(library(reasoning/answer)).

main :-
    current_prolog_flag(argv, [_|Args]),
    ( Args = [F|_] -> true ; F = 'tools/answer/support.txt' ),
    typology_load(english), expand_set(lang, english),
    read_file_to_codes(F, Cs), atom_codes(Text, Cs),
    atomic_list_concat(Lines0, '\n', Text),
    exclude([L]>>( L == '' ; sub_atom(L, 0, 1, _, '#') ), Lines0, Lines),
    findall(S-K, ( member(L, Lines), sub_atom(L, 0, 2, _, '+ '), sub_atom(L, 2, _, 0, S), sp_kind(S, K) ), Ts),
    findall(S-K, ( member(L, Lines), sub_atom(L, 0, 2, _, '- '), sub_atom(L, 2, _, 0, S), sp_kind(S, K) ), Fs),
    sp_report('true sentences', Ts),
    sp_report('false sentences', Fs),
    format("false sentences a check holds:~n"),
    forall(( member(S-K, Fs), sp_held(K) ), format("  ~w  (~w)~n", [S, K])),
    format("true sentences no check holds:~n"),
    forall(( member(S-K, Ts), \+ sp_held(K) ), format("  ~w  (~w)~n", [S, K])),
    findall(R, ( member(L, Lines), sub_atom(L, 0, 2, _, '~ '), sub_atom(L, 2, _, 0, R0), sp_sense(R0, R) ), Rs),
    length(Rs, NR), include([r(_, _, ok, _)]>>true, Rs, Ok), length(Ok, NOk),
    include([r(_, _, none, _)]>>true, Rs, No), length(No, NNo),
    format("nouns: ~w, the sense with its word ~w, none chosen ~w~n", [NR, NOk, NNo]),
    forall(member(r(N, How, V, G), Rs), format("  ~w: ~w ~w  ~w~n", [N, V, How, G])).

sp_kind(S, K) :-
    (   catch(typology_read(english, S, C), _, fail)
    ->  (   catch(answer:aq_check(store_fact, C, S, V), _, fail) -> sp_name(V, K) ; K = model )
    ;   K = unread
    ).

sp_name(agrees(_), checked) :- !.
sp_name(disagrees(_), dropped) :- !.
sp_name(reversed(_, _), dropped) :- !.
sp_name(kind(_), kind) :- !.
sp_name(supported, supported) :- !.
sp_name(core(_), core) :- !.
sp_name(_, model).

sp_held(K) :- memberchk(K, [checked, supported, kind, core]).

sp_report(Label, SKs) :-
    length(SKs, N),
    format("~w: ~w~n", [Label, N]),
    forall(member(K, [checked, supported, kind, core, model, dropped, unread]),
           ( aggregate_all(count, member(_-K, SKs), C), C > 0 -> format("  ~w ~w~n", [K, C]) ; true )).

%% A noun's sense as the loop chooses one for a noun the calls left.
sp_sense(R0, r(N, How, V, G)) :-
    atomic_list_concat(Ps, '|', R0), maplist([P, Q]>>(answer:aq_trim(P, Q)), Ps, [N, S, W]),
    answer:aq_senses(N, Ss),
    findall(definition(N, I, G0), member(sense(I, _, _, _, G0, _), Ss), Defs0),
    answer:aq_rank_defs(Defs0, [], Defs),
    answer:aq_words(S, Ctx),
    format(atom(Q), 'What is ~w?', [N]),
    (   answer:aq_fitting_def(Defs, Q, Ctx, G) -> How = fitting
    ;   Defs = [definition(W0, I0, G0)|_], answer:aq_tagged(W0, I0) -> How = ranked, G = G0
    ;   answer:aq_related_def(Defs, Q, Ctx, G) -> How = related
    ;   How = none, G = ''
    ),
    (   How == none -> V = none ; sub_atom(G, _, _, _, W) -> V = ok ; V = wrong ).

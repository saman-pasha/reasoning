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
%% (checked, supported, object, example, kind, core, model, or dropped by
%% a tool) is counted for the true and the false sentences apart, the
%% sentences held whole apart from those held by their core alone (`not
%% the rest'), and every false sentence a check holds is named. Each
%% noun's sense is chosen as the loop chooses one for a noun the calls
%% left (aq_left_sense/7: the expander's first three senses and all of
%% them, the sentence and its claim) and held to its word. Since 1.233.0
%% the file has lines held out (written before that version's changes)
%% and false sentences whose core is true. Since 1.234.0 the word of a
%% noun's line may be several with `/' between (each will do), the kind
%% chain is counted, and there are two samples more that a language
%% model wrote (tools/answer/sample.pl): support2.txt, read while
%% 1.234.0's rules were made, and support3.txt, HELD OUT and measured
%% once. A version's number to believe is a sample's that no rule of it
%% has seen: make a new one (sample.pl -- the earlier files) before the
%% changes of a version are measured. Since 1.235.0 a sentence is read as
%% the loop reads it (answer:aq_read/3: the reader's claim, or the plain
%% clause where the reader missed it), and support4.txt is that version's
%% held-out sample. Since 1.236.0 the argument `second' after the file
%% asks the model's second opinion of the sentences no check holds whole
%% (sp_second/2), and support5.txt is that version's held-out sample.
%% Since 1.237.0 `second' sends every sentence but one a tool proved,
%% dropped or could not read, as the loop does: the ones a check holds
%% are counted apart, and a false sentence a check holds that the second
%% opinion calls false is the loop's `disputed'. With
%% REASON_LIVE_JUDGE_MODEL in the environment the second opinion is
%% another model's (answer.pl's header). A line `! S' is a sentence that
%% the LOOP damaged when it wrote a model's true sentence again
%% (tools/answer/earnest.pl): counted apart from the true and the false.
%% Since 1.242.0 a sentence the reader cannot read whole is read by its
%% head as the loop reads it (answer:aq_read_head/4): kind `head' where a
%% check holds the head (the loop's head(Kind, Head): that part only),
%% model where none does, dropped where a check denies it. Since 1.243.0
%% a head that says all that its sentence says (a comma put in a list)
%% has its claim's own kind, and a sentence of two parts that `or' joins
%% (answer:aq_read_either/3) is kind `either' where a check holds one
%% part whole, dropped where a check denies every part, model else.
%% Since 1.245.0 kind `units' is a number of units that WordNet's
%% definitions of the units give (answer.pl's units(Path)), a check that
%% holds whole; and the second opinion's list names each sentence once.

:- use_module(library(reasoning/typology)).
:- use_module(library(reasoning/expand)).
:- use_module(library(reasoning/answer)).

main :-
    current_prolog_flag(argv, [_|Args0]),
    ( selectchk(second, Args0, Args) -> Second = on ; Args = Args0, Second = off ),
    ( Args = [F|_] -> true ; F = 'tools/answer/support.txt' ),
    typology_load(english), expand_set(lang, english),
    read_file_to_codes(F, Cs), atom_codes(Text, Cs),
    atomic_list_concat(Lines0, '\n', Text),
    exclude([L]>>( L == '' ; sub_atom(L, 0, 1, _, '#') ), Lines0, Lines),
    findall(S-K, ( member(L, Lines), sub_atom(L, 0, 2, _, '+ '), sub_atom(L, 2, _, 0, S), sp_kind(S, K) ), Ts),
    findall(S-K, ( member(L, Lines), sub_atom(L, 0, 2, _, '- '), sub_atom(L, 2, _, 0, S), sp_kind(S, K) ), Fs),
    findall(S-K, ( member(L, Lines), sub_atom(L, 0, 2, _, '! '), sub_atom(L, 2, _, 0, S), sp_kind(S, K) ), Ds),
    sp_report('true sentences', Ts),
    sp_report('false sentences', Fs),
    ( Ds == [] -> true ; sp_report('damaged sentences', Ds) ),
    (   Second == on
    ->  sp_second('true sentences', Ts), sp_second('false sentences', Fs), sp_second('damaged sentences', Ds)
    ;   true
    ),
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
    (   catch(answer:aq_read(english, S, C), _, fail)
    ->  (   catch(answer:aq_check(store_fact, C, S, V), _, fail) -> sp_name(V, K) ; K = model )
    ;   catch(answer:aq_read_either(english, S, TCs), _, fail)
    ->  findall(Kp, ( member(Tp-Cp, TCs),
                      ( catch(answer:aq_check(store_fact, Cp, Tp, Vp), _, fail) -> sp_name(Vp, Kp) ; Kp = model ) ),
                Ks),
        (   member(Kh, Ks), memberchk(Kh, [checked, supported, object, example, chain, units, kind]) -> K = either
        ;   forall(member(Kd, Ks), Kd == dropped) -> K = dropped
        ;   K = model
        )
    ;   catch(answer:aq_read_head(english, S, S1, C1, How), _, fail)
    ->  (   catch(answer:aq_check(store_fact, C1, S1, V1), _, fail) -> sp_name(V1, K1) ; K1 = model ),
        (   memberchk(K1, [model, dropped]) -> K = K1 ; How == same -> K = K1 ; K = head )
    ;   K = unread
    ).

sp_name(agrees(_), checked) :- !.
sp_name(disagrees(_), dropped) :- !.
sp_name(reversed(_, _), dropped) :- !.
sp_name(kind(_), kind) :- !.
sp_name(supported, supported) :- !.
sp_name(core(_), core) :- !.
sp_name(object(_), object) :- !.
sp_name(example(_), example) :- !.
sp_name(chain(_), chain) :- !.
sp_name(units(_), units) :- !.
sp_name(_, model).

sp_held(K) :- memberchk(K, [checked, supported, object, example, chain, units, kind, either, core, head]).

sp_report(Label, SKs) :-
    length(SKs, N),
    format("~w: ~w~n", [Label, N]),
    forall(member(K, [checked, supported, object, example, chain, units, kind, either, core, head, model, dropped, unread]),
           ( aggregate_all(count, member(_-K, SKs), C), C > 0 -> format("  ~w ~w~n", [K, C]) ; true )),
    aggregate_all(count, ( member(_-K, SKs), sp_held(K), K \== core, K \== head ), W),
    aggregate_all(count, member(_-core, SKs), Co),
    aggregate_all(count, member(_-head, SKs), He),
    format("  held whole ~w, held by its core alone ~w, by its head alone ~w~n", [W, Co, He]).

%% THE SECOND OPINION (since 1.236.0; the argument `second' after the
%% file): the sentences are sent to the model as the loop sends them
%% (answer:aq_judge/2), twenty-five a call, and its true, false and unsure
%% are counted. Since 1.237.0 every sentence goes but one a tool proved,
%% dropped or could not read, and the ones a check holds whole are
%% counted apart from the others. It wants a model (lesson 13's header)
%% or the replies in the cache.
sp_second(Label, SKs0) :-
    findall(S-K, ( member(S-K, SKs0), \+ memberchk(K, [checked, dropped, unread]) ), SKs),
    findall(S, member(S-_, SKs), Ss),
    (   Ss == [] -> true
    ;   catch(answer:aq_model_ready, _, fail)
    ->  sp_batches(Ss, Bs),
        findall(S-V, ( member(B, Bs), once(answer:aq_judge(B, Vs)), member(S-V, Vs) ), SVs0),
        list_to_set(SVs0, SVs),
        ( answer:aq_judge_who(other) -> Who = 'another model' ; Who = 'the same model' ),
        sp_second_line(Label, Who, 'no check holds whole', [model, core, head], SKs, SVs),
        sp_second_line(Label, Who, 'a check holds whole', [supported, object, example, chain, units, kind], SKs, SVs),
        forall(( member(S-V, SVs), sp_second_odd(Label, V), memberchk(S-K, SKs) ),
               format("  ~w  (~w; ~w)~n", [S, V, K]))
    ;   format("second opinion, ~w: no model~n", [Label])
    ).

sp_second_line(Label, Who, What, Kinds, SKs, SVs) :-
    findall(S, ( member(S-K, SKs), memberchk(K, Kinds) ), Ss),
    length(Ss, N),
    (   N =:= 0 -> true
    ;   aggregate_all(count, ( member(S, Ss), memberchk(S-true, SVs) ), NT),
        aggregate_all(count, ( member(S, Ss), memberchk(S-false, SVs) ), NF),
        aggregate_all(count, ( member(S, Ss), memberchk(S-unsure, SVs) ), NU),
        NN is N - NT - NF - NU,
        format("second opinion (~w), ~w ~w: ~w; true ~w, false ~w, unsure ~w, no line ~w~n",
               [Who, Label, What, N, NT, NF, NU, NN])
    ).

%% The lines to look at: a true sentence not called true, a false one not
%% called false, and every damaged one.
sp_second_odd('true sentences', V) :- V \== true.
sp_second_odd('false sentences', V) :- V \== false.
sp_second_odd('damaged sentences', _).

sp_batches([], []) :- !.
sp_batches(Ss, [B|Bs]) :-
    length(Ss, N), K is min(25, N), length(B, K), append(B, Rest, Ss),
    sp_batches(Rest, Bs).

%% A noun's sense as the loop chooses one for a noun the calls left.
sp_sense(R0, r(N, How, V, G)) :-
    atomic_list_concat(Ps, '|', R0), maplist([P, Q]>>(answer:aq_trim(P, Q)), Ps, [N, S, W]),
    answer:aq_senses(N, Ss),
    findall(definition(N, I, G0), member(sense(I, _, _, _, G0, _), Ss), Defs0),
    answer:aq_rank_defs(Defs0, [], All),
    findall(D, ( member(D, Defs0), D = definition(_, I, _), I =< 3 ), Defs3), answer:aq_rank_defs(Defs3, [], Defs),
    answer:aq_words(S, Ctx),
    format(atom(Q), 'What is ~w?', [N]),
    (   catch(answer:aq_read(english, S, C0), _, fail) -> C = C0 ; C = none ),
    (   answer:aq_left_sense(Defs, All, Q, Ctx, s(S, C), How, G) -> true ; How = none, G = '' ),
    atomic_list_concat(Alts0, '/', W), maplist([P1, Q1]>>(answer:aq_trim(P1, Q1)), Alts0, Alts),
    (   How == none -> V = none ; member(A, Alts), sub_atom(G, _, _, _, A) -> V = ok ; V = wrong ).

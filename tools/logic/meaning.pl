%% tools/logic/meaning.pl -- does each answer's IR read its sentence
%% right? A model is asked, some lines a call, and its verdict kept once a
%% line and an IR (since 1.190.0).
%%
%%     COCOLOG_LIBRARY="$(dirname "$PWD"):$PWD/../cocolog/library" \
%%         ../cocolog/cocolog -s tools/logic/meaning.pl -- \
%%             [answers=lexicon/prose-live.pl] [out=lexicon/prose-meaning.pl]
%%             [from=I] [to=J] [batch=N] [budget=D] [price=IN/OUT] [dry]
%%
%% The numbers and nouns check (tools/logic/live.pl's recheck) sees the
%% words of an IR, not their roles: a compound noun read as a relative
%% clause (`For years tobacco companies have contended ...' read as the
%% tobacco that companies have) writes back the same words, and passes.
%% This tool asks a model, the reader of meaning the check is not: each
%% answer of ANSWERS (a file tools/logic/live.pl's export= writes) whose
%% sentence has an IR -- the IR the library reads the line into, the saved
%% one first -- is sent with its IR, batch=N lines a call (40 unless
%% named), and the model names the lines whose IR reads the sentence
%% wrong, and why. Each line's verdict is a fact of OUT,
%%
%%     reason_live_meaning(english, Sentence, IRText, yes)
%%     reason_live_meaning(english, Sentence, IRText, no(Why))
%%
%% IRText the IR as text (its variables lettered), so a verdict holds for
%% the IR it was given, and a line asked again with another IR is checked
%% again. A line OUT has a verdict for, with the same IR, is not sent: a
%% run in parts, or stopped, goes on where it was. Lines I to J (from 1)
%% of the answers with an IR, in the file's order. budget=D stops before a
%% call once the calls have cost D dollars, at IN and OUT dollars a million
%% tokens (4/20 unless named; a token written to the API's cache at 1.25
%% times IN, one read at a tenth). dry prints the first call's text and
%% asks nothing. The model is live mode's (library(reasoning/live):
%% REASON_LIVE_KEY, REASON_LIVE_MODEL, ...), each reply kept in the reply
%% cache (cache/), so a run asked again replays with no call.

:- use_module(library(reasoning/reason)).
:- use_module(library(reasoning/typology)).
:- use_module(library(reasoning/logic)).
:- use_module(library(reasoning/live)).

:- dynamic('$mn_done'/2).

main :-
    current_prolog_flag(argv, [_|Args]),
    mn_arg(Args, 'answers=', 'lexicon/prose-live.pl', In),
    mn_arg(Args, 'out=', 'lexicon/prose-meaning.pl', Out),
    mn_num(Args, 'from=', 1, From),
    mn_num(Args, 'to=', inf, To),
    mn_num(Args, 'batch=', 40, B),
    mn_num(Args, 'budget=', inf, Bud),
    ( member(PA, Args), atom_concat('price=', PV, PA), atomic_list_concat([I0, O0], '/', PV)
    -> atom_number(I0, PIn), atom_number(O0, POut) ; PIn = 4, POut = 20 ),
    mn_load(In),
    mn_done_load(Out),
    typology_load(english),
    reason_set_mode(static),
    findall(S, ( reason_live_asked(english, S, live(F, _, _, _)), F \== none ), Ss0),
    findall(S, ( nth1(K, Ss0, S), K >= From, ( To == inf -> true ; K =< To ) ), Ss1),
    findall(it(S, IR, IRt), ( member(S, Ss1), mn_ir(S, IR, IRt), \+ '$mn_done'(S, IRt) ), Items),
    length(Ss1, NS), length(Items, NI),
    format("lines with an IR ~d, not checked yet ~d, ~d a call~n", [NS, NI, B]),
    flush_output,
    (   memberchk(dry, Args)
    ->  mn_first(B, Items, Batch, _),
        mn_system(Sys), mn_user(Batch, User),
        format("== system~n~w~n== user~n~w~n", [Sys, User])
    ;   reason_live_stats_reset,
        mn_batches(Items, B, Out, Bud-PIn-POut, 1, 0-0, Yes-No),
        mn_price(PIn, POut, Calls, Dollars),
        format("checked: right ~d, wrong ~d; calls ~d, $~4f~n", [Yes, No, Calls, Dollars])
    ).

mn_arg(Args, P, D, V) :- ( member(A, Args), atom_concat(P, V, A) -> true ; V = D ).
mn_num(Args, P, D, V) :- ( member(A, Args), atom_concat(P, V0, A), atom_number(V0, V1) -> V = V1 ; V = D ).

mn_load(In) :-
    open(In, read, S, [encoding(utf8)]),
    call_cleanup(mn_read(S), close(S)).
mn_read(S) :-
    read_term(S, T, []),
    ( T == end_of_file -> true ; assertz(T), mn_read(S) ).

%% the verdicts OUT holds: each line and IR once
mn_done_load(Out) :-
    (   exists_file(Out)
    ->  open(Out, read, S, [encoding(utf8)]),
        call_cleanup(mn_done_read(S), close(S))
    ;   true
    ).
mn_done_read(S) :-
    read_term(S, T, []),
    (   T == end_of_file -> true
    ;   ( T = reason_live_meaning(_, Snt, IRt, _) -> assertz('$mn_done'(Snt, IRt)) ; true ),
        mn_done_read(S)
    ).

%% the line's IR, the one the library reads it into (the saved IR first)
mn_ir(S, IR, IRt) :-
    catch(call_with_inference_limit(once(typology_read(english, S, IR)), 60000000, R), _, fail),
    R \== inference_limit_exceeded,
    mn_ir_text(IR, IRt).

mn_ir_text(IR, IRt) :-
    copy_term(IR, C), numbervars(C, 0, _),
    format(atom(IRt), '~W', [C, [quoted(true), numbervars(true)]]).

mn_first(N, Xs, F, R) :- length(Xs, L), ( L =< N -> F = Xs, R = [] ; length(F, N), append(F, R, Xs) ).

mn_batches([], _, _, _, _, C, C) :- !.
mn_batches(_, _, _, Bud-PIn-POut, K, C, C) :-
    mn_price(PIn, POut, _, D), D >= Bud, !,
    format("call ~d: not asked, the budget is spent ($~4f)~n", [K, D]).
mn_batches(Items, B, Out, Budget, K, Y0-N0, C) :-
    mn_first(B, Items, Batch, Rest),
    mn_system(Sys), mn_user(Batch, User),
    (   catch(lv_ask(meaning, Sys, User, Reply), _, fail),
        mn_json(Reply, J), lv_get(J, wrong, Ws), is_list(Ws)
    ->  length(Batch, NB),
        findall(N-Why, ( member(W, Ws), lv_get(W, n, N), integer(N), N >= 1, N =< NB,
                         ( lv_get(W, why, Why0), atom(Why0) -> Why = Why0 ; Why = '' ) ), NWs),
        open(Out, append, O, [encoding(utf8)]),
        forall(nth1(N, Batch, it(S, _, IRt)),
               (   ( memberchk(N-Why, NWs) -> V = no(Why) ; V = yes ),
                   format(O, "~q.~n", [reason_live_meaning(english, S, IRt, V)])
               )),
        close(O),
        length(NWs, NNo), NYes is NB - NNo,
        Y1 is Y0 + NYes, N1 is N0 + NNo,
        mn_price(4, 20, _, D),
        format("call ~d: right ~d, wrong ~d ($~4f at 4/20)~n", [K, NYes, NNo, D]),
        flush_output,
        K1 is K + 1,
        mn_batches(Rest, B, Out, Budget, K1, Y1-N1, C)
    ;   format("call ~d: no verdicts (no reply, or one that is no JSON): stopped~n", [K]),
        C = Y0-N0
    ).

mn_price(PIn, POut, Calls, Dollars) :-
    reason_live_stats(St),
    memberchk(calls-Calls, St), memberchk(prompt_tokens-PT, St), memberchk(completion_tokens-CT, St),
    memberchk(cache_write_tokens-CW, St), memberchk(cache_read_tokens-CR, St),
    Dollars is (PT * PIn + CW * PIn * 1.25 + CR * PIn * 0.1 + CT * POut) / 1000000.

mn_user(Batch, User) :-
    findall(Line, ( nth1(N, Batch, it(S, _, IRt)),
                    format(atom(Line), '~d. ~w~n   IR: ~w', [N, S, IRt]) ), Lines),
    atomic_list_concat(Lines, '\n', Text),
    format(atom(User), '== The lines ==~n~w', [Text]).

mn_system(Sys) :-
    lv_ty_shapes(Shapes),
    mn_system_text(S0),
    atomic_list_concat([S0, '\n\n', Shapes], Sys).

mn_system_text('You check the readings of a rule-based translator. It reads an English sentence into an IR: one Prolog term that says who does what to whom, which word goes with which, the tense, the negation and the quantifiers. Each line below is a sentence and the IR the translator has for it. Say for each line whether the IR reads the sentence right.

An IR is WRONG where a reader of the sentence would take it to say another thing:
- a word in another role: the subject read as the object, a verb read as a noun or a noun as a verb, an adjective said of the wrong noun, an adposition phrase on the wrong word;
- a compound noun read as something else ("tobacco companies have contended" read as "the tobacco that companies have"), or two words read as a compound that are not one;
- a clause read as a relative clause, a question or a command that is none, or the other way round;
- a negation, a quantifier (every, no, any, some, all) or a tense that the sentence does not have, or that the IR leaves out;
- a word of the sentence read in a sense that does not fit it there (a noun of another meaning, a verb of another meaning).

An IR is RIGHT though:
- a meaning is the English base word in lower case (a noun in the singular, a verb in its base form), and a meaning of several words is joined by _;
- the IR has a shape for each kind of phrase (the list below), and some words are said by the shape (an article by the determiner, `to\' by inf, `of\' by of, a relative pronoun by rel);
- an unsaid subject is pron(3,sg,zero), or pron(2,...) in a command;
- an idiom may be read word by word where the IR keeps every word in a role a reader could give it;
- adjectives, adverbs and adjuncts may stand in another order;
- an IR may read a plainer restatement of the sentence: someone (qp(some,person)) for an unsaid doer, it for a thing the sentence names later, the sentence said as two clauses -- where the parts say together what the sentence says. Where they say more or less, it is wrong (what someone believed, wanted or said, read as a fact of its own).

Answer with one JSON object and nothing else, listing ONLY the lines whose IR is wrong, each with its number and a short reason that names the wrong part:
{"wrong": [{"n": 3, "why": "tobacco companies is a compound noun (the subject), not tobacco with a relative clause"}]}
If every IR is right: {"wrong": []}').

%% The reply's JSON: the whole of it (lv_json/2), or where a reply gives
%% one answer and then another (`Correction, full answer:'), the last
%% object that begins {"wrong".
mn_json(Reply, J) :-
    (   lv_json(Reply, J0), lv_get(J0, wrong, _)
    ->  J = J0
    ;   atom(Reply),
        findall(B, sub_atom(Reply, B, _, _, '{"wrong"'), Bs), Bs \== [],
        max_list(Bs, B0),
        sub_atom(Reply, B0, _, 0, Tail),
        lv_json(Tail, J)
    ).

%% tools/logic/live.pl -- the sentences the library does not read, asked
%% of a model some at a time, each answer kept once (since 1.180.0).
%%
%%     COCOLOG_LIBRARY="$(dirname "$PWD"):$PWD/../cocolog/library" \
%%         ../cocolog/cocolog --embed KB -s tools/logic/live.pl -- \
%%             [FILE] [from=I] [to=J] [batch=N] [lang=L] [price=IN/OUT] [report]
%%             [export=OUT] [import=IN] [again=LOG,LOG...] [tools [max=N] [budget=D]]
%%             [cache=LOG,LOG...] [recheck [dry=yes] [meaning=FILE]]
%%             [refused [none=yes] [max=N] [budget=D]]
%%
%% FILE is lexicon/prose-unread.tsv unless named (tools/logic/split.pl
%% writes it): a sentence a line, anything after a tab passed by. Lines I
%% to J (from 1; all unless named) of language L (english unless named)
%% are read in live mode, batch=N sentences in one call of the model (10
%% unless named), by library(reasoning/live)'s reason_live_typology/2:
%% the template rows of the words no table has, the IR and the Cocolog,
%% each kept where it reads and writes back. A sentence the store has an
%% answer for (reason_live_asked/3) is passed by, so a store asks each
%% sentence once however often the tool runs; under `--embed KB' (or the
%% server) the answers are written into the store when the process ends,
%% so a run of the lines in parts keeps each part's. The model is live
%% mode's (REASON_LIVE_KEY, REASON_LIVE_MODEL, ...), or a test's stub.
%%
%% A sentence the grammar reads into an IR level 2 has a Cocolog for is
%% not sent and nothing is saved for it (each batch line counts them).
%% Prints a line a batch, then the counts of the lines: answered (the IR
%% from the grammar, the rows, the model, or none; the Cocolog from level
%% 2, the model, or none), the calls and tokens of this process, and their
%% price in dollars at IN and OUT dollars a million input and output tokens
%% (2/10 unless named). `report' asks nothing: it counts what the store
%% holds for the lines, and writes each answered line, the sentence, the
%% IR's and the Cocolog's sources, and the two texts written back, to the
%% output. export=OUT writes every answer the store holds, of any
%% sentence -- reason_live_row/2, reason_live_ir/3, reason_live_code/3 and
%% reason_live_asked/3 facts -- to OUT, a term a line, and asks nothing
%% (after import=IN where both are named); import=IN reads such
%% a file into the store, each sentence's answers where the store has no
%% answer for the sentence, the part it has more of where the store has
%% one (an IR, a Cocolog; since 1.181.0), and each row where the store does not have it,
%% and asks nothing: so stores filled apart, a process each, become one.
%% again=LOG,... (since 1.181.0) asks nothing either: LOG is a log of an
%% earlier run (REASON_LIVE_LOG's file), and the replies in it are checked
%% again with what the store and the code have now -- the rows of every
%% reply first, kept as a run keeps them, then for each line whose answer
%% has no IR or no Cocolog the last reply that names its sentence; an
%% answer is replaced where the new one has more (an IR, a Cocolog). A
%% line the grammar now reads with its Cocolog, by the rows, is answered
%% so.
%% tools (since 1.181.0) asks each line whose answer has no IR (or that
%% has no answer) ONCE MORE, alone, in a conversation where the grammar is
%% the model's tools (library(reasoning/live)'s reason_live_typology_tools/3:
%% read, write, rows, answer; REASON_LIVE_TURNS calls at most, 8 unless
%% set), and keeps its answer where it has more. A line a line; max=N
%% asks the first N such lines, budget=D stops before a line once the
%% calls have cost D dollars.
%% cache=LOG,... (since 1.183.0) asks nothing and touches no store: each
%% turn of the tool conversations a log holds (its `tools' rounds) is
%% filed in the reply cache (reason_api_cache_file/3) under the request
%% this code sends for it -- the model REASON_LIVE_MODEL names, its
%% REASON_LIVE_MAX_TOKENS, this code's system text and tools
%% (lv_tools_body/7), and the messages the log gives, turn by turn -- the
%% reply its content blocks, marked `rebuilt' (a log keeps no usage). A
%% turn whose file is there is passed by. Use it only with a log a run
%% of the same system text and tools wrote, and with that run's model and
%% limit: the request is the run's only then.
%% recount (since 1.183.0), with import= or export=, asks nothing: each
%% answer of the lines is made to say what the path gives, the text, the
%% IR, the Cocolog -- its Cocolog level 2's from the IR the store reads
%% the line into, or none; a Cocolog the model wrote stays a reference
%% (reason_live_code/3, logic_reference/3), and is counted as none. An
%% answer with no IR whose sentence has a saved IR (since 1.186.0, when
%% typology_read/4 asks the saved IR first) takes it, its source `saved';
%% one with neither that the grammar reads now takes the grammar's IR, its
%% source `grammar' (since 1.189.0).
%% recheck (since 1.187.0), with import= or export=, asks nothing: each
%% answer of the lines whose IR the model gave is held to the checks a new
%% answer passes now (the numbers and the nouns of the sentence, live.pl's
%% lv_ty_ir_kept/5), and one that fails loses its IR and says none, so
%% `tools' asks it again; dry=yes only says which fail, and why.
%% recheck's meaning=FILE (since 1.190.0) takes tools/logic/meaning.pl's
%% verdicts too: an answer whose IR a reader of meaning refused loses it,
%% the IR kept as refused (reason_live_refused/4), so the grammar's reading
%% passes it by. refused (since 1.190.0) asks those lines again in
%% batches, each item saying what was refused and why (none=yes: every
%% line with no IR).
%% lexicon/prose-live.pl is such a file: the answers of the 2 883 lines of
%% lexicon/prose-unread.tsv, which import=lexicon/prose-live.pl puts into
%% a store with no call.

:- use_module(library(reasoning/reason)).
:- use_module(library(reasoning/typology)).
:- use_module(library(reasoning/logic)).
:- use_module(library(reasoning/live)).

main :-
    current_prolog_flag(argv, [_|Args]),
    lt_args(Args, o('lexicon/prose-unread.tsv', 1, inf, 10, english, 2, 10, ask), o(F, From, To, B, L, PIn, POut, Mode)),
    read_file_to_codes(F, Codes), atom_codes(Text, Codes),
    atomic_list_concat(Lines0, '\n', Text),
    exclude(==(''), Lines0, Lines1),
    findall(S, ( nth1(I, Lines1, Line), I >= From, ( To == inf -> true ; I =< To ),
                 atomic_list_concat([S|_], '\t', Line) ), Ss),
    (   lt_cache_arg(Args, Logs)
    ->  lt_cache(Args, Logs)
    ;   lt_import_arg(Args, In)
    ->  lt_import(In),
        ( memberchk(recheck, Args) -> lt_recheck(Args, Ss) ; true ),
        ( memberchk(recount, Args) -> lt_recount(Args, Ss) ; true )
    ;   lt_again_arg(Args, Logs)
    ->  lt_again(Args, Ss, Logs)
    ;   lt_export_arg(Args, _)
    ->  ( memberchk(recheck, Args) -> lt_recheck(Args, Ss) ; true ),
        ( memberchk(recount, Args) -> lt_recount(Args, Ss) ; true )
    ;   lt_main(Args, F, Ss, B, L, PIn, POut, Mode)
    ),
    (   lt_export_arg(Args, Out) -> lt_export(Out) ; true ).

lt_main(Args, _, Ss, B, L, PIn, POut, Mode) :-
    typology_load(L),
    (   Mode == report
    ->  lt_report(L, Ss, yes)
    ;   Mode == refused
    ->  reason_set_mode(live),
        reason_live_stats_reset,
        ( memberchk('none=yes', Args) -> Any = yes ; Any = no ),
        findall(S, ( member(S, Ss), reason_live_asked(L, S, live(none, _, _, _)),
                     ( Any == yes -> true ; once(reason_live_refused(L, S, _, _)) ) ), Open0),
        ( member(MA, Args), atom_concat('max=', MV, MA), atom_number(MV, Mx) -> lt_first(Mx, Open0, Open, _) ; Open = Open0 ),
        ( member(BA, Args), atom_concat('budget=', BV, BA), atom_number(BV, Bud) -> true ; Bud = inf ),
        length(Open, NO),
        format("lines with a refused IR and none now ~d, asked again ~d a call~n", [NO, B]),
        flush_output,
        lt_refused_batches(Open, B, L, 1, Bud-PIn-POut),
        reason_set_mode(static),
        lt_report(L, Ss, no),
        lt_price(PIn, POut, Calls, Dollars),
        include(lt_has_ir(L), Open, Got), length(Got, NG),
        format("an IR now for ~d of ~d; calls ~d, $~4f~n", [NG, NO, Calls, Dollars])
    ;   Mode == tools
    ->  reason_set_mode(live),
        reason_live_stats_reset,
        findall(S, ( member(S, Ss), \+ ( reason_live_asked(L, S, live(F, _, _, _)), F \== none ) ), Open0),
        ( member(MA, Args), atom_concat('max=', MV, MA), atom_number(MV, Mx) -> lt_first(Mx, Open0, Open, _) ; Open = Open0 ),
        ( member(BA, Args), atom_concat('budget=', BV, BA), atom_number(BV, Bud) -> nb_setval('$lt_budget', Bud-PIn-POut) ; nb_setval('$lt_budget', none) ),
        length(Open, NO),
        format("lines with no IR ~d, each asked alone with the grammar as tools~n", [NO]),
        flush_output,
        foldl(lt_tools_one(L), Open, 0-1, NT-_),
        reason_set_mode(static),
        lt_report(L, Ss, no),
        lt_price(PIn, POut, Calls, Dollars),
        lt_stat(agent_turns, Turns),
        format("an IR now for ~d of ~d; calls ~d (turns ~d), $~4f~n", [NT, NO, Calls, Turns, Dollars])
    ;   reason_set_mode(live),
        reason_live_stats_reset,
        exclude(lt_asked(L), Ss, Open),
        length(Ss, NS), length(Open, NO),
        format("lines ~d, not asked yet ~d, ~d a call~n", [NS, NO, B]),
        flush_output,
        lt_batches(Open, B, L, 1),
        reason_set_mode(static),
        lt_report(L, Ss, no),
        reason_live_stats(St),
        memberchk(calls-Calls, St), memberchk(prompt_tokens-PT, St), memberchk(completion_tokens-CT, St),
        memberchk(typology_read-NRead, St),
        lt_price(PIn, POut, _, Dollars),
        lt_stat(cache_write_tokens, CW), lt_stat(cache_read_tokens, CR),
        format("read by the grammar with their Cocolog, so not asked: ~d~n", [NRead]),
        format("calls ~d, input tokens ~d (cache written ~d, read ~d), output tokens ~d, $~4f~n", [Calls, PT, CW, CR, CT, Dollars])
    ).

lt_import_arg(Args, In) :- member(A, Args), atom_concat('import=', In, A), !.
lt_cache_arg(Args, Logs) :- member(A, Args), atom_concat('cache=', V, A), !, atomic_list_concat(Logs, ',', V).

%% recheck (since 1.187.0): each answer of the lines whose IR the model
%% gave (its own, its rewrite's reading, or a saved one) held to the
%% checks a new answer has to pass now (library(reasoning/live)'s
%% lv_ty_ir_kept/5: the numbers and the nouns are the sentence's); an
%% answer that fails loses its IR and says none, so `tools' asks it again.
%% Prints each, and why. dry=yes says them and changes nothing.
lt_recheck(Args, Ss) :-
    lt_args(Args, o(x, 1, inf, 10, english, 2, 10, ask), o(_, _, _, _, L, _, _, _)),
    typology_load(L),
    reason_set_mode(static),
    ( memberchk('dry=yes', Args) -> Dry = yes ; Dry = no ),
    foldl(lt_recheck_one(L, Dry), Ss, 0-0, NC-NF),
    format("rechecked ~d answers with the model's IR: ~d fail~n", [NC, NF]),
    (   member(MA, Args), atom_concat('meaning=', MF, MA)
    ->  lt_meaning(L, Dry, MF, Ss)
    ;   true
    ).

lt_recheck_one(L, Dry, S, C0-F0, C-F) :-
    (   reason_live_asked(L, S, live(Src, _, _, _)),
        memberchk(Src, [model, rewrite, saved]),
        reason_live_ir(L, S, IR)
    ->  C is C0 + 1,
        (   lv_ty_limit(typology_write(L, IR, TW)),
            lv_ty_ir_kept(L, S, TW, IR, Why), Why \== ok
        ->  F is F0 + 1,
            format("FAIL ~w\t~w\t~w~n", [S, Src, Why]),
            (   Dry == yes
            ->  true
            ;   retractall(reason_live_ir(L, S, _)),
                retractall(reason_live_asked(L, S, _)),
                assertz(reason_live_asked(L, S, live(none, none, '', '')))
            )
        ;   F = F0
        )
    ;   C = C0, F = F0
    ).

%% THE MEANING CHECK'S VERDICTS (since 1.190.0), recheck's meaning=FILE:
%% FILE holds tools/logic/meaning.pl's verdicts, and an answer whose IR --
%% the one the store reads the line into, of any source -- has a verdict
%% no(Why) for that IR loses it: the IR is kept as refused
%% (reason_live_refused/4, which typology_read/4 passes by), a saved one
%% is taken back, and the answer says none, so `tools' asks the line
%% again, and recount takes the grammar's next reading, if any. dry=yes
%% only says which. A verdict overruled(no(Why), Reason) (since 1.191.0, a
%% refusal withdrawn by hand, with the reason) refuses nothing.
lt_meaning(L, Dry, File, Ss) :-
    open(File, read, In, [encoding(utf8)]),
    call_cleanup(lt_meaning_read(In, L, Nos), close(In)),
    list_to_assoc(Nos, No),
    foldl(lt_meaning_one(L, Dry, No), Ss, 0-0, NC-NR),
    format("checked the meaning of ~d answers' IRs: ~d refused~n", [NC, NR]).

lt_meaning_read(In, L, Nos) :-
    read_term(In, T, []),
    (   T == end_of_file
    ->  Nos = []
    ;   T = reason_live_meaning(L, S, IRt, no(Why)), atom(IRt)
    ->  Nos = [(S-IRt)-Why|Nos1], lt_meaning_read(In, L, Nos1)
    ;   lt_meaning_read(In, L, Nos)
    ).

lt_meaning_one(L, Dry, No, S, C0-R0, C-R) :-
    (   reason_live_asked(L, S, live(Src, _, _, _)), Src \== none,
        lt_limit(typology_read(L, S, IR))
    ->  C is C0 + 1,
        lt_ir_text(IR, IRt),
        (   get_assoc(S-IRt, No, Why)
        ->  R is R0 + 1,
            format("REFUSED ~w\t~w\t~w~n", [S, Src, Why]),
            (   Dry == yes
            ->  true
            ;   ( reason_live_refused(L, S, R1, _), R1 =@= IR -> true ; assertz(reason_live_refused(L, S, IR, Why)) ),
                retractall(reason_live_ir(L, S, _)),
                retractall(reason_live_asked(L, S, _)),
                assertz(reason_live_asked(L, S, live(none, none, '', '')))
            )
        ;   R = R0
        )
    ;   C = C0, R = R0
    ).

%% an IR as text, its variables lettered: tools/logic/meaning.pl's key
lt_ir_text(IR, IRt) :-
    copy_term(IR, C), numbervars(C, 0, _),
    format(atom(IRt), '~W', [C, [quoted(true), numbervars(true)]]).

%% recount (since 1.183.0): each answer of the lines made to say what the
%% path gives -- the IR the store reads the line into, and the Cocolog
%% level 2 makes from THAT IR, or none (live(F, logic|none, ...)); a
%% Cocolog the model wrote stays a reference (reason_live_code/3), no
%% translation. Counts the answers, the IRs, the Cocologs from the IR, and
%% the lines logic_read/3 gives a Cocolog for.
lt_recount(Args, Ss) :-
    lt_args(Args, o(x, 1, inf, 10, english, 2, 10, ask), o(_, _, _, _, L, _, _, _)),
    typology_load(L),
    reason_set_mode(static),
    foldl(lt_recount_one(L), Ss, c(0, 0, 0, 0, 0), c(NA, NI, NC, NR, NCh)),
    format("recounted ~d answers: an IR ~d, a Cocolog from the IR ~d (logic_read/3 ~d); answers changed ~d~n",
           [NA, NI, NC, NR, NCh]).

%% A line's read is the library's, the grammar's reading else the saved
%% IR; a text the grammar does not read can cost it more than live mode's
%% 4 000 000 inferences before the saved IR answers (365 of the 2 883
%% lines did), so a recount allows 60 000 000.
lt_limit(G) :-
    catch(call_with_inference_limit(once(G), 60000000, R), _, fail),
    R \== inference_limit_exceeded.

%% An answer with no IR whose sentence has a saved IR (since 1.186.0, when
%% typology_read/4 asks a saved IR first) takes it, its source `saved':
%% the source it had is not kept once an answer says none. One with no
%% saved IR that the grammar reads now (since 1.189.0: `Don't be late for
%% church.', once the copula's command was taught) takes the grammar's.
lt_recount_one(L, S, c(A0, I0, C0, R0, H0), c(A, I, C, R, H)) :-
    (   reason_live_asked(L, S, Old), Old = live(F0, _, T10, _)
    ->  A is A0 + 1,
        (   F0 == none, reason_live_ir(L, S, _)
        ->  F = saved, ( lv_ty_limit(typology_read(L, S, IR0)), lv_ty_limit(typology_write(L, IR0, T1)) -> true ; T1 = '' )
        ;   F0 == none, lt_limit(typology_read(L, S, IR0))
        ->  F = grammar, ( lv_ty_limit(typology_write(L, IR0, T1)) -> true ; T1 = '' )
        ;   F = F0, T1 = T10
        ),
        (   F \== none, lt_limit(typology_read(L, S, IR))
        ->  I is I0 + 1, F1 = F, T11 = T1,
            (   lv_ty_logic_any(IR, U)
            ->  Code = logic, C is C0 + 1,
                ( lv_ty_limit(logic_write(L, U, T2)) -> true ; T2 = '' )
            ;   Code = none, T2 = '', C = C0
            )
        ;   %% no IR the library reads back: none, though an IR is saved
            %% (reason_live_ir/3 stays, and reads again once the grammar
            %% fails sooner or reads the line)
            I = I0, C = C0, F1 = none, T11 = '', Code = none, T2 = ''
        ),
        ( lt_limit(logic_read(L, S, _)) -> R is R0 + 1 ; R = R0 ),
        New = live(F1, Code, T11, T2),
        (   New == Old
        ->  H = H0
        ;   H is H0 + 1,
            retractall(reason_live_asked(L, S, _)),
            assertz(reason_live_asked(L, S, New))
        )
    ;   A = A0, I = I0, C = C0, R = R0, H = H0
    ).

%% cache=LOG,...: each logged turn of a tool conversation filed in the
%% reply cache under the request that asked it.
lt_cache(Args, Logs) :-
    lt_args(Args, o(x, 1, inf, 10, english, 2, 10, ask), o(_, _, _, _, L, _, _, _)),
    typology_load(L),
    lv_model(Model),
    lv_url(anthropic, Url),
    lv_int('REASON_LIVE_MAX_TOKENS', 8000, Max),
    lv_ty_system_tools(Sys),
    lv_tools_defs(Tools),
    findall(Turns, ( member(Log, Logs), lt_log_turns(Log, Turns) ), Tss),
    append(Tss, Turns),
    foldl(lt_cache_turn(c(Url, Model, Max, Sys, Tools)), Turns, s(none, [], [], 0, 0, 0), s(_, _, _, NF, NT, NB)),
    format("turns ~d: filed ~d, there already ~d, passed by ~d~n", [NF + NT + NB, NF, NT, NB]).

%% S-T-Prompt-Reply of each `tools' round of a log, in its order
lt_log_turns(Log, Turns) :-
    read_file_to_codes(Log, Cs), atom_codes(T, Cs),
    atomic_list_concat([_|Rounds], '== round tools ', T),
    findall(S-N-P-R, ( member(Rd, Rounds),
                       atomic_list_concat([Head, Rest0], '\n-- prompt\n', Rd),
                       atomic_list_concat(Parts, ' turn ', Head), append(SParts, [NT], Parts),
                       atomic_list_concat(SParts, ' turn ', S), atom_number(NT, N),
                       atomic_list_concat([P, R0|_], '\n-- reply\n', Rest0),
                       atomic_list_concat([R|_], '\n\n', R0) ), Turns).

%% s(Sentence, Messages, Blocks, Filed, There, Passed): the conversation so
%% far -- the messages the last turn sent and the blocks it got back
lt_cache_turn(C, S-N-P-R, s(S0, Msgs0, Bl0, F0, T0, B0), s(S1, Msgs1, Bl1, F, T, B)) :-
    C = c(Url, Model, Max, Sys, Tools),
    (   N == 1
    ->  Msgs = [json([role-user, content-P])]
    ;   S == S0, Msgs0 \== [],
        atom_codes(P, PC), catch(json_parse(PC, Res), _, fail), is_list(Res)
    ->  append(Msgs0, [json([role-assistant, content-Bl0]), json([role-user, content-Res])], Msgs)
    ;   Msgs = none
    ),
    atom_codes(R, RC),
    (   Msgs \== none, catch(json_parse(RC, Blocks), _, fail), is_list(Blocks)
    ->  lv_tools_body(Url, Model, Max, Sys, Tools, Msgs, Body),
        json_codes(Body, Codes),
        (   reason_api_cache_file(Url, Codes, File)
        ->  (   exists_file(File)
            ->  F = F0, T is T0 + 1
            ;   ( memberchk(json(BP), Blocks), memberchk(type-tool_use, BP) -> SR = tool_use ; SR = end_turn ),
                json_codes(json([content-Blocks, stop_reason-SR, rebuilt-'a run log, tools/logic/live.pl cache=']), Kept),
                reason_api_cache_put(File, Kept),
                F is F0 + 1, T = T0
            ),
            B = B0
        ;   F = F0, T = T0, B is B0 + 1
        ),
        S1 = S, Msgs1 = Msgs, Bl1 = Blocks
    ;   F = F0, T = T0, B is B0 + 1, S1 = none, Msgs1 = [], Bl1 = []
    ).
lt_again_arg(Args, Logs) :- member(A, Args), atom_concat('again=', V, A), !, atomic_list_concat(Logs, ',', V).

%% again=LOG,...: the logged replies checked again, no call.
lt_again(Args, Ss, Logs) :-
    lt_args(Args, o(x, 1, inf, 10, english, 2, 10, ask), o(_, _, _, _, L, _, _, _)),
    typology_load(L),
    reason_set_mode(static),
    findall(Items-As, ( member(Log, Logs), lt_log_pair(Log, User-Reply),
                        catch(lv_json(Reply, J), _, fail), lv_get(J, sentences, As), is_list(As),
                        lt_log_items(User, Items) ), Pairs),
    length(Pairs, NP),
    retractall('$lt_reply'(_, _)),
    forall(( member(Items-As, Pairs), member(N-S-_, Items), member(A, As), lv_get(A, n, N) ),
           ( retractall('$lt_reply'(S, _)), assertz('$lt_reply'(S, A)) )),
    retractall('$lt_cand'(_, _)),
    forall(( member(Log, Logs), lt_tools_cand(Log, S, A) ), assertz('$lt_cand'(S, A))),
    aggregate_all(count, '$lt_cand'(_, _), NCand),
    format("tries of the tool conversations ~d~n", [NCand]),
    findall(R-W, ( member(Items-As, Pairs),
                   member(N-_-Us, Items), member(A, As), lv_get(A, n, N),
                   lv_get(A, rows, Rs), is_list(Rs), member(Rj, Rs),
                   lv_ty_row(L, Us, Rj, R, W) ), RWs0),
    list_to_set(RWs0, RWs1),
    include(lv_ty_row_new, RWs1, RWs),
    with_local_clauses(forall(member(R-_, RWs), assertz(R))),
    lv_ty_remake(L),
    partition(lv_ty_row_holds(L), RWs, Kept, Dropped),
    with_local_clauses(forall(member(R-_, Dropped), ignore(retract(R)))),
    lv_ty_remake(L),
    forall(( member(R-_, Kept), \+ reason_live_row(L, R) ), assertz(reason_live_row(L, R))),
    length(Kept, NK),
    format("replies ~d, rows new and kept ~d~n", [NP, NK]),
    flush_output,
    findall(S, ( member(S, Ss), reason_live_asked(L, S, live(F, C, _, _)), ( F == none ; C == none ) ), Open),
    length(Open, NO),
    format("lines with no IR or no Cocolog ~d~n", [NO]),
    flush_output,
    foldl(lt_again_one(L), Open, 0, Better),
    format("answers with more ~d~n", [Better]).

lt_again_one(L, S, B0, B) :-
    reason_live_asked(L, S, Old),
    lv_ty_items(L, [S], 1, [Item]),
    (   lv_ty_reads(Item)
    ->  Item = item(_, _, IR, _, _, _),
        ( lv_ty_limit(typology_write(L, IR, T1)) -> true ; T1 = '' ),
        (   lv_ty_logic_any(IR, U)
        ->  C = logic, ( lv_ty_limit(logic_write(L, U, T2)) -> true ; T2 = '' )
        ;   C = none, T2 = ''
        ),
        New = live(rows, C, T1, T2)
    ;   findall(A, ( '$lt_reply'(S, A0), lt_renumber(A0, A) ), As1),
        findall(A, '$lt_cand'(S, A), As2),
        append(As1, As2, As),
        As \== []
    ->  lt_again_try(L, S, Item, As, Old, New)
    ;   New = Old
    ),
    (   lt_better(New, Old)
    ->  ( New = live(rows, _, _, _) -> retractall(reason_live_asked(L, S, _)), assertz(reason_live_asked(L, S, New)) ; true ),
        B is B0 + 1
    ;   B = B0
    ).

%% each reply in turn until the answer has an IR
lt_again_try(_, _, _, [], Old, Old).
lt_again_try(L, S, Item, [A|As], Old, New) :-
    findall(X, reason_live_ir(L, S, X), Irs0),
    findall(X, reason_live_code(L, S, X), Cs0),
    (   catch(lv_ty_one(L, Item, [A], [x], New0, _), _, fail) -> true ; New0 = Old ),
    lt_keep(L, S, Old, Irs0, Cs0, New0, Kept),
    (   Kept = live(F, _, _, _), F \== none
    ->  New = Kept
    ;   lt_again_try(L, S, Item, As, Kept, New)
    ).

%% THE TRIES OF A TOOL CONVERSATION (REASON_LIVE_LOG's `tools' rounds): each
%% IR the model wrote and each answer it gave, a reply of the batch's shape
lt_tools_cand(Log, S, A) :-
    read_file_to_codes(Log, Cs), atom_codes(T, Cs),
    atomic_list_concat([_|Rounds], '== round tools ', T),
    member(Rd, Rounds),
    atomic_list_concat([Head|_], '\n', Rd),
    atomic_list_concat(Parts, ' turn ', Head), append(SParts, [_], Parts), atomic_list_concat(SParts, ' turn ', S),
    atomic_list_concat([_, Reply0|_], '\n-- reply\n', Rd),
    atomic_list_concat([Reply|_], '\n\n', Reply0),
    atom_codes(Reply, RC), catch(json_parse(RC, Blocks), _, fail), is_list(Blocks),
    member(B, Blocks), lv_get(B, type, tool_use), lv_get(B, name, Name), lv_get(B, input, In),
    lt_tools_try(Name, In, A).

lt_tools_try(write, In, json([n-1, rows-[], ir-I, cocolog-'', rewrite-''])) :- lv_get(In, ir, I), atom(I).
lt_tools_try(answer, In, json([n-1, rows-[], ir-I, cocolog-C, rewrite-RW])) :-
    ( lv_get(In, ir, I), atom(I) -> true ; I = '' ),
    ( lv_get(In, cocolog, C), atom(C) -> true ; C = '' ),
    ( lv_get(In, rewrite, RW), atom(RW) -> true ; RW = '' ).

:- dynamic('$lt_cand'/2).

%% THE PARTS AN ANSWER HAS ARE KEPT: the IR and the Cocolog each the new
%% answer's where it has one, else the old answer's, and the facts saved
%% with it the same (the new fact the last one saved).
lt_keep(L, S, Old, Irs0, Cs0, New, Kept) :-
    Old = live(OF, OC, OT1, OT2),
    New = live(NF, NC, NT1, NT2),
    findall(X, reason_live_ir(L, S, X), Irs1),
    findall(X, reason_live_code(L, S, X), Cs1),
    (   NF \== none, last(Irs1, NI), \+ memberchk(NI, Irs0) -> KF = NF, KT1 = NT1, KIrs = [NI]
    ;   NF \== none, OF == none -> KF = NF, KT1 = NT1, KIrs = Irs0
    ;   KF = OF, KT1 = OT1, KIrs = Irs0
    ),
    (   NC \== none, last(Cs1, NCo), \+ memberchk(NCo, Cs0) -> KC = NC, KT2 = NT2, KCs = [NCo]
    ;   NC \== none, OC == none -> KC = NC, KT2 = NT2, KCs = Cs0
    ;   KC = OC, KT2 = OT2, KCs = Cs0
    ),
    Kept = live(KF, KC, KT1, KT2),
    retractall(reason_live_ir(L, S, _)), retractall(reason_live_code(L, S, _)),
    forall(member(X, KIrs), assertz(reason_live_ir(L, S, X))),
    forall(member(X, KCs), assertz(reason_live_code(L, S, X))),
    retractall(reason_live_asked(L, S, _)), assertz(reason_live_asked(L, S, Kept)).

%% an answer has more where it has an IR the old has not, or a Cocolog
%% the old has not
lt_better(live(NF, NC, _, _), live(OF, OC, _, _)) :-
    ( NF \== none, OF == none -> true ; NC \== none, OC == none ).

lt_renumber(json(Ps0), json(Ps)) :-
    ( selectchk(n-_, Ps0, Ps1) -> true ; Ps1 = Ps0 ),
    Ps = [n-1|Ps1].

%% the last logged reply that names a sentence
:- dynamic('$lt_reply'/2).

%% the prompts and replies of a log
lt_log_pair(Log, User-Reply) :-
    read_file_to_codes(Log, Cs), atom_codes(T, Cs),
    atomic_list_concat([_|Rounds], '== round typology\n-- prompt\n', T),
    member(Rd, Rounds),
    atomic_list_concat([User, Reply0|_], '\n-- reply\n', Rd),
    ( atomic_list_concat([Reply|_], '\n== round', Reply0) -> true ; Reply = Reply0 ).

%% N-Sentence-Unknown of each item of a prompt: "N. Sentence", then its
%% "Words no table has:" line
lt_log_items(User, Items) :-
    atomic_list_concat(Ls, '\n', User),
    findall(N-S-Us, ( nth1(I, Ls, Line), atomic_list_concat([N0|Rest], '. ', Line), Rest \== [],
                      atom_number(N0, N), integer(N),
                      atomic_list_concat(Rest, '. ', S),
                      I1 is I + 1, nth1(I1, Ls, Next),
                      atom_concat('   Words no table has: ', UT, Next),
                      ( UT == none -> Us = [] ; atomic_list_concat(Us, ', ', UT) ) ), Items).
lt_export_arg(Args, Out) :- member(A, Args), atom_concat('export=', Out, A), !.

%% Every answer the store holds, a term a line, its variables named A,
%% B, ... and a variable it says once `_' (since 1.183.0: a `_G' name
%% a clause says twice is a warning at each load).
lt_export(Out) :-
    open(Out, write, S, [encoding(utf8)]),
    forall(( member(G, [reason_live_row(_, _), reason_live_ir(_, _, _), reason_live_code(_, _, _),
                        reason_live_asked(_, _, _), reason_live_refused(_, _, _, _)]),
             call(G) ),
           \+ \+ ( numbervars(G, 0, _, [singletons(true)]), format(S, "~q.~n", [G]) )),
    close(S),
    aggregate_all(count, reason_live_asked(_, _, _), N),
    format("exported the answers of ~d sentences to ~w~n", [N, Out]).

%% A file of answers into the store: a sentence's, where the store has
%% none for it; a row, where the store does not have it.
lt_import(In) :-
    open(In, read, S, [encoding(utf8)]),
    read_term(S, T0, []),
    lt_import_terms(S, T0, Ts),
    close(S),
    findall(L-X, ( member(reason_live_asked(L, X, _), Ts), \+ reason_live_asked(L, X, _) ), New0),
    sort(New0, New),
    forall(( member(T, Ts), lt_import_take(T, New) ), assertz(T)),
    length(New, NN),
    findall(L-X, ( member(reason_live_asked(L, X, W), Ts), \+ memberchk(L-X, New),
                   reason_live_asked(L, X, W0), lt_better(W, W0) ), More0),
    sort(More0, More),
    forall(member(L-X, More), lt_import_more(L, X, Ts)),
    length(More, NM),
    aggregate_all(count, reason_live_asked(_, _, _), NA),
    format("imported the answers of ~d sentences, and ~d answers with more; the store has ~d~n", [NN, NM, NA]).

%% an imported answer with more (since 1.181.0): each part the import has
%% that the store's has not, with its facts
lt_import_more(L, X, Ts) :-
    reason_live_asked(L, X, live(OF, OC, OT1, OT2)),
    memberchk(reason_live_asked(L, X, live(NF, NC, NT1, NT2)), Ts),
    (   NF \== none, OF == none
    ->  KF = NF, KT1 = NT1, retractall(reason_live_ir(L, X, _)),
        forall(member(reason_live_ir(L, X, I), Ts), assertz(reason_live_ir(L, X, I)))
    ;   KF = OF, KT1 = OT1
    ),
    (   NC \== none, OC == none
    ->  KC = NC, KT2 = NT2, retractall(reason_live_code(L, X, _)),
        forall(member(reason_live_code(L, X, C), Ts), assertz(reason_live_code(L, X, C)))
    ;   KC = OC, KT2 = OT2
    ),
    retractall(reason_live_asked(L, X, _)),
    assertz(reason_live_asked(L, X, live(KF, KC, KT1, KT2))).

lt_import_terms(_, end_of_file, []) :- !.
lt_import_terms(S, T, [T|Ts]) :- read_term(S, T1, []), lt_import_terms(S, T1, Ts).

lt_import_take(reason_live_row(L, R), _) :- !, \+ reason_live_row(L, R).
lt_import_take(reason_live_refused(L, X, I, _), _) :- !, \+ ( reason_live_refused(L, X, I0, _), I0 =@= I ).
lt_import_take(T, New) :-
    T =.. [_, L, X|_],
    memberchk(L-X, New).

lt_args([], O, O).
lt_args([A|As], o(F, Fr, T, B, L, PI, PO, M), O) :-
    (   atom_concat('from=', V, A) -> atom_number(V, X), lt_args(As, o(F, X, T, B, L, PI, PO, M), O)
    ;   atom_concat('to=', V, A) -> atom_number(V, X), lt_args(As, o(F, Fr, X, B, L, PI, PO, M), O)
    ;   atom_concat('batch=', V, A) -> atom_number(V, X), lt_args(As, o(F, Fr, T, X, L, PI, PO, M), O)
    ;   atom_concat('lang=', V, A) -> lt_args(As, o(F, Fr, T, B, V, PI, PO, M), O)
    ;   atom_concat('price=', V, A) -> atomic_list_concat([I0, O0], '/', V), atom_number(I0, I1), atom_number(O0, O1),
        lt_args(As, o(F, Fr, T, B, L, I1, O1, M), O)
    ;   A == report -> lt_args(As, o(F, Fr, T, B, L, PI, PO, report), O)
    ;   A == tools -> lt_args(As, o(F, Fr, T, B, L, PI, PO, tools), O)
    ;   A == refused -> lt_args(As, o(F, Fr, T, B, L, PI, PO, refused), O)
    ;   ( A == recount ; A == recheck ; A == 'dry=yes' ; A == 'none=yes' ) -> lt_args(As, o(F, Fr, T, B, L, PI, PO, M), O)
    ;   ( atom_concat('export=', _, A) ; atom_concat('import=', _, A) ; atom_concat('again=', _, A)
        ; atom_concat('cache=', _, A)
        ; atom_concat('max=', _, A) ; atom_concat('budget=', _, A) ; atom_concat('meaning=', _, A) ) -> lt_args(As, o(F, Fr, T, B, L, PI, PO, M), O)
    ;   lt_args(As, o(A, Fr, T, B, L, PI, PO, M), O)
    ).

lt_asked(L, S) :- reason_live_asked(L, S, _).

lt_batches([], _, _, _).
lt_batches(Ss, B, L, K) :-
    Ss \== [],
    lt_first(B, Ss, Batch, Rest),
    lt_stat(typology_read, R0),
    reason_live_typology(L, Batch),
    lt_stat(typology_read, R1),
    include(lt_asked(L), Batch, Done),
    length(Batch, NB), length(Done, ND0),
    NR is R1 - R0, ND is ND0 + NR,
    format("batch ~d: ~d sentences, ~d answered, ~d of them read by the grammar with no call~n", [K, NB, ND0, NR]),
    flush_output,
    K1 is K + 1,
    (   ND == 0, \+ reason_live_ready
    ->  format("no model to ask: stopped~n", [])
    ;   lt_batches(Rest, B, L, K1)
    ).

%% refused (since 1.190.0): the lines whose answer has no IR and an IR a
%% reader of meaning refused (reason_live_refused/4, recheck's meaning=)
%% asked again in batches, as a first ask asks them (reason_live_
%% typology/2): their answers are taken back first, each item says what
%% was refused and why (live.pl's lv_ty_refused_note/2), and a refused
%% IR is refused again (lv_ty_ir_kept/5). A line the batch leaves with no
%% answer -- the grammar reads it now (its next reading), or no model --
%% takes the grammar's reading, or none. budget=D stops before a batch
%% once the calls have cost D dollars; none=yes takes every line whose
%% answer has no IR, a refused one or not.
lt_refused_batches([], _, _, _, _) :- !.
lt_refused_batches(_, _, _, K, Bud-PIn-POut) :-
    lt_price(PIn, POut, _, D), D >= Bud, !,
    format("batch ~d: not asked, the budget is spent ($~4f)~n", [K, D]).
lt_refused_batches(Ss, B, L, K, Budget) :-
    lt_first(B, Ss, Batch, Rest),
    forall(member(S, Batch), retractall(reason_live_asked(L, S, _))),
    reason_live_typology(L, Batch),
    forall(( member(S, Batch), \+ reason_live_asked(L, S, _) ),
           (   lv_ty_static(L, S, IR), IR \== none
           ->  ( lv_ty_limit(typology_write(L, IR, T1)) -> true ; T1 = '' ),
               assertz(reason_live_asked(L, S, live(grammar, none, T1, '')))
           ;   assertz(reason_live_asked(L, S, live(none, none, '', '')))
           )),
    include(lt_has_ir(L), Batch, Got),
    length(Batch, NB), length(Got, NG),
    format("batch ~d: ~d sentences, an IR now for ~d~n", [K, NB, NG]),
    flush_output,
    K1 is K + 1,
    (   \+ reason_live_ready
    ->  format("no model to ask: stopped~n", [])
    ;   lt_refused_batches(Rest, B, L, K1, Budget)
    ).

lt_has_ir(L, S) :- reason_live_asked(L, S, live(F, _, _, _)), F \== none.

lt_stat(K, V) :- reason_live_stats(St), memberchk(K-V, St).

%% the price of this process's calls: what the host said they cost, where
%% it says (since 1.191.0), else a token written to the cache at 1.25 times
%% the input price, one read from it at a tenth
lt_price(PIn, POut, Calls, Dollars) :-
    lt_stat(calls, Calls), lt_stat(prompt_tokens, PT), lt_stat(completion_tokens, CT),
    lt_stat(cache_write_tokens, CW), lt_stat(cache_read_tokens, CR),
    lt_stat(cost_nanodollars, ND),
    (   ND > 0
    ->  Dollars is ND / 1000000000
    ;   Dollars is (PT * PIn + CW * PIn * 1.25 + CR * PIn * 0.1 + CT * POut) / 1000000
    ).

%% one line asked with the grammar as tools; its answer kept where it has more
lt_tools_one(_, S, N0-K, N0-K) :-
    nb_getval('$lt_budget', Bud-PIn-POut),
    lt_price(PIn, POut, _, D),
    D >= Bud,
    !,
    format("~d. ~w: not asked, the budget is spent~n", [K, S]).
lt_tools_one(L, S, N0-K, N-K1) :-
    K1 is K + 1,
    ( reason_live_asked(L, S, Old) -> true ; Old = live(none, none, '', '') ),
    findall(X, reason_live_ir(L, S, X), Irs0),
    findall(X, reason_live_code(L, S, X), Cs0),
    lt_stat(calls, C0),
    reason_live_typology_tools(L, S, New),
    lt_stat(calls, C1), DC is C1 - C0,
    lt_keep(L, S, Old, Irs0, Cs0, New, _),
    ( New = live(F, _, _, _), F \== none -> N is N0 + 1, V = 'an IR' ; N = N0, V = 'no IR' ),
    format("~d. ~w: ~w (~d calls)~n", [K, S, V, DC]),
    flush_output.

lt_first(N, Xs, Ys, Rest) :-
    (   length(Xs, Len), Len =< N -> Ys = Xs, Rest = []
    ;   length(Ys, N), append(Ys, Rest, Xs)
    ).

%% The counts of the lines' answers; with Each, a line an answered one.
lt_report(L, Ss, Each) :-
    length(Ss, N),
    findall(W, ( member(S, Ss), reason_live_asked(L, S, W) ), Ws),
    length(Ws, NA),
    findall(F, member(live(F, _, _, _), Ws), Fs), msort(Fs, Fs1), clumped(Fs1, FC),
    findall(C, member(live(_, C, _, _), Ws), Cs), msort(Cs, Cs1), clumped(Cs1, CC),
    aggregate_all(count, ( member(live(F1, C1, _, _), Ws), F1 \== none, C1 \== none ), Both),
    aggregate_all(count, reason_live_row(L, _), NR),
    format("lines ~d, answered ~d, with an IR and a Cocolog ~d~n", [N, NA, Both]),
    format("the IR from: ~w~n", [FC]),
    format("the Cocolog from: ~w~n", [CC]),
    format("rows kept: ~d~n", [NR]),
    (   Each == yes
    ->  forall(( member(S, Ss), reason_live_asked(L, S, live(F2, C2, T1, T2)) ),
               format("~w\t~w\t~w\t~w\t~w~n", [S, F2, C2, T1, T2]))
    ;   true
    ).

%% coding/workflow/reply_code.pl -- what every M arm shares (campaign.pl, bench_m.pl,
%% bench_plan_m.pl): the program text in a model's reply, and the name of the model and
%% of its settings for the reports.

:- use_module(library(reasoning/live)).

%% The program of a reply: the first fenced block of the task's language; where no fence
%% names it, the first block with no name; where there are none, the longest block; with
%% no fence at all, the reply. A fence can be indented (its block loses that indent), can
%% be of ~~~, and is closed by a fence of the same mark that is at least as long. A block
%% that begins with `>>>' shows a session with the program, and is no part of it. In
%% Python the program can stand in more than one block: see cb_program_blocks/3.
cb_extract_code(Language0, Reply, Code) :-
    downcase_atom(Language0, Language),
    ( atom(Reply) -> ReplyA = Reply ; atom_string(ReplyA, Reply) ),
    atom_string(ReplyA, S),
    split_string(S, "\n", "\r", Raw),
    findall(A, ( member(X, Raw), atom_string(A, X) ), Lines),
    cb_blocks(Lines, Blocks0),
    findall(block(I, B), ( member(block(I, B), Blocks0), \+ cb_session(B) ), Blocks),
    (   Blocks == []
    ->  Code = ReplyA
    ;   cb_language_names(Language, Names),
        findall(B, ( member(block(I, B), Blocks), memberchk(I, Names) ), Bs1),
        findall(B, member(block('', B), Blocks), Bs2),
        (   Bs1 \== [] -> Bs = Bs1
        ;   Bs2 \== [] -> Bs = Bs2
        ;   findall(L-B, ( member(block(_, B), Blocks), length(B, L) ), Ls0),
            keysort(Ls0, Ls), last(Ls, _-Best), Bs = [Best]
        ),
        cb_program_blocks(Language, Bs, Content),
        atomic_list_concat(Content, '\n', Code0),
        atom_concat(Code0, '\n', Code)
    ).

%% In Python the first block that defines something, and what a later one adds to it: one
%% that defines new names alone is a further part of the program (a helper in a block of
%% its own), and one that has every name so far and more is the program again, whole. No
%% part is a block that defines nothing (an example of use), one that defines a name
%% again (a second version) and one that runs what it defines (a script round the
%% program): joined, they would break a right program.
cb_program_blocks(python, Bs, Content) :-
    append(_, [B|More], Bs), cb_defined(B, Ds), Ds \== [], !,
    cb_more_blocks(More, B, Ds, Content).
cb_program_blocks(_, [B|_], B).

cb_more_blocks([], Content, _, Content).
cb_more_blocks([B|Bs], Kept, Ds0, Content) :-
    cb_defined(B, Ds),
    findall(D, ( member(D, Ds), \+ memberchk(D, Ds0) ), New),
    findall(D, ( member(D, Ds0), \+ memberchk(D, Ds) ), Gone),
    (   ( New == [] ; member(D1, Ds), cb_called(B, D1) ) -> Kept1 = Kept, Ds1 = Ds0
    ;   New == Ds -> append(Kept, B, Kept1), append(Ds0, Ds, Ds1)
    ;   Gone == [] -> Kept1 = B, Ds1 = Ds
    ;   Kept1 = Kept, Ds1 = Ds0
    ),
    cb_more_blocks(Bs, Kept1, Ds1, Content).

%% the names that a block defines at its left edge
cb_defined(Lines, Names) :-
    findall(N, ( member(L, Lines), member(K, ['def ', 'async def ', 'class ']),
                 atom_concat(K, R, L), atom_string(R, RS),
                 split_string(RS, "(:", " \t", [NS|_]), atom_string(N, NS) ), Names).

%% a line at the left edge calls it
cb_called(Lines, N) :-
    atom_concat(N, '(', Call), member(L, Lines), sub_atom(L, 0, _, _, Call), !.

cb_session(B) :-
    member(L, B), atom_codes(L, Cs), cb_indent(Cs, 0, _, Rest), Rest \== [], !,
    append(">>>", _, Rest).

cb_language_names(python, [python, python3, py]) :- !.
cb_language_names(c, [c, h]) :- !.
cb_language_names(cocolog, [cocolog, prolog, pl]) :- !.
cb_language_names(L, [L]).

cb_blocks([], []).
cb_blocks([L|Ls], Blocks) :-
    (   cb_fence(L, Indent, Mark, N, Info)
    ->  cb_block_lines(Ls, Mark-N, Indent, B, Rest),
        Blocks = [block(Info, B)|Bs],
        cb_blocks(Rest, Bs)
    ;   cb_blocks(Ls, Blocks)
    ).

cb_block_lines([], _, _, [], []).
cb_block_lines([L|Ls], Mark-N, Indent, B, Rest) :-
    (   cb_fence(L, _, Mark, N1, ''), N1 >= N
    ->  B = [], Rest = Ls
    ;   cb_dedent(L, Indent, L1),
        B = [L1|Bs],
        cb_block_lines(Ls, Mark-N, Indent, Bs, Rest)
    ).

%% A fence line: its indent, its mark, how many of them (three or more) and its
%% first word in small letters. A line with more backticks after them is code in
%% a sentence, no fence.
cb_fence(L, Indent, Mark, N, Info) :-
    atom_codes(L, Cs),
    cb_indent(Cs, 0, Indent, Rest),
    member(Mark, [0'`, 0'~]),
    append([Mark, Mark, Mark], Cs1, Rest), !,
    cb_skip_marks(Cs1, Mark, 3, N, Cs2),
    \+ ( Mark =:= 0'`, memberchk(0'`, Cs2) ),
    atom_codes(A0, Cs2), downcase_atom(A0, A1), atom_string(A1, S1),
    split_string(S1, " \t{", " \t{}.", [W|_]),
    atom_string(Info, W).

cb_indent([C|Cs], N0, N, Rest) :-
    memberchk(C, [32, 9]), !,
    N1 is N0 + 1,
    cb_indent(Cs, N1, N, Rest).
cb_indent(Cs, N, N, Cs).

cb_skip_marks([M|Cs], M, N0, N, Rest) :- !, N1 is N0 + 1, cb_skip_marks(Cs, M, N1, N, Rest).
cb_skip_marks(Cs, _, N, N, Cs).

cb_dedent(L, N, L1) :-
    atom_codes(L, Cs),
    cb_drop_indent(Cs, N, Cs1),
    atom_codes(L1, Cs1).

cb_drop_indent([C|Cs], N, Out) :-
    N > 0, memberchk(C, [32, 9]), !,
    N1 is N - 1,
    cb_drop_indent(Cs, N1, Out).
cb_drop_indent(Cs, _, Cs).

%% cb_model(-Json): the model whose answers a run reports, and the settings that its
%% questions are sent with (library(reasoning/live)'s). Never the key, and no URL: one
%% can hold a password. `api' is stub where a stub gives the answers and no model is
%% asked, and none where no question can be asked at all.
cb_model(json([api-Api, model-Model, effort-Effort, max_tokens-Max,
               temperature-Temp, reply_format-Form])) :-
    (   reason_live_stub(_, _, _)
    ->  Api = stub, lv_env('REASON_LIVE_MODEL', none, Model)
    ;   lv_configured
    ->  lv_api(Api0), ( lv_local_backend -> Api = local ; Api = Api0 ), lv_model(Model)
    ;   Api = none, Model = none
    ),
    lv_effort('', Effort),
    lv_int('REASON_LIVE_MAX_TOKENS', 8000, Max),
    (   lv_env('REASON_LIVE_TEMPERATURE', '', T0), T0 \== '', atom_number(T0, T)
    ->  Temp = T ; Temp = default ),
    lv_env('REASON_LIVE_JSON_SCHEMA', '', Schema),
    lv_env('REASON_LIVE_JSON', no, J0), downcase_atom(J0, J),
    (   lv_api(anthropic) -> Form = text                  % it is sent no such field
    ;   Schema \== '' -> Form = json_schema
    ;   memberchk(J, [yes, on, true, '1']) -> Form = json_object
    ;   Form = text
    ).

%% The model refused the effort that nobody had named, and was asked without one: so the
%% effort of cb_model/1 is not what it answered with.
cb_effort_refused :-
    lv_env('REASON_LIVE_EFFORT', '', ''), lv_no_efforts(L), lv_model(M), memberchk(_-M, L), !.

%% One line of it for a report; Refused is @(true) where the effort was refused.
cb_model_text(json(Ps), _, 'none: no model is set, so no question can be asked') :-
    memberchk(api-none, Ps), !.
cb_model_text(json(Ps), Refused, Text) :-
    memberchk(model-Model, Ps), !,
    findall(W, ( member(K-V, Ps), K \== model,
                 \+ memberchk(K-V, [temperature-default, reply_format-text]),
                 format(atom(W), '~w ~w', [K, V]) ), Ws),
    atomic_list_concat(Ws, ', ', Settings),
    (   Refused == @(true) -> Note = '; it refused the effort, and was asked without one' ; Note = '' ),
    format(atom(Text), '~w (~w)~w', [Model, Settings, Note]).
cb_model_text(_, _, 'not recorded').

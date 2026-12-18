%% library(reasoning/coding/repo/knowledge) -- the knowledge step: the
%% facts the reasoning asks the model, and the reading of its answer
%% (2.36.0; REPOSITORY-PLAN.md, stage 5's general path, step 5h).
%%
%% The model is a knowledge base: it is asked what swipl's names are in
%% the target, and its reply is read as facts and nothing else. Every line
%% that is no fact of the grammar below is dropped and counted, code among
%% them: the reasoning writes all the code itself, from swipl's C, the
%% facts and the IR's writers.
%%
%%     knowledge_prompt(+Ask, -System, -User)
%%     knowledge_repair_prompt(+Ask, +Facts, +Differs, -System, -User)
%%     knowledge_parse(+Reply, +Keys, -Facts, -Refused)
%%     knowledge_fact(?Fact)
%%     knowledge_merge(+Old, +New, -Facts)
%%
%% Ask is ask(PI, CName, Missing, CText, Module, Rows, SiblingText): the
%% predicate N/A, swipl's C function and its source text, the keys no fact
%% covers, the module, its predicate table as Name/Arity-CFunction, and
%% the text of the sibling's function in the module ('' where there is
%% none). Differs is the text of the goals the built predicate still
%% answers otherwise than swipl.
%%
%% THE ROLES (2.38.0): a key may come as K-Roles, its roles where the
%% translation read it (swipl_ir_roles/1). The prompt says each key's
%% roles and the meanings that fit them, and the reading refuses a fact
%% whose meaning fits none (swipl_role_fits/2), counted with the other
%% lines refused, so its key is asked again. A key written bare, which
%% Prolog reads as a variable (`fact(CLN_NORMAL, none).'), is read by its
%% text where it is a key asked (kn_quote_key/3): in the first live run
%% of this step (2.37.0) nine keys of forty-seven came so and were asked a
%% second time; and so is a key with `->' or `.' written bare
%% (`fact(GD->cleaning, ...)', which Prolog reads as a term).
%%
%% THE GRAMMAR (knowledge_fact/1) is swipl_ir.pl's: fact(Key, Meaning),
%% Key an atom, Meaning none, value(V), sibling, call(Goal),
%% state(Tb, KT, VT, Init), helper or gap(Why); and fact(sibling, Head).
%% A term of no such shape is no fact, whatever else it is.

:- module(knowledge,
          [ knowledge_prompt/3,
            knowledge_repair_prompt/5,
            knowledge_repair_prompt/6,
            knowledge_check_prompt/5,
            knowledge_lessons_prompt/5,
            knowledge_parse/4,
            knowledge_misfits/1,
            knowledge_fact/1,
            knowledge_merge/3
          ]).

:- use_module(library(reasoning/coding/repo/swipl_ir)).

%% ---- the grammar ---------------------------------------------------------------

knowledge_fact(fact(sibling, Head)) :- !,
    compound(Head), Head =.. [N|As], atom(N),
    forall(member(A, As), ( A = arg(I), integer(I), I >= 1 ; A == new )).
knowledge_fact(fact(K, M)) :-
    atom(K), kn_meaning(M).

kn_meaning(none).
kn_meaning(sibling).
kn_meaning(helper).
kn_meaning(gap(W)) :- ( atom(W) ; string(W) ).
kn_meaning(value(V)) :- kn_value(V).
kn_meaning(call(G)) :-
    compound(G), G =.. [N|As], atom(N),
    forall(member(A, As), kn_goal_arg(A)).
kn_meaning(state(Tb, KT, VT, Init)) :-
    atom(Tb), memberchk(KT, [int, string]), memberchk(VT, [int, string, bool]),
    is_list(Init), forall(member(K-V, Init), ( kn_literal(KT, K), kn_literal(VT, V) )).

kn_value(bool(B)) :- memberchk(B, [true, false]).
kn_value(int(N)) :- integer(N).
kn_value(string(S)) :- kn_text(S).
kn_value(same(N)) :- atom(N).
kn_value(sibling(I)) :- integer(I), I >= 1.

kn_goal_arg(arg(I)) :- !, integer(I), I >= 1.
kn_goal_arg(sibling(I)) :- !, integer(I), I >= 1.
kn_goal_arg(same(N)) :- !, atom(N).
kn_goal_arg(X) :- ( atom(X) ; integer(X) ), !.

%% (2.47.0) a table's literal as the meanings write a value too: int(N),
%% string("S"), bool(B) (a live run's `string("main")' was refused, and
%% its table with it)
kn_literal(int, X) :- ( integer(X) ; X = int(N), integer(N) ), !.
kn_literal(string, X) :- ( kn_text(X) ; X = string(S), kn_text(S) ), !.
kn_literal(bool, X) :- ( memberchk(X, [true, false]) ; X = bool(B), memberchk(B, [true, false]) ), !.

kn_text(X) :- ( string(X) ; atom(X) ; is_list(X), X \== [], forall(member(C, X), integer(C)) ), !.

%% ---- reading a reply -----------------------------------------------------------

%% knowledge_parse(+Reply, +Keys, -Facts, -Refused): each line that begins
%% `fact(' and reads, with up to four lines after it, as a fact of the
%% grammar about a key asked (or the sibling), the last of two about one
%% key; Refused the count of the reply's other lines that are not blank,
%% comments or a fence: prose, code, a fact of no key asked
knowledge_parse(Reply, Keys, Facts, Refused) :-
    nb_setval('$kn_misfit', []),
    atomic_list_concat(Ls0, '\n', Reply),
    maplist(kn_trim, Ls0, Ls),
    kn_scan(Ls, Keys, [], Fs0, 0, Refused),
    reverse(Fs0, Fs1),
    maplist(kn_norm_fact, Fs1, Fs2),
    kn_last_each(Fs2, Facts).

%% (2.57.0) a table's name made a name of the IR (a-z first, then a-z, 0-9
%% and _): the model names a table after swipl's C variable, `threadTable',
%% and the program the facts made was refused whole for that name (the
%% live test of 2.50.0's rules, both runs' repair attempts)
kn_norm_fact(fact(K, state(Tb, KT, VT, I0)), fact(K, state(Tb1, KT, VT, I))) :- !,
    kn_table_name(Tb, Tb1),
    kn_norm_init(I0, I).

kn_norm_fact(F, F).

%% (2.61.0) a table's first entries Key-Value, written as the model writes
%% them: a pair as a list, [Key, Value] (2.59.0's first live run), and a key
%% or a value in the form a value takes, string("main")-int(0) (2.60.0's
%% run, which the start-up's role refused twice)
kn_norm_init(I0, I) :- is_list(I0), !, maplist(kn_norm_entry, I0, I).
kn_norm_init(I, I).

kn_norm_entry(E0, K-V) :-
    (   E0 = K0-V0 -> true ; E0 = [K0, V0] -> true ),
    !, kn_norm_lit(K0, K), kn_norm_lit(V0, V).
kn_norm_entry(E, E).

kn_norm_lit(string(S), S) :- !.
kn_norm_lit(int(N), N) :- integer(N), !.
kn_norm_lit(bool(B), B) :- !.
kn_norm_lit(X, X).

%% `threadTable' thread_table, `GD->thread.aliases' gd_thread_aliases: an
%% upper-case letter after a lower-case one or a digit begins a word, any
%% other character that is no letter, digit or _ ends one
kn_table_name(Tb, Name) :-
    atom_codes(Tb, Cs),
    kn_tn_codes(Cs, 0'_, Ws0),
    kn_tn_squeeze(Ws0, Ws1),
    kn_tn_trim(Ws1, Ws2), reverse(Ws2, R0), kn_tn_trim(R0, R1), reverse(R1, Ws),
    (   Ws == [] -> Name = (table)
    ;   Ws = [C|_], C >= 0'a, C =< 0'z -> atom_codes(Name, Ws)
    ;   atom_codes(N0, Ws), atom_concat(t_, N0, Name)
    ).

kn_tn_codes([], _, []).
kn_tn_codes([C|Cs], P, Out) :-
    (   C >= 0'A, C =< 0'Z
    ->  L is C + 32,
        (   ( P >= 0'a, P =< 0'z ; P >= 0'0, P =< 0'9 ) -> Out = [0'_, L|Out1] ; Out = [L|Out1] )
    ;   ( C >= 0'a, C =< 0'z ; C >= 0'0, C =< 0'9 ; C =:= 0'_ )
    ->  Out = [C|Out1]
    ;   Out = [0'_|Out1]
    ),
    kn_tn_codes(Cs, C, Out1).

kn_tn_squeeze([0'_, 0'_|Cs], Out) :- !, kn_tn_squeeze([0'_|Cs], Out).
kn_tn_squeeze([C|Cs], [C|Out]) :- !, kn_tn_squeeze(Cs, Out).
kn_tn_squeeze([], []).

kn_tn_trim([0'_|Cs], Out) :- !, kn_tn_trim(Cs, Out).
kn_tn_trim(Cs, Cs).

kn_scan([], _, Fs, Fs, R, R).
kn_scan([L|Ls], Keys, Fs0, Fs, R0, R) :-
    (   kn_skip_line(L)
    ->  kn_scan(Ls, Keys, Fs0, Fs, R0, R)
    ;   sub_atom(L, 0, _, _, 'fact('), kn_quote_key(L, Keys, LQ), kn_read_fact([LQ|Ls], 1, T0, Rest), kn_norm_fact(T0, T)
    ->  (   T = fact(K, M), ( K == sibling ; kn_asked(Keys, K, M) )
        ->  kn_scan(Rest, Keys, [T|Fs0], Fs, R0, R)
        ;   kn_misfit_note(T, Keys), R1 is R0 + 1, kn_scan(Rest, Keys, Fs0, Fs, R1, R)
        )
    ;   R1 is R0 + 1, kn_scan(Ls, Keys, Fs0, Fs, R1, R)
    ).

%% a key asked written bare at the head of a fact's line, quoted: Prolog
%% reads `GD->cleaning' as a term and `CLN_NORMAL' as a variable; the
%% longest key asked that the text after `fact(' begins with, a comma
%% after it
kn_quote_key(L, Keys, LQ) :-
    sub_atom(L, 5, _, 0, R0), kn_trim(R0, R),
    (   \+ sub_atom(R, 0, 1, _, ''''),
        findall(N-K, ( member(KR, Keys), ( KR = K-_ -> true ; K = KR ), atom(K),
                       sub_atom(R, 0, N, _, K), sub_atom(R, N, _, 0, After), kn_trim(After, AT),
                       sub_atom(AT, 0, 1, _, ',') ), NKs),
        NKs \== [], max_member(_-K1, NKs)
    ->  atom_length(K1, N1), sub_atom(R, N1, _, 0, Tail),
        format(atom(LQ), 'fact(~q~w', [K1, Tail])
    ;   LQ = L
    ).

%% (2.60.0) a fact of a key asked that fits none of its roles, K-M, kept for
%% the loop to ask again with its reason (knowledge_misfits/1)
kn_misfit_note(fact(K, M), Keys) :-
    memberchk(K-_, Keys), !,
    ( nb_current('$kn_misfit', L0) -> true ; L0 = [] ),
    nb_setval('$kn_misfit', [K-M|L0]).
kn_misfit_note(_, _).

%% the facts the last parse refused for their roles, K-M
knowledge_misfits(L) :- ( nb_current('$kn_misfit', L0) -> reverse(L0, L) ; L = [] ).

%% K is a key asked, and M fits each of its roles
kn_asked(Keys, K, M) :-
    (   memberchk(K-Rs, Keys) -> forall(member(R, Rs), swipl_role_fits(R, M))
    ;   memberchk(K, Keys)
    ).

%% a fact over N lines, N up to five
kn_read_fact(Ls, N, T, Rest) :-
    N =< 5, length(Ls, Len), N =< Len,
    length(Take, N), append(Take, Rest0, Ls),
    atomic_list_concat(Take, ' ', Txt0),
    (   sub_atom(Txt0, _, 1, 0, '.') -> sub_atom(Txt0, 0, _, 1, Txt) ; Txt = Txt0 ),
    (   catch(term_to_atom(T0, Txt), _, fail), ground(T0), knowledge_fact(T0)
    ->  T = T0, Rest = Rest0
    ;   N1 is N + 1, kn_read_fact(Ls, N1, T, Rest)
    ).

kn_skip_line(L) :-
    kn_trim(L, T),
    (   T == '' ; sub_atom(T, 0, 1, _, '%') ; sub_atom(T, 0, 3, _, '```') ).

kn_blank(C) :- kn_trim(C, '').

%% a text without the layout at its ends, and each run of layout inside
%% it one space (Cocolog has no normalize_space/2)
kn_trim(A, T) :-
    split_string(A, " \t\r\n", " \t\r\n", Ws0),
    exclude(==(""), Ws0, Ws),
    atomic_list_concat(Ws, ' ', T).

kn_last_each(Fs, Out) :-
    findall(K, member(fact(K, _), Fs), Ks0), sort(Ks0, Ks),
    findall(fact(K, M), ( member(K, Ks), findall(M0, member(fact(K, M0), Fs), Ms), last(Ms, M) ), Out).

%% the facts of New in place of Old's about the same keys
knowledge_merge(Old, New, Facts) :-
    findall(fact(K, M), ( member(fact(K, M), Old), \+ memberchk(fact(K, _), New) ), Kept),
    append(Kept, New, Facts).

%% ---- the prompt ---------------------------------------------------------------

knowledge_prompt(ask(N/A, CName, Missing, CText, Module, Rows, SibText), System, User) :-
    kn_system(System),
    kn_place(Module, Place),
    kn_meanings(N/A, CName, Meanings),
    kn_keys_text(Missing, CText, KeysT),
    kn_target_text(Module, Rows, SibText, TargetT),
    format(atom(User),
'# The task~n~nThe reasoning makes Cocolog''s predicate ~w/~w, in ~w, from swipl''s own C function ~w() below, translated by rules. Where that C names swipl''s own machinery, the reasoning needs to know what the name is in Cocolog''s module. Give one fact for each key under "The keys".~n~n~w~n~n# The keys~n~n~w~n~n# swipl''s C (SWI-Prolog 9.0.4, BSD-2-Clause)~n~n```c~n~w~n```~n~n~w~n',
           [N, A, Place, CName, Meanings, KeysT, CText, TargetT]).

knowledge_repair_prompt(Ask, Facts, Differs, System, User) :-
    knowledge_repair_prompt(Ask, Facts, Differs, [], System, User).

%% (2.47.0) Drops: drop(Formal, Key-Meaning pairs), a raise of swipl's C
%% that a goal above wants and that the facts of its condition keep out
knowledge_repair_prompt(ask(N/A, CName, _, CText, Module, Rows, SibText), Facts, Differs, Drops, System, User) :-
    kn_system(System),
    kn_place(Module, Place),
    kn_meanings(N/A, CName, Meanings),
    findall(L, ( member(F, Facts), format(atom(L), '~q.', [F]) ), Ls),
    atomic_list_concat(Ls, '\n', FactsT),
    kn_target_text(Module, Rows, SibText, TargetT),
    kn_drops_text(Drops, DropsT),
    format(atom(User),
'# The task~n~nThe reasoning made Cocolog''s predicate ~w/~w, in ~w, from swipl''s own C function ~w() below and the facts that follow. Built, it still answers these goals otherwise than swipl:~n~n~w~n~nWhich facts are wrong? Give each of them again, corrected, as a fact line; give no fact that is right.~n~n~w# The facts~n~n```~n~w~n```~n~n~w~n~n# swipl''s C (SWI-Prolog 9.0.4, BSD-2-Clause)~n~n```c~n~w~n```~n~n~w~n',
           [N, A, Place, CName, Differs, DropsT, FactsT, Meanings, CText, TargetT]).

%% (2.65.0) THE CHECK BEFORE THE BUILD: the program the facts make raises,
%% on a branch facts of this attempt decide, what no goal of the
%% specification wants (made(Formal, Key-Meaning pairs))
knowledge_check_prompt(ask(N/A, CName, _, CText, Module, Rows, SibText), Facts, Made, System, User) :-
    kn_system(System),
    kn_place(Module, Place),
    kn_meanings(N/A, CName, Meanings),
    findall(L, ( member(F, Facts), format(atom(L), '~q.', [F]) ), Ls),
    atomic_list_concat(Ls, '\n', FactsT),
    kn_target_text(Module, Rows, SibText, TargetT),
    findall(L, ( member(made(S, KMs), Made), kn_shape_text(S, ST),
                 findall(Q, ( member(K-M, KMs), format(atom(Q), '`~w` (given `~q`)', [K, M]) ), Qs),
                 atomic_list_concat(Qs, ', ', QT),
                 format(atom(L), '- the program raises `~w` on the branch a condition takes that ~w decide, and swipl raises it for none of the goals: give what each is in Cocolog (a value, a call, a helper), so that the condition is decided as swipl''s is', [ST, QT]) ),
            MLs),
    atomic_list_concat(MLs, '\n', MT),
    format(atom(User),
'# The task~n~nThe reasoning made Cocolog''s predicate ~w/~w, in ~w, from swipl''s own C function ~w() below and the facts that follow. Before it is built, the reasoning checks the program against the goals of its specification, and finds a raise that no goal wants.~n~n# The raises no goal wants~n~nOne or more of the facts named in each line is wrong:~n~n~w~n~nWhich facts are wrong? Give each of them again, corrected, as a fact line; give no fact that is right.~n~n# The facts~n~n```~n~w~n```~n~n~w~n~n# swipl''s C (SWI-Prolog 9.0.4, BSD-2-Clause)~n~n```c~n~w~n```~n~n~w~n',
           [N, A, Place, CName, MT, FactsT, Meanings, CText, TargetT]).

%% (2.65.0) THE LESSONS OF EARLIER RUNS: facts given a meaning an earlier
%% run of the item corrected, lesson(Key, Meaning, Old, Corrected)
knowledge_lessons_prompt(ask(N/A, CName, _, CText, Module, Rows, SibText), Facts, Lessons, System, User) :-
    kn_system(System),
    kn_place(Module, Place),
    kn_meanings(N/A, CName, Meanings),
    findall(L, ( member(F, Facts), format(atom(L), '~q.', [F]) ), Ls),
    atomic_list_concat(Ls, '\n', FactsT),
    kn_target_text(Module, Rows, SibText, TargetT),
    findall(L, ( member(lesson(K, M, Old, New), Lessons),
                 format(atom(L), '- `~w`: given `~q` now; an earlier run gave it `~q`, and corrected it to `~q`, after which more goals answered as swipl''s', [K, M, Old, New]) ),
            LLs),
    atomic_list_concat(LLs, '\n', LT),
    format(atom(User),
'# The task~n~nThe reasoning makes Cocolog''s predicate ~w/~w, in ~w, from swipl''s own C function ~w() below and the facts that follow. Before it is built, the reasoning compares the facts with the lessons of its earlier runs of this predicate.~n~n# The lessons~n~n~w~n~nCheck each fact named. Give each one that is wrong again, corrected, as a fact line; give no fact that is right.~n~n# The facts~n~n```~n~w~n```~n~n~w~n~n# swipl''s C (SWI-Prolog 9.0.4, BSD-2-Clause)~n~n```c~n~w~n```~n~n~w~n',
           [N, A, Place, CName, LT, FactsT, Meanings, CText, TargetT]).

%% the raises the facts keep out: each with the facts of its condition,
%% one or more of which is wrong; '' where there is none
kn_drops_text([], '') :- !.
kn_drops_text(Drops, Text) :-
    findall(L, ( member(drop(S, KMs), Drops), kn_shape_text(S, ST),
                 findall(Q, ( member(K-M, KMs), format(atom(Q), '`~w` (given `~q`)', [K, M]) ), Qs),
                 atomic_list_concat(Qs, ', ', QT),
                 format(atom(L), '- swipl raises `~w` where a condition holds that ~w decide; with these facts it never holds, and the program never raises it', [ST, QT]) ),
            Ls1),
    %% (2.59.0) a raise a gap makes that these goals do not want
    findall(L, ( member(made(S, KMs), Drops), kn_shape_text(S, ST),
                 findall(Q, ( member(K-M, KMs), format(atom(Q), '`~w` (given `~q`)', [K, M]) ), Qs),
                 atomic_list_concat(Qs, ', ', QT),
                 format(atom(L), '- the program raises `~w`, where swipl does not, on the branch a condition takes that ~w decide: give what each is in Cocolog (a value, a call, a helper), so that the condition is decided as swipl''s is', [ST, QT]) ),
            Ls2),
    append(Ls1, Ls2, Ls), Ls \== [], !,
    atomic_list_concat(Ls, '\n', LT),
    format(atom(Text), '# The facts that keep out a raise these goals want, or make one they do not~n~nOne or more of the facts named in each line is wrong:~n~n~w~n~n', [LT]).
kn_drops_text(_, '').

%% a raise's shape as Prolog writes it: `_' an argument it does not fix,
%% arg(I) the predicate's I-th argument
kn_shape_text(S, T) :-
    (   compound(S)
    ->  S =.. [F|As],
        findall(X, ( member(A, As), ( A == '_' -> X = '$VAR'('_') ; nonvar(A), A = arg(I) -> format(atom(AN), 'Arg~w', [I]), X = '$VAR'(AN) ; X = A ) ), Xs),
        S1 =.. [F|Xs]
    ;   S1 = S
    ),
    format(atom(T), '~W', [S1, [quoted(true), numbervars(true)]]).

kn_system('You are a knowledge base about SWI-Prolog''s C sources and about the Cocolog module the reasoning is extending. Answer with facts only, one per line, each a Prolog term `fact(Key, Meaning).` whose Key is one of the keys asked, written exactly as given. Write no code, no explanation and no Markdown: the reasoning writes all the code itself from your facts, and any line that is not such a fact is dropped.').

kn_meanings(_/_, CName, Text) :-
    format(atom(Text),
'# The meanings (the Meaning of a fact is one of these)~n~n- `none`: Cocolog has no counterpart, and nothing a caller of the predicate can observe needs one.~n- `value(V)`: it is V in Cocolog: `bool(true)`, `bool(false)`, `int(N)`, `string("S")`, `same(Name)` (the C variable Name of ~w(), or of the helper the key stands in where the helper has one), `sibling(I)` (the I-th argument of the sibling''s call, after the call).~n- `sibling`: it is a part of the work Cocolog''s sibling predicate does (the key `sibling` says that call).~n- `call(Goal)`: a call of it is Cocolog''s predicate Goal (one of the module''s, or a type test of Prolog''s core, such as `integer(same(Name))` or `atom(same(Name))`), its arguments `arg(I)` (the I-th argument of the predicate), `sibling(I)`, `same(Name)`, an atom or an integer.~n- `state(Table, KeyType, ValueType, Init)`: a table the reasoning keeps in the module, KeyType `int` or `string`, ValueType `int`, `string` or `bool`, Init the list of Key-Value it starts with, each value as swipl''s C reads it (the program is swipl''s C). Where swipl keeps a table (a C variable or a hash table of its own) that Cocolog has none of, this is the answer, not `none`: the reasoning makes the table itself, and `none` drops what swipl keeps.~n- `helper`: a function of swipl''s whose own C (below) the reasoning reads and puts in place.~n- `gap(''Why'')`: Cocolog cannot do it; Why says what differs from swipl. In a condition the reasoning reads a gap so that the predicate goes on, so a test the target can make is better given as a `value` or a `call`.~n~nThe key `sibling` is asked as `fact(sibling, Head)`: Head is the call of Cocolog''s predicate that does the work, each argument `arg(I)` or `new` (a fresh variable it binds).',
           [CName]).

%% each key, what it is, where it stands and the meanings that fit there,
%% and the lines of swipl's C it stands in
kn_keys_text(Keys, CText, Text) :-
    atomic_list_concat(CLs, '\n', CText),
    findall(L, ( member(KR, Keys), kn_key_line(KR, CLs, L) ), Ls),
    atomic_list_concat(Ls, '\n', Text).

kn_key_line(sibling-Rs, CLs, L) :- !,
    kn_key_line(sibling, CLs, L0),
    (   memberchk(binds(P), Rs)
    ->  format(atom(L), '~w~n  (swipl''s C binds the predicate''s argument `~w`, and with the facts given nothing does: a head that passes it, `arg(I)`, binds it; `new` binds a fresh variable, and another fact must bind the argument)', [L0, P])
    ;   L = L0
    ).
kn_key_line(K-Rs, CLs, L) :- !,
    kn_key_line(K, CLs, L0),
    kn_roles_text(Rs, RT),
    (   RT == '' -> L = L0 ; format(atom(L), '~w~n  (~w)', [L0, RT]) ).
kn_key_line(sibling, _, '- `sibling`: the call of Cocolog''s predicate that does the work (the key `sibling`).') :- !.
kn_key_line(K, CLs, L) :-
    kn_key_kind(K, CLs, Kind, Probe),
    kn_key_lines(K, Probe, CLs, Ts0),
    list_to_set(Ts0, Ts1),
    (   Ts1 = [T1, T2|_] -> Ts = [T1, T2] ; Ts = Ts1 ),
    findall(Q, ( member(T, Ts), format(atom(Q), '`~w`', [T]) ), Qs),
    atomic_list_concat(Qs, '; ', QT),
    (   QT == '' -> format(atom(L), '- `~w` (~w)', [K, Kind])
    ;   format(atom(L), '- `~w` (~w): ~w', [K, Kind, QT])
    ).

%% (2.47.0) the lines of a struct's field: where a variable declared of the
%% struct's type reads it (`thread_handle *th': `th->symbol'), else where
%% any variable does (`->symbol'; through 2.46.0 always so, and the lines
%% of another struct's field of that name were shown for it)
kn_key_lines(K, Probe, CLs, Ts) :-
    sub_atom(K, B, _, _, '->'), sub_atom(K, 0, B, _, S), \+ sub_atom(S, _, _, _, '->'),
    findall(V, ( member(CL, CLs), kn_decl_var(CL, S, V) ), Vs0), sort(Vs0, Vs), Vs \== [],
    findall(T, ( member(CL, CLs), member(V, Vs), atom_concat(V, Probe, P),
                 sub_atom(CL, _, _, _, P), kn_trim(CL, T) ), Ts),
    Ts \== [], !.
kn_key_lines(_, Probe, CLs, Ts) :-
    findall(T, ( member(CL, CLs), sub_atom(CL, _, _, _, Probe), kn_trim(CL, T) ), Ts).

%% V is declared in the line CL as a pointer to S: `S *V'
kn_decl_var(CL, S, V) :-
    atom_codes(CL, Cs), atom_codes(S, SCs),
    append(Pre, Rest0, Cs), append(SCs, Rest1, Rest0),
    (   Pre == [] -> true ; last(Pre, C0), \+ kn_ident_code(C0) ),
    kn_skip_blank(Rest1, R2), R2 = [0'*|R3], kn_skip_blank(R3, R4),
    R4 = [C1|_], kn_ident_code(C1), \+ code_type(C1, digit),
    kn_take_ident(R4, VCs), atom_codes(V, VCs).

kn_ident_code(C) :- ( code_type(C, alnum) ; C =:= 0'_ ), !.

kn_skip_blank([C|Cs], R) :- ( C =:= 32 ; C =:= 9 ), !, kn_skip_blank(Cs, R).
kn_skip_blank(Cs, Cs).

kn_take_ident([C|Cs], [C|Is]) :- kn_ident_code(C), !, kn_take_ident(Cs, Is).
kn_take_ident(_, []).

kn_key_kind(K, _, 'a field of the struct', Probe) :-
    sub_atom(K, B, _, _, '->'), !,
    sub_atom(K, B, _, 0, Probe).
kn_key_kind(K, CLs, 'a function', Probe) :-
    atom_concat(K, '(', Probe), member(CL, CLs), sub_atom(CL, _, _, _, Probe), !.
kn_key_kind(K, CLs, 'a type', K) :-
    member(CL, CLs), atom_concat(K, ' *', P), sub_atom(CL, _, _, _, P), !.
kn_key_kind(K, _, 'a name', K).

%% where a key stands and which meanings fit it there
kn_roles_text(Rs, Text) :-
    findall(W, ( member(R, Rs), kn_role_words(R, W) ), Ws),
    (   Ws == []
    ->  Text = ''
    ;   atomic_list_concat(Ws, ', ', WT),
        findall(N, ( kn_meaning_sample(N, M), forall(member(R, Rs), kn_sample_fits(R, M)) ), Ns),
        findall(Q, ( member(N, Ns), format(atom(Q), '`~w`', [N]) ), Qs),
        atomic_list_concat(Qs, ', ', QT),
        format(atom(Text), '~w: the meanings that fit are ~w', [WT, QT])
    ).

kn_role_words(test, 'read as a truth in a condition, where `none` reads as false').
kn_role_words(compare, 'compared in a condition, so the reasoning needs its integer, `value(int(N))`').
kn_role_words(test_call, 'called in a condition').
%% (2.69.1) a value written there: no `state`, which is a table
kn_role_words(write, 'written').
kn_role_words(write_table, 'set to a table swipl''s newHTable() makes').
kn_role_words(call, 'called').
kn_role_words(type, 'a variable is declared of this type').
kn_role_words(read, 'read as a value, so the reasoning needs it in Cocolog, `value(V)`').
kn_role_words(binds(P), W) :-
    format(atom(W), 'swipl''s C binds the predicate''s argument `~w` through it, and with the facts given nothing does: keep that binding (`sibling` only where the `sibling` head passes the argument)', [P]).
kn_role_words(no_inline, 'its C holds a goto the reasoning cannot take out, so not `helper`').
%% (2.46.0) a value the translation could not use where swipl's C needs a
%% value of type T
kn_role_words(typed(T, Got), W) :-
    kn_type_words(T, TW),
    format(atom(W), 'its value is used where swipl''s C needs ~w, and the fact given, `value(~q)`, is not one: give its value as ~w, or say what else it is', [TW, Got, TW]).

kn_role_words(refused(M), W) :-
    format(atom(W), 'the fact given before, `~q`, gives no value where swipl''s C reads one: give the value it is, or say what else it is', [M]).
%% (2.60.0) a fact refused for its roles
kn_role_words(misfit(M), W) :-
    format(atom(W), 'the fact given before, `~q`, fits none of the meanings that fit here: give one of them', [M]).
%% (2.58.0) a table swipl's start-up puts entries in
kn_role_words(startup(Es), W) :-
    findall(Q, ( member(e(K, F, L), Es), format(atom(Q), '`~w` (`~w` in ~w())', [K, L, F]) ), Qs),
    atomic_list_concat(Qs, ', ', QT),
    format(atom(W), 'swipl''s start-up puts these keys in it before any goal: ~w; so it is a `state(...)` whose Init holds each of them, its value what swipl''s start-up puts there, as swipl''s C reads it', [QT]).
%% (2.66.0) an entry whose value at the start-up swipl's API gives
kn_role_words(startup_value(K, V), W) :-
    format(atom(W), 'swipl''s start-up puts `~w` in it with the number ~w (swipl''s own numbering, which the C below checks): its Init gives `~w` that number', [K, V, K]).


%% a sample meaning of the list a role allows: a start-up's state is any
%% state there, its words say the Init
kn_sample_fits(startup(_), M) :- !, M = state(_, _, _, _).
kn_sample_fits(startup_value(_, _), M) :- !, M = state(_, _, _, _).
kn_sample_fits(R, M) :- swipl_role_fits(R, M).

kn_type_words(term, 'a Prolog term (an atom, a compound, the argument a `sibling(I)` names)') :- !.
kn_type_words(int, 'an integer') :- !.
kn_type_words(bool, 'a truth') :- !.
kn_type_words(string, 'a text') :- !.
kn_type_words(T, W) :- format(atom(W), 'a ~w', [T]).

kn_meaning_sample('none', none).
kn_meaning_sample('value(V)', value(int(0))).
kn_meaning_sample('sibling', sibling).
kn_meaning_sample('call(Goal)', call(g)).
kn_meaning_sample('state(...)', state(t, int, int, [])).
kn_meaning_sample('helper', helper).
kn_meaning_sample('gap(Why)', gap(w)).

%% (2.53.0) where the predicate is made: a loadable module's file, or the
%% builtins module (the system kind), which is compiled in
kn_place(builtins, 'lib/builtins-db.cicili (the builtins module, compiled into the binary)') :- !.
kn_place(Module, Place) :- format(atom(Place), 'modules/~w/~w.cicili', [Module, Module]).

%% (2.53.0) nothing where no row and no sibling is given (the system kind)
kn_target_text(_, [], '', '') :- !.
kn_target_text(Module, Rows, SibText, Text) :-
    findall(L, ( member(N/A-F, Rows), format(atom(L), '- ~w/~w: ~w', [N, A, F]) ), Ls),
    atomic_list_concat(Ls, '\n', RT),
    (   SibText == ''
    ->  SibT = ''
    ;   format(atom(SibT), '~n~n# The sibling''s function in the module, as it stands (Cicili)~n~n```~n~w~n```', [SibText])
    ),
    format(atom(Text), '# Cocolog''s module ~w: its predicates and their C functions~n~n~w~w', [Module, RT, SibT]).

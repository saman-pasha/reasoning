%% coding/endpoint/derive_note.pl -- METHOD B IN THE ENDPOINT (since 2.18.0).
%%
%% The owner (2026-12-13): "refactor endpoint to use new reasoning derive
%% (method B)". The endpoint's note is now the program the REASONING makes
%% for the functions the task names: each line of the session's first user
%% turn that reads as a signature with its meaning,
%%
%%     count_primes(n: int) -> int: the number of primes from 2 to n.
%%
%% (a list item, a line in backticks or a line of its own), is a task of
%% program_derive/3 (coding/plan/derive.pl): the model gives definitions
%% and facts, the reasoning finds definitions from the facts itself, and
%% the program is built, checked on the facts and on the edges of its
%% inputs, and probed on bigger inputs. Each program made is written in
%% the request's language (coding/compiler/run.pl's program_source/3) and
%% goes after the task in that turn, under `# The functions the reasoning
%% derived', with the definitions the reasoning used, one a line:
%%
%%     <the task, as the client sent it>
%%
%%     # The functions the reasoning derived
%%
%%     <what they are, and that the task decides>
%%
%%     ## count_primes(n: int) -> int: the number of primes from 2 to n.
%%
%%     - count_primes(n) is the number of v from 1 to n such that ...
%%     - ...
%%
%%     ```python
%%     <the program>
%%     ```
%%
%% The agent (OpenCode, Codex) still owns the files, the tools and the
%% session: the note is knowledge the reasoning checked, not a reply.
%%
%% A task that names no function the signature reader reads, or whose
%% functions method B makes none of, gets the controlled English note as
%% before (C and Python; ep_controlled/6), so ep_note/7 is the one call
%% the chat route makes. What a task gave is KEPT (ep_derive_kept/5, in
%% the endpoint's embedded store under run-httpd.sh), keyed by the task's
%% text, the language and the reasoning's version, a task that gave
%% nothing too: a session's later turns send the same first turn, and
%% must not derive it again.
%%
%% The model is REASON_LIVE_*'s, as the restatement's: where
%% REASON_LIVE_KEY is unset, the IR repair's settings
%% (ep_restate_backend/0). With no model, nothing is derived and nothing
%% is kept.
%%
%% Settings:
%%   CODING_ENDPOINT_DERIVE            on; off derives nothing
%%   CODING_ENDPOINT_DERIVE_LANGS      c,cocolog,python; none for none
%%   CODING_ENDPOINT_DERIVE_FUNCTIONS  4; the task's functions derived
%%   CODING_ENDPOINT_DERIVE_REPAIRS    2; repairs for one concept (1
%%                                     through 2.18.0)
%%   CODING_ENDPOINT_DERIVE_QUESTIONS  8; method B's questions for one
%%   CODING_ENDPOINT_DERIVE_PROBES     1; the probe's rounds for one
%%   CODING_ENDPOINT_DERIVE_SECONDS    5; cputime for one search
%%   CODING_ENDPOINT_DERIVE_LIBRARY    unset; a concept library file:
%%                                     its concepts are known from the
%%                                     start and the new ones kept there
%%   CODING_ENDPOINT_DERIVE_MAX        12000; a longer task gets none

:- use_module('coding/plan/derive.pl').
:- use_module('coding/compiler/run.pl').
:- use_module(library(reasoning/live)).
:- use_module(library(reasoning/reason)).

:- dynamic ep_derive_kept/5.

%% ep_note(+Language, +Mode, +Title, +Messages0, -Messages, -N, -D): the
%% chat route's one note. D is the functions method B made (0 for none),
%% N the controlled note's sentences where that note went instead.
ep_note(Language, Mode, Title, Messages0, Messages, N, D) :-
    (   ep_derive(Language, Mode, Title, Messages0, Messages1, D1),
        D1 > 0
    ->  Messages = Messages1, N = 0, D = D1
    ;   ep_controlled(Language, Mode, Title, Messages0, Messages, N),
        D = 0
    ).

%% ep_derive(+Language, +Mode, +Title, +Messages0, -Messages, -D)
ep_derive(Language, Mode, Title, Messages0, Messages, D) :-
    (   Mode == reasoning,
        Title == false,
        ep_derive_on(Language),
        ep_task_text(Messages0, Text),
        ep_int('CODING_ENDPOINT_DERIVE_MAX', 12000, Max),
        atom_length(Text, Length),
        Length =< Max,
        catch(ep_derived(Text, Language, Note, D0), _, fail),
        D0 > 0
    ->  ep_append_task(Messages0, Text, Note, Messages),
        D = D0
    ;   Messages = Messages0,
        D = 0
    ).

ep_derive_on(Language) :-
    ep_env('CODING_ENDPOINT_DERIVE', on, Switch),
    \+ memberchk(Switch, [off, '0', no, false]),
    ep_env('CODING_ENDPOINT_DERIVE_LANGS', 'c,cocolog,python', V),
    split_string(V, ",", " \t", Parts),
    member(Part, Parts),
    atom_string(Atom, Part),
    downcase_atom(Atom, Language),
    !.

%% ep_derived(+Text, +Language, -Note, -D): kept, or made now and kept.
ep_derived(Text, Language, Note, D) :-
    reason_version(V),
    (   ep_derive_kept(Text, Language, V, Note0, D0)
    ->  Note = Note0, D = D0
    ;   ep_derive_tasks(Text, Tasks),
        Tasks \== [],
        ep_restate_backend,
        pla_model
    ->  ep_derive_options(Options),
        findall(Sec, ( member(Task, Tasks),
                       ep_derive_one(Task, Language, Options, Sec) ), Secs),
        length(Secs, D),
        (   D > 0 -> ep_derive_note_text(Language, Secs, Note) ; Note = '' ),
        %% a store that refuses the row (a clause past its page) keeps
        %% nothing, and the note is sent all the same
        catch(assertz(ep_derive_kept(Text, Language, V, Note, D)), _, true)
    ;   Note = '', D = 0
    ).

ep_derive_options([repairs(R), questions(Q), probes(P), infer_seconds(S)|Lib]) :-
    ep_int('CODING_ENDPOINT_DERIVE_REPAIRS', 2, R),
    ep_int('CODING_ENDPOINT_DERIVE_QUESTIONS', 8, Q),
    ep_int('CODING_ENDPOINT_DERIVE_PROBES', 1, P),
    ep_int('CODING_ENDPOINT_DERIVE_SECONDS', 5, S),
    (   ep_env('CODING_ENDPOINT_DERIVE_LIBRARY', '', LF), LF \== ''
    ->  Lib = [library(LF)]
    ;   Lib = []
    ).

%% ---- the task's functions ----------------------------------------------
%%
%% ep_derive_tasks(+Text, -Tasks): each line that reads as a signature
%% (program_derive/3's dv_task_signature/2), its list marker and backticks
%% taken off, with the plain lines after it that go on with its meaning:
%% up to a blank line, a list item, a heading or the next signature. One a
%% function name, CODING_ENDPOINT_DERIVE_FUNCTIONS at most.
ep_derive_tasks(Text, Tasks) :-
    split_string(Text, "\n", "\r", Lines0),
    maplist(ep_derive_clean, Lines0, Lines),
    ep_derive_cut(Lines, [], Tasks0),
    ep_int('CODING_ENDPOINT_DERIVE_FUNCTIONS', 4, Max),
    ep_derive_first(Tasks0, Max, Tasks).

%% A line: item(A) where a list marker was taken off, else line(A).
ep_derive_clean(S0, L) :-
    split_string(S0, "", " \t", [S1]),
    string_codes(S1, Cs0),
    exclude(==(0'`), Cs0, Cs1),
    ep_derive_unmark(Cs1, Cs2, K),
    atom_codes(A0, Cs2),
    ep_derive_trim(A0, A),
    L =.. [K, A].

%% `- ', `* ', `+ ', `12. ', `3) ' at the start of a line.
ep_derive_unmark([C, 0' |Cs], Cs, item) :- memberchk(C, [0'-, 0'*, 0'+]), !.
ep_derive_unmark(Cs0, Cs, item) :-
    append(Ds, [P, 0' |Cs], Cs0),
    Ds = [_|_], forall(member(D, Ds), code_type(D, digit)),
    memberchk(P, [0'., 0')]), !.
ep_derive_unmark(Cs, Cs, line).

ep_derive_trim(A0, A) :-
    atom_string(A0, S0),
    split_string(S0, "", " \t", [S]),
    atom_string(A, S).

ep_derive_cut([], _, []).
ep_derive_cut([Line|Ls], Seen, Tasks) :-
    arg(1, Line, L),
    (   L \== '',
        catch(dv_task_signature(L, sig(F, _, _)), _, fail),
        \+ memberchk(F, Seen)
    ->  ep_derive_more(Ls, More, Rest),
        atomic_list_concat([L|More], ' ', Task),
        Tasks = [F-Task|Tasks1],
        ep_derive_cut(Rest, [F|Seen], Tasks1)
    ;   ep_derive_cut(Ls, Seen, Tasks)
    ).

%% The lines that go on a signature's meaning: plain lines, up to a blank
%% line, a list item, a heading or the next signature.
ep_derive_more([], [], []).
ep_derive_more([Line|Ls], More, Rest) :-
    (   (   Line = item(_)
        ;   Line = line('')
        ;   Line = line(L), sub_atom(L, 0, 1, _, '#')
        ;   Line = line(L), catch(dv_task_signature(L, _), _, fail)
        )
    ->  More = [], Rest = [Line|Ls]
    ;   Line = line(L),
        More = [L|More1],
        ep_derive_more(Ls, More1, Rest)
    ).

ep_derive_first(Xs, N, Ys) :-
    length(Xs, L),
    (   L =< N -> Ys = Xs ; length(Ys, N), append(Ys, _, Xs) ).

%% ---- one function ---------------------------------------------------------
%%
%% ep_derive_one(+F-Task, +Language, +Options, -sec(Task, Lines, Code)):
%% the program method B made for Task, written in Language, and the
%% definitions of the concepts it reaches.
ep_derive_one(F-Task, Language, Options, sec(Task, Lines, Code)) :-
    catch(program_derive(Task, [name(F)|Options], Result), _, fail),
    Result = planned(Program, _, _),
    catch(nb_getval('$dv_final', Root-Known), _, fail),
    Root \== none,
    dv_reached(Root, Known, Cs),
    findall(Line, ( member(c(_, _, _, def(_, _, _, _, _, Line)), Cs),
                    atom(Line), Line \== '' ), Lines),
    catch(program_source(Language, Program, Codes), _, fail),
    text_to_string(Codes, S),
    atom_string(Code, S).

%% ---- the note ------------------------------------------------------------------

ep_derive_note_text(Language, Secs, Note) :-
    ep_derive_fence(Language, Fence),
    findall(T, ( member(sec(Task, Lines, Code), Secs),
                 findall(DL, ( member(L, Lines), format(atom(DL), '- ~w', [L]) ), DLs),
                 atomic_list_concat(DLs, '\n', Defs),
                 format(atom(T), '## ~w~n~n~w~n~n```~w~n~w```', [Task, Defs, Fence, Code]) ),
            Ts),
    atomic_list_concat(Ts, '\n\n', Body),
    format(atom(Note),
           '~n~n# The functions the reasoning derived~n~nThe repository''s reasoner (method B) made a program for each function this task names: a model gave definitions and facts, the reasoner found definitions from the facts itself, and the program was checked on the facts, on the edges of its inputs and on bigger inputs. Under each function are the definitions it used, one a line, then the program as the reasoner wrote it. Use them where they fit; the task decides what is right, and the files, names and interfaces are the task''s.~n~n~w',
           [Body]).

ep_derive_fence(python, python) :- !.
ep_derive_fence(c, c) :- !.
ep_derive_fence(cocolog, prolog) :- !.
ep_derive_fence(_, '').

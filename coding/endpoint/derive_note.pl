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
%% before (ep_controlled/6, every model since 2.19.0), so ep_note/7 is the
%% one call the chat route makes.
%%
%% THE IR IS KEPT, ONE TASK ONE DERIVE (since 2.19.0): what method B made
%% for a task is kept as its programs in the IR (ep_derive_fn/6, a row a
%% function, and ep_derive_done/3 for the task, in the endpoint's embedded
%% store under run-httpd.sh), keyed by the task's text and the reasoning's
%% version, a task that gave nothing too. The note is written from them at
%% each request in the request's languages: one for c, cocolog and python,
%% and for auto the languages the task names (ep_auto_languages/2). So a
%% session's later turns, the same task under another model and the next
%% process ask no model. Through 2.18 the note was kept per language, and
%% each language derived the task again.
%%
%% ONE TASK'S FUNCTIONS SHARE THEIR CONCEPTS (since 2.24.0): the
%% functions are derived in the order the task names them, and each
%% function's derive knows the concepts the functions before it made
%% (ep_derive_all/4; program_derive/3's known(Concepts)). A concept named
%% as the function itself is not taken: it is derived as the task means
%% it.
%%
%% The model is REASON_LIVE_*'s, as the restatement's: where
%% REASON_LIVE_KEY is unset, the IR repair's settings
%% (ep_restate_backend/0). With no model, nothing is derived and nothing
%% is kept.
%%
%% Settings:
%%   CODING_ENDPOINT_DERIVE            on; off derives nothing
%%   CODING_ENDPOINT_DERIVE_LANGS      auto,c,cocolog,python; the models
%%                                     method B serves, none for none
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

:- dynamic ep_derive_fn/6.
:- dynamic ep_derive_done/3.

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
        ep_note_languages(Language, Text, Languages),
        catch(ep_derived(Text, Languages, Note, D0), _, fail),
        D0 > 0
    ->  ep_append_task(Messages0, Text, Note, Messages),
        D = D0
    ;   Messages = Messages0,
        D = 0
    ).

ep_derive_on(Language) :-
    ep_env('CODING_ENDPOINT_DERIVE', on, Switch),
    \+ memberchk(Switch, [off, '0', no, false]),
    ep_env('CODING_ENDPOINT_DERIVE_LANGS', 'auto,c,cocolog,python', V),
    split_string(V, ",", " \t", Parts),
    member(Part, Parts),
    atom_string(Atom, Part),
    downcase_atom(Atom, Language),
    !.

%% The languages a model's note is written in: its own, and auto's the
%% ones the task names.
ep_note_languages(auto, Text, Languages) :-
    !,
    ep_auto_languages(Text, Languages).
ep_note_languages(Language, _, [Language]).

%% ep_derived(+Text, +Languages, -Note, -D): the task's programs, kept or
%% derived now and kept, written in Languages; D the functions written.
ep_derived(Text, Languages, Note, D) :-
    reason_version(V),
    (   ep_derive_done(Text, V, _)
    ->  true
    ;   ep_derive_tasks(Text, Tasks),
        Tasks \== [],
        ep_restate_backend,
        pla_model
    ->  ep_derive_options(Options),
        ep_derive_all(Tasks, Options, [], Fns),
        ep_derive_keep(Text, V, Fns)
    ;   fail
    ),
    !,
    findall(fn(Task, Lines, Program),
            ( ep_derive_fn(Text, V, _, Task, Lines, Kept),
              ep_ir_unkept(Kept, Program) ),
            Fns1),
    findall(Sec, ( member(Fn, Fns1), ep_derive_section(Fn, Languages, Sec) ), Secs),
    length(Secs, D),
    (   D > 0 -> ep_derive_note_text(Secs, Note) ; Note = '' ).
ep_derived(_, _, '', 0).

%% A row a function, then the task's. A store that refuses a row (a clause
%% past its page) keeps what it took, and the rows kept are what the note
%% is written from.
ep_derive_keep(Text, V, Fns) :-
    forall(nth1(I, Fns, fn(Task, Lines, Program)),
           (   ep_ir_kept(Program, Kept),
               catch(assertz(ep_derive_fn(Text, V, I, Task, Lines, Kept)), _, true)
           )),
    length(Fns, N),
    catch(assertz(ep_derive_done(Text, V, N)), _, true).

%% A string does not survive the store (it comes back as codes), and the
%% IR holds its string constants as strings (string(S)): each is kept as
%% '$ir_str'(Atom).
ep_ir_kept(T0, T) :-
    (   string(T0)
    ->  atom_string(A, T0), T = '$ir_str'(A)
    ;   compound(T0)
    ->  T0 =.. [F|As0], maplist(ep_ir_kept, As0, As), T =.. [F|As]
    ;   T = T0
    ).

ep_ir_unkept(T0, T) :-
    (   compound(T0), T0 = '$ir_str'(A), atom(A)
    ->  atom_string(A, T)
    ;   compound(T0)
    ->  T0 =.. [F|As0], maplist(ep_ir_unkept, As0, As), T =.. [F|As]
    ;   T = T0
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

%% ---- the functions, in order ----------------------------------------------
%%
%% ep_derive_all(+Tasks, +Options, +Known, -Fns): each task's function in
%% the order the task names them, ONE TASK'S FUNCTIONS SHARING THEIR
%% CONCEPTS (since 2.24.0): a function's derive knows the concepts the
%% functions before it made (program_derive/3's known(Concepts)), so a
%% concept made and checked once is called again and asked nothing. In
%% the auto model's fourth live run (2.23.0) `count_primes' derived an
%% `is_prime' of its own beside the task's, and the note held two
%% definitions of one name. A function method B made none of adds
%% nothing.
%%
%% A FUNCTION A LATER ONE'S NAME NAMES IS BUILT AGAIN (since 2.24.4): where
%% an earlier function reaches a concept of its own that a later function
%% of the task is named (count_primes before is_prime: count_primes's
%% helper is_prime), the earlier function is built again with the later
%% function's concepts in place of its own, with no model
%% (program_rebuild/4), and kept so where every fact and edge holds; so
%% the note has one definition of the name, the task's.
ep_derive_all(Tasks, Options, Known, Fns) :-
    ep_derive_each(Tasks, Options, Known, Ds),
    ep_derive_settle(Ds, Fns).

ep_derive_each([], _, _, []).
ep_derive_each([F-Task|Tasks], Options, Known, Ds) :-
    (   ep_derive_one(F-Task, [known(Known)|Options], Fn, Made)
    ->  Ds = [d(F, Fn, Made)|Ds1],
        ep_known_add(Made, Known, Known1)
    ;   Ds = Ds1,
        Known1 = Known
    ),
    ep_derive_each(Tasks, Options, Known1, Ds1).

%% Each function, built again where a later function is named by one of
%% its own concepts and the build holds; else as it was made.
ep_derive_settle([], []).
ep_derive_settle([d(F, Fn, Made)|Ds], [Fn1|Fns]) :-
    findall(MG, ( member(d(G, _, MG), Ds), G \== F,
                  memberchk(concept(G, _, _, _, _, _), Made) ), MGs),
    (   MGs \== [],
        foldl(ep_concepts_over, MGs, Made, Made1),
        program_rebuild(F, Made1, [], planned(P, _, Reached)),
        Fn = fn(Task, _, _)
    ->  findall(L, member(concept(_, _, L, _, _, _), Reached), Lines),
        Fn1 = fn(Task, Lines, P)
    ;   Fn1 = Fn
    ),
    ep_derive_settle(Ds, Fns).

%% Concepts with those of Over put in place of the ones of their names,
%% and the rest of Over after them.
ep_concepts_over(Over, Cs0, Cs) :-
    findall(C1, ( member(C, Cs0), C = concept(N, _, _, _, _, _),
                  (   member(O, Over), O = concept(N, _, _, _, _, _) -> C1 = O ; C1 = C ) ), Cs1),
    findall(O, ( member(O, Over), O = concept(N, _, _, _, _, _),
                 \+ memberchk(concept(N, _, _, _, _, _), Cs0) ), New),
    append(Cs1, New, Cs).

%% The concepts known, and those of Made that no known one names after
%% them.
ep_known_add(Made, Known, Known1) :-
    findall(C, ( member(C, Made), C = concept(N, _, _, _, _, _),
                 \+ memberchk(concept(N, _, _, _, _, _), Known) ), New),
    append(Known, New, Known1).

%% ---- one function ---------------------------------------------------------
%%
%% ep_derive_one(+F-Task, +Options, -fn(Task, Lines, Program), -Made): the
%% program method B made for Task, in the IR, and the definitions of the
%% concepts it reaches; Made those concepts as program_derive/3's terms.
%% No language yet: the note writes it.
ep_derive_one(F-Task, Options, fn(Task, Lines, Program), Made) :-
    catch(program_derive(Task, [name(F)|Options], Result), _, fail),
    Result = planned(Program, _, _),
    catch(nb_getval('$dv_final', Root-Known), _, fail),
    Root \== none,
    dv_reached(Root, Known, Cs),
    findall(Line, ( member(c(_, _, _, def(_, _, _, _, _, Line)), Cs),
                    atom(Line), Line \== '' ), Lines),
    program_derive_concepts(Made).

%% A function's section: its program written in each of the languages
%% (program_source/3), those a writer refuses left out; none written, no
%% section.
ep_derive_section(fn(Task, Lines, Program), Languages, sec(Task, Lines, Codes)) :-
    findall(L-Code, ( member(L, Languages),
                      catch(program_source(L, Program, Cs), _, fail),
                      text_to_string(Cs, S),
                      atom_string(Code, S) ), Codes),
    Codes \== [].

%% ---- the note ------------------------------------------------------------------

ep_derive_note_text(Secs, Note) :-
    findall(T, ( member(sec(Task, Lines, Codes), Secs),
                 findall(DL, ( member(L, Lines), format(atom(DL), '- ~w', [L]) ), DLs),
                 atomic_list_concat(DLs, '\n', Defs),
                 findall(B, ( member(Lang-Code, Codes),
                              ep_derive_fence(Lang, Fence),
                              format(atom(B), '```~w~n~w```', [Fence, Code]) ), Bs),
                 atomic_list_concat(Bs, '\n\n', Blocks),
                 format(atom(T), '## ~w~n~n~w~n~n~w', [Task, Defs, Blocks]) ),
            Ts),
    atomic_list_concat(Ts, '\n\n', Body),
    format(atom(Note),
           '~n~n# The functions the reasoning derived~n~nThe repository''s reasoner (method B) made a program for each function this task names: a model gave definitions and facts, the reasoner found definitions from the facts itself, and the program was checked on the facts, on the edges of its inputs and on bigger inputs. Under each function are the definitions it used, one a line, then the program as the reasoner wrote it, in each language the request is for. Use them where they fit; the task decides what is right, and the files, names and interfaces are the task''s.~n~n~w',
           [Body]).

ep_derive_fence(python, python) :- !.
ep_derive_fence(c, c) :- !.
ep_derive_fence(cocolog, prolog) :- !.
ep_derive_fence(_, '').

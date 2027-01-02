%% coding/bench/facts/drive.pl -- runs one Cocolog program on the cases of a
%% task, and says which are right. The same file judges both sides.
%%
%%     cocolog -s drive.pl -- PROGRAM CASES NAME RESULT-TYPE PARAMETER-TYPE...
%%
%% A line for each case that is not right (five at most), and at the end
%% `RIGHT r OF n'. Exit 0 where all are right.
%%
%% THE PROGRAM MAY DEFINE ANY NAME. It is consulted beside this file, and a
%% predicate that it defines under a library's name (append/3, digits/2) is its own
%% from then on, for this file's calls too. So each name here begins with fd_, all that
%% needs a library is worked out before the program is read (fd_case/4), and after it
%% stand control constructs, ISO built-ins and this file's own predicates alone.

:- use_module(library(json)).

main :-
    current_prolog_flag(argv, [_, Program, CasesFile, Name, Result|Types]),
    read_file_to_codes(CasesFile, Cs), json_parse(Cs, Cases),
    findall(C, ( member(json(Case), Cases), fd_case(Case, Result, Types, C) ), Cs1),
    length(Cs1, Total),
    nb_setval('$fd_said', 0), nb_setval('$fd_endless', 0), nb_setval('$fd_right', 0),
    fd_no_warnings, consult(Program),
    fd_all(Cs1, Name, Result),
    nb_getval('$fd_right', Right),
    format("~nRIGHT ~d OF ~d~n", [Right, Total]),
    ( Right =:= Total -> halt(0) ; halt(1) ).

%% a name that is there once in a clause is no error of the program
fd_no_warnings :-
    catch(( style_check(-singleton), style_check(-discontiguous), style_check(-no_effect) ), _, true).

%% c(Arguments, TheirText, Want, WantText): Want is raises(Name) or is(Value)
fd_case(Case, Result, Types, c(Args, AT, Want, WT)) :-
    memberchk(args-Args0, Case), maplist(fd_given, Types, Args0, Args),
    findall(T, ( member(A, Args0), fd_text(A, T) ), Ts), atomic_list_concat(Ts, ', ', AT),
    (   memberchk(raises-E, Case) -> Want = raises(E), atom_concat('raises ', E, WT)
    ;   memberchk(result-V0, Case), fd_given(Result, V0, V), Want = is(V), fd_text(V0, WT0), atom_concat('is ', WT0, WT)
    ).

fd_given(int, V, V) :- !.
fd_given(float, V, F) :- !, F is float(V).
fd_given(bool, @(B), B) :- !.
fd_given(string, A, S) :- !, atom_string(A, S).
fd_given(T, L, Vs) :- fd_list_of(T, E), maplist(fd_given(E), L, Vs).

fd_text(V, T) :- json_codes(V, Cs), atom_codes(T0, Cs), fd_cut(T0, T).

%% ---- from here on the program is there ----------------------------------------

fd_all([], _, _).
fd_all([C|Cs], Name, Result) :-
    nb_getval('$fd_endless', E),
    (   E >= 5 -> true                          % five that do not end: the others are not run
    ;   ( fd_right(C, Name, Result) -> nb_getval('$fd_right', R0), R is R0 + 1, nb_setval('$fd_right', R) ; true ),
        fd_all(Cs, Name, Result)
    ).

%% One case runs for 60 million inferences at most, some seconds.
fd_right(c(Args, AT, Want, WT), Name, Result) :-
    fd_with(Args, Got, All), Goal =.. [Name|All],
    (   catch(call_with_inference_limit(once(Goal), 60000000, Ended), Ball, true)
    ->  (   nonvar(Ball) -> fd_error_name(Ball, E), Was = raised(E)
        ;   Ended == inference_limit_exceeded -> Was = no_end, nb_getval('$fd_endless', K0), K is K0 + 1, nb_setval('$fd_endless', K)
        ;   Was = gave(Got)
        )
    ;   Was = failed
    ),
    (   Want = raises(W), Was = raised(E1), E1 == W -> true
    ;   Want = is(W), Was = gave(G), fd_same(Result, G, W) -> true
    ;   fd_say(Name, AT, WT, Was), fail
    ).

fd_with([], G, [G]).
fd_with([A|As], G, [A|Bs]) :- fd_with(As, G, Bs).

fd_list_of(T, E) :- atom_concat('list(', R, T), atom_concat(E, ')', R).

fd_same(int, G, W) :- !, integer(G), G =:= W.
fd_same(float, G, W) :- !, number(G), abs(G - W) =< 1.0e-9 * max(1.0, abs(W)).
fd_same(bool, G, W) :- !, G == W.
fd_same(string, G, W) :- !, string(G), G == W.
fd_same(T, G, W) :- fd_list_of(T, E), fd_same_all(G, W, E).

fd_same_all(G, _, _) :- var(G), !, fail.
fd_same_all([], [], _).
fd_same_all([G|Gs], [W|Ws], E) :- nonvar(G), fd_same(E, G, W), fd_same_all(Gs, Ws, E).

fd_error_name(program_error(N), N) :- !.
fd_error_name(error(program_error(N), _), N) :- !.
fd_error_name(Ball, Ball).

fd_say(Name, AT, WT, Was) :-
    nb_getval('$fd_said', N0),
    (   N0 < 5
    ->  N is N0 + 1, nb_setval('$fd_said', N), fd_was_text(Was, GT),
        format("~w(~w) ~w, and the program ~w~n", [Name, AT, WT, GT])
    ;   true
    ).

fd_was_text(raised(E), T) :- format(atom(T0), '~q', [E]), fd_cut(T0, T1), atom_concat('raises ', T1, T).
fd_was_text(no_end, 'does not end in 60 million inferences').
fd_was_text(failed, 'fails').
fd_was_text(gave(G), T) :- format(atom(T0), '~q', [G]), fd_cut(T0, T1), ( string(G) -> K = 'gives the string ' ; atom(G), G \== [] -> K = 'gives the atom ' ; K = 'gives ' ), atom_concat(K, T1, T).

fd_cut(A, B) :- atom_length(A, L), ( L =< 300 -> B = A ; sub_atom(A, 0, 300, _, B0), atom_concat(B0, '...', B) ).

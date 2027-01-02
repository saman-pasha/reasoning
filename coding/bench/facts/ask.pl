%% coding/bench/facts/ask.pl -- what the two sides are asked.
%%
%%     fa_task_text(+Task, -Text)
%%     fa_question(+Lang, +Task, -System, -User)
%%     fa_again(+Lang, +Task, +Program, +Said, -System, -User)
%%
%% ONE TEXT. fa_task_text/2 is the task as both sides get it: the signature, the
%% description and the open examples with their results. The reasoning is given this text
%% and nothing else. The model alone is given it with what a programmer must know to
%% write the function in that language: how a value looks there and how an error is
%% raised. It is told that Cocolog is a Prolog.

:- use_module('coding/bench/facts/judge.pl').
:- use_module(library(json)).

fa_task_text(Task, Text) :-
    fj_get(Task, name, Name), fj_get(Task, params, PJ), fj_get(Task, returns, R), fj_get(Task, text, T), fj_get(Task, examples, Es),
    findall(A, ( member(P, PJ), fj_get(P, name, N), fj_get(P, type, PT), atomic_list_concat([N, ': ', PT], A) ), As), atomic_list_concat(As, ', ', AT),
    findall(E, ( member(C, Es), fa_case_text(Name, C, E) ), Ls), atomic_list_concat(Ls, '; ', ET),
    atomic_list_concat([Name, '(', AT, ') -> ', R, ': ', T, ' Examples: ', ET, '.'], Text).

fa_case_text(Name, json(Case), Text) :-
    memberchk(args-Vs, Case), findall(A, ( member(V, Vs), fa_value_text(V, A) ), As), atomic_list_concat(As, ', ', AT),
    (   memberchk(raises-E, Case) -> atomic_list_concat([' raises ', E], W)
    ;   memberchk(result-V, Case), fa_value_text(V, VT), atomic_list_concat([' is ', VT], W)
    ),
    atomic_list_concat([Name, '(', AT, ')', W], Text).

fa_value_text(V, T) :- json_codes(V, Cs), atom_codes(T, Cs).

fa_system('You write small programs. The reader uses nothing but the program, so you reply with the program alone, in one code block.').

fa_question(Lang, Task, System, User) :-
    fa_system(System), fa_task_text(Task, Text), fa_rules(Lang, Task, First, Rules),
    atomic_list_concat([First, '\n\nTASK:\n', Text, '\n\nTHE PROGRAM:\n', Rules], User).

fa_again(Lang, Task, Program, Said, System, User) :-
    fa_question(Lang, Task, System, User0),
    atomic_list_concat([User0, '\n\nYOUR LAST PROGRAM:\n```\n', Program, '\n```\n\nIT WAS RUN ON THE EXAMPLES, AND THIS WAS THE OUTPUT:\n', Said,
                        '\n\nReply with the whole program again, corrected, in one code block.'], User).

fa_rules(python, Task, 'Write a Python 3 program that defines this function.', Rules) :-
    fj_get(Task, name, Name), fa_names(Task, Ns), atomic_list_concat(Ns, ', ', NT),
    format(atom(R1), '- It defines ~w(~w) at its top level. An int is an int, a float is a float, a bool is a bool, a string is a str, and a list is a list.~n', [Name, NT]),
    ( fj_has_error(Task) -> R2 = '- Where the task says that it raises NAME, it does raise ValueError("NAME").\n' ; R2 = '' ),
    R3 = '- It uses the standard library alone. It does nothing as it is loaded: no input, no output, no test.',
    atomic_list_concat([R1, R2, R3], Rules).
fa_rules(c, Task, 'Write a C program that defines this function.', Rules) :-
    fj_task_h(Task, H), fj_c_signature(Task, Sig),
    format(atom(R1), '- It begins with #include "task.h". That file is there already, and holds:~n~n~w~n- It defines ~w~n  where an int is an int64_t, a float is a double, and a string is an array of code points with its length.~n', [H, Sig]),
    ( fj_has_error(Task) -> R2 = '- Where the task says that it raises NAME, it calls fail("NAME"), which does not come back.\n' ; R2 = '' ),
    R3 = '- It does not change its arguments. What it returns can be made with malloc, and need not be freed.\n- It uses the C standard library alone, and has no main. It is compiled by clang as C17.',
    atomic_list_concat([R1, R2, R3], Rules).
fa_rules(cocolog, Task, 'Write a Cocolog program that defines this function as a predicate. Cocolog is a Prolog: its syntax and its built-in predicates are those of SWI-Prolog 9.', Rules) :-
    fj_get(Task, name, Name), fa_names(Task, Ns0), findall(V, ( member(N, Ns0), fa_variable(N, V) ), Vs), atomic_list_concat(Vs, ', ', VT), length(Vs, K), K1 is K + 1,
    format(atom(R1), '- It defines ~w/~d: ~w(~w, Result). It is called with its inputs bound, and binds Result; its first answer counts.~n- An int is an integer, a float is a float, a bool is the atom true or the atom false, a string is a string object (no atom and no list of codes), and a list is a list.~n', [Name, K1, Name, VT]),
    ( fj_has_error(Task) -> R2 = '- Where the task says that it raises NAME, it does throw(program_error(NAME)).\n' ; R2 = '' ),
    R3 = '- An integer has 64 bits; there are no bigger ones.\n- The line `:- set_prolog_flag(double_quotes, string).\' stands before your program already.\n- It uses built-in predicates and the libraries lists, apply and aggregate alone, which are loaded already. It does nothing as it is loaded: no directive that runs a goal, no main, no test.',
    atomic_list_concat([R1, R2, R3], Rules).

fa_names(Task, Ns) :- fj_get(Task, params, PJ), findall(N, ( member(P, PJ), fj_get(P, name, N) ), Ns).

%% a parameter's name as a Prolog variable: max_stops is MaxStops
fa_variable(N, V) :-
    atomic_list_concat(Ws, '_', N),
    findall(C, ( member(W, Ws), W \== '', sub_atom(W, 0, 1, _, H), sub_atom(W, 1, _, 0, T), upcase_atom(H, U), atom_concat(U, T, C) ), Cs),
    atomic_list_concat(Cs, V).

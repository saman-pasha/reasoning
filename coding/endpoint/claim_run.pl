%% coding/endpoint/claim_run.pl -- ONE CLAIM'S CHECK, RUN APART (2.25.0).
%%
%%     cocolog -s coding/endpoint/claim_run.pl -- FILE
%%
%% FILE is one block a model wrote for the claim check (claims.pl): a
%% Prolog file with a fact `claim(Text)', the clauses the claim is about,
%% and `check', a goal that succeeds only where the claim is true. This
%% program reads the file's terms WITHOUT RUNNING THEM, refuses what a
%% check may not do, then consults the file and proves `check' under an
%% inference limit. It writes ONE line, `verdict(Claim, V).', where V is
%%
%%     holds           check succeeded
%%     fails           check failed: the claim is not true of the clauses
%%     error(Text)     check, or the consult, raised; Text is the ball
%%     limit           check did not end in CLAIM_RUN_INFERENCES
%%     refused(Why)    the file asks for what a check may not do
%%     syntax(Text)    the file does not read
%%
%% The endpoint runs it in a directory of its own, under `timeout', and
%% reads the line (claims.pl, ep_claim_run/3). A process of its own keeps
%% a check's clauses and its failures out of the endpoint.
%%
%% WHAT A CHECK MAY NOT DO. A directive other than dynamic/1 and
%% discontiguous/1; a head named main/0 or `$cr_...', which are this
%% program's; and any term that names a file, a process, the network, the
%% environment, a load, a flag or a halt, anywhere in the file, as a goal
%% or as data (`cr_denied/1'). This is a guard against a mistake, not
%% against a hostile writer: the model that writes the check already runs
%% commands in the agent. The timeout and the inference limit stop a check
%% that does not end.

:- use_module(library(stream)).

main :-
    current_prolog_flag(argv, Argv),
    append(_, [File], Argv),
    '$cr_verdict'(File, Claim, V),
    writeq(verdict(Claim, V)),
    write('.'),
    nl.

'$cr_verdict'(File, Claim, V) :-
    catch('$cr_terms'(File, Terms), E, true),
    (   nonvar(E)
    ->  Claim = '',
        '$cr_text'(E, T),
        V = syntax(T)
    ;   '$cr_claim'(Terms, Claim),
        (   '$cr_refused'(Terms, Why)
        ->  V = refused(Why)
        ;   '$cr_run'(File, V)
        )
    ).

'$cr_terms'(File, Terms) :-
    setup_call_cleanup(open(File, read, S),
                       '$cr_read'(S, Terms),
                       close(S)).

'$cr_read'(S, Terms) :-
    read_term(S, T, []),
    (   T == end_of_file
    ->  Terms = []
    ;   Terms = [T|Rest],
        '$cr_read'(S, Rest)
    ).

'$cr_claim'(Terms, Claim) :-
    (   member(T, Terms),
        nonvar(T),
        T = claim(C),
        atomic(C)
    ->  atom_string(Claim, C)
    ;   Claim = ''
    ).

%% The first reason a file is refused, in this order.
'$cr_refused'(Terms, Why) :-
    (   member(T, Terms), var(T)
    ->  Why = 'a variable is no clause'
    ;   \+ ( member(T, Terms), '$cr_head'(T, check) )
    ->  Why = 'no clause of check/0'
    ;   member((:- D), Terms),
        \+ '$cr_directive'(D)
    ->  '$cr_text'(D, DT),
        format(atom(Why), 'the directive ~w', [DT])
    ;   member(T, Terms),
        '$cr_head'(T, H),
        '$cr_own'(H)
    ->  functor(H, N, A),
        format(atom(Why), 'a clause of ~q, which is the runner''s', [N/A])
    ;   member(T, Terms),
        '$cr_name_in'(T, N),
        '$cr_denied'(N)
    ->  format(atom(Why), 'the name ~q', [N])
    ).

'$cr_head'(T, H) :-
    nonvar(T),
    (   T = (H0 :- _) -> true
    ;   T = (:- _) -> fail
    ;   H0 = T
    ),
    callable(H0),
    H = H0.

'$cr_directive'(D) :- var(D), !, fail.
'$cr_directive'(dynamic(_)).
'$cr_directive'(discontiguous(_)).

'$cr_own'(H) :-
    functor(H, N, A),
    (   N == main, A == 0
    ->  true
    ;   atom(N),
        sub_atom(N, 0, _, _, '$cr_')
    ).

%% Every atom of a term, and the name of every compound in it.
'$cr_name_in'(T, N) :- atom(T), !, N = T.
'$cr_name_in'(T, N) :-
    compound(T),
    (   functor(T, N, _)
    ;   arg(_, T, A),
        '$cr_name_in'(A, N)
    ).

'$cr_denied'(N) :- '$cr_deny'(N), !.
'$cr_denied'(N) :-
    atom(N),
    member(P, [proc_, tcp_, http_, curl_, tls_, ws_, thread_, mutex_,
               zigurat_, kb_, file_, tmp_, set_stream, set_prolog,
               '$trace']),
    sub_atom(N, 0, _, _, P),
    !.

'$cr_deny'(shell).
'$cr_deny'(process_create).
'$cr_deny'(open).
'$cr_deny'(open_null_stream).
'$cr_deny'(see).
'$cr_deny'(tell).
'$cr_deny'(append_file_from_codes).
'$cr_deny'(write_file_from_codes).
'$cr_deny'(read_file_to_codes).
'$cr_deny'(read_file_to_string).
'$cr_deny'(read_file_to_terms).
'$cr_deny'(delete_file).
'$cr_deny'(delete_directory).
'$cr_deny'(rename_file).
'$cr_deny'(make_directory).
'$cr_deny'(directory_files).
'$cr_deny'(exists_file).
'$cr_deny'(exists_directory).
'$cr_deny'(access_file).
'$cr_deny'(absolute_file_name).
'$cr_deny'(working_directory).
'$cr_deny'(chdir).
'$cr_deny'(consult).
'$cr_deny'(load_files).
'$cr_deny'(ensure_loaded).
'$cr_deny'(use_module).
'$cr_deny'(include).
'$cr_deny'(initialization).
'$cr_deny'(at_halt).
'$cr_deny'(halt).
'$cr_deny'(getenv).
'$cr_deny'(setenv).
'$cr_deny'(unsetenv).
'$cr_deny'(sleep).
'$cr_deny'(async_run).
'$cr_deny'(go).
'$cr_deny'(run_isolated).
'$cr_deny'(garbage_collect).
'$cr_deny'(abolish).
'$cr_deny'(redefine_system_predicate).
'$cr_deny'(op).

'$cr_run'(File, V) :-
    (   catch(consult(File), E, true)
    ->  true
    ;   E = consult_failed
    ),
    (   nonvar(E)
    ->  '$cr_text'(E, T),
        V = error(T)
    ;   '$cr_limit'(Limit),
        catch(call_with_inference_limit(check, Limit, R), E2, true)
    ->  (   nonvar(E2)
        ->  '$cr_text'(E2, T2),
            V = error(T2)
        ;   R == inference_limit_exceeded
        ->  V = limit
        ;   V = holds
        )
    ;   V = fails
    ).

'$cr_limit'(N) :-
    (   catch(getenv('CLAIM_RUN_INFERENCES', A), _, fail),
        atom_number(A, N0),
        integer(N0),
        N0 > 0
    ->  N = N0
    ;   N = 20000000
    ).

%% A ball or a term as text, no longer than 400 characters.
'$cr_text'(E, T) :-
    format(atom(T0), '~q', [E]),
    atom_length(T0, L),
    (   L > 400
    ->  sub_atom(T0, 0, 400, _, T1),
        atom_concat(T1, '...', T)
    ;   T = T0
    ).

%% coding/workflow/cases.pl -- evaluate a domain's benchmark task cases
%% against the workflow implementation (not the reference).
%%
%%     wf_cases_check(+Domain, +Knowledge, +Cases, -Result)
%%
%% Cases are case(Id, Ops, Expected) terms, Ops a list of
%% op(OpName, Args) as in traces. Result is
%% wf_cases(Pass, Right, Total, Wrong), Pass yes exactly when there are cases
%% and every one gives Expected.

:- use_module(library(json)).

wf_cases_check(Domain, K, Cases, wf_cases(Pass, Right, Total, Wrong)) :-
    findall(Id-Said-Got,
            ( member(case(Id, Ops, Said), Cases),
              wf_case_get(Domain, K, Ops, Got),
              \+ wf_case_same(Said, Got)
            ),
            Wrong),
    length(Cases, Total),
    length(Wrong, NWrong),
    Right is Total - NWrong,
    (   Wrong == [], Total > 0
    ->  Pass = yes
    ;   Pass = no
    ).

wf_case_get(Domain, K, Ops, Got) :-
    (   catch(wf_case_run(Domain, K, Ops, Got0), E, Got0 = error(E))
    ->  Got = Got0
    ;   Got = error(operation_failed)
    ).

wf_case_run(Domain, K, Ops, Got) :-
    initial_state(Domain, K, S0),
    wf_case_ops(Domain, K, Ops, S0, S),
    observe(Domain, S, Got).

wf_case_ops(_, _, [], S, S) :- !.
wf_case_ops(Domain, K, [op(Name, Args)|Rest], S, Out) :-
    operation(Domain, Name, S, Args, K, Next),
    wf_case_ops(Domain, K, Rest, Next, Out).

wf_case_same(A, B) :-
    A == B.

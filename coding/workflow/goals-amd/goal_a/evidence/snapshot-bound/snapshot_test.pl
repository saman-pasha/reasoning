:- use_module('/tmp/opencode/runner_testcopy.pl').

main :-
    ga_repo_snapshot_atom('/tmp/opencode/snaprepo', T1),
    atom_length(T1, L1),
    ( sub_atom(T1, _, _, _, 'SNAPSHOT: 2 files') -> Note1 = yes ; Note1 = no ),
    ( sub_atom(T1, _, _, _, 'alpha') -> A1 = yes ; A1 = no ),
    format('small len=~w note=~w alpha=~w~n', [L1, Note1, A1]),
    ga_repo_snapshot_atom('/tmp/opencode/snaprepo_big', T2),
    atom_length(T2, L2),
    ( sub_atom(T2, _, _, _, 'FILE TRUNCATED') -> Tr2 = yes ; Tr2 = no ),
    format('big len=~w truncated=~w~n', [L2, Tr2]),
    ga_repo_snapshot_atom('/tmp/opencode/snaprepo_many', T3),
    atom_length(T3, L3),
    ( sub_atom(T3, _, _, _, 'SNAPSHOT BOUNDED: 200 of 205') -> Bn3 = yes ; Bn3 = no ),
    format('many len=~w bounded=~w~n', [L3, Bn3]),
    ga_repo_snapshot_atom('/tmp/opencode/snaprepo_total', T4),
    atom_length(T4, L4),
    ( sub_atom(T4, _, _, _, 'FILE TRUNCATED') -> Tr4 = yes ; Tr4 = no ),
    ( L4 < 300000 -> Limit4 = yes ; Limit4 = no ),
    format('total len=~w truncated=~w limit_ok=~w~n', [L4, Tr4, Limit4]).

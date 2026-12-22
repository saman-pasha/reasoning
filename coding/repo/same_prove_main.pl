%% coding/repo/same_prove_main.pl -- same_prove.pl from a shell:
%%   cocolog -s coding/repo/same_prove_main.pl -- WORK JOBS MOST RULES FORMS DIR...
%%   RULES: names with a comma between, or all; the programs with a main under each DIR, and FORMS (0: none) of the
%%   review's forms beside each small program that a rule changes. Exit 1 where a rule is wrong
:- use_module('coding/repo/same_prove.pl').
:- use_module('coding/repo/mend.pl').
main :-
    current_prolog_flag(argv, [_, W, JA, MA, RA, FA|Ds]), atom_number(JA, J), atom_number(MA, M), atom_number(FA, K),
    ( RA == all -> sw_names_all(Ns) ; atomic_list_concat(As, ',', RA), findall(N, ( member(A, As), ( atomic_list_concat([R, IA], ':', A), atom_number(IA, I) -> N = R:I ; N = A ) ), Ns) ),
    sp_ready(Ns), findall(P, ( member(D, Ds), sp_dir(D, P) ), Ps0), length(Ps0, N0),
    ( K =:= 0 -> Ps = Ps0 ; findall(P, ( member(P0, Ps0), sp_beside(P0, Ns, K, P) ), Ps) ), length(Ps, N1), format("~w programs with a main, ~w to ask~n", [N0, N1]),
    sp_reference(C, Cxx), same_prove(Ns, Ps, [work(W), jobs(J), most(M), ref(C, Cxx)], Proofs),
    forall(member(proof(N, S, X, Bad), Proofs), ( length(Bad, B), format("~w: ~w same, ~w wrong, ~w not asked~n", [N, S, B, X]), forall(( nth1(I, Bad, bad(Id, V, F)), I =< 12 ), format("    ~w ~w ~w~n", [V, Id, F])) )),
    ( member(proof(_, _, _, [_|_]), Proofs) -> halt(1) ; halt(0) ).

sp_dir(D, p(P, L, Fl, Dir, A)) :-
    review_sh('find ''~w'' -name ''*.c'' -o -name ''*.cpp'' | sort | xargs grep -l ''main *('' 2>/dev/null', [D], 60000, O, _), atomic_list_concat(Fs, '\n', O), member(P, Fs), P \== '',
    catch(read_file_to_codes(P, Cs), _, fail), length(Cs, Len), Len < 20000, atom_codes(A, Cs), ( atom_concat(FB, '.c', P) -> L = c ; atom_concat(FB, '.cpp', P), L = cpp ), mend_flags('', FB, A, Fl), mend_dir(P, Dir).
%% K forms of a program that some rule changes, each one that a rule changes still
sp_beside(p(Id, L, Fl, Dir, A), Ns, K, P) :-
    \+ sp_apart(A), atom_length(A, Len), Len < 2500, \+ ( sub_atom(A, _, _, R0, '#include <'), sub_atom(A, _, R0, 0, T0), \+ ( member(H, ['cstdio>', 'stdio.h>', 'cstdlib>', 'stdlib.h>', 'cstring>', 'string.h>', 'cstdint>', 'stdint.h>', 'cstddef>', 'stddef.h>']), sub_atom(T0, 0, _, _, H) ) ), member(N, Ns), sp_fires(N, L, A), !, c_program(A, Nd),
    findall(F, ( member(R, [collide, shadow, retype, wrap, swap, space]), findall(X, c_form(R, L, Nd, _, X), Xs), length(Xs, NX), NX > 0, atom_length(Id, Z), between(1, K, I), J is (I * 7919 + Z * 31) mod NX, nth0(J, Xs, X), c_text(X, F) ), Fs0), sort(Fs0, Fs),
    ( P = p(Id, L, Fl, Dir, A) ; nth1(I, Fs, F), format(atom(Id1), '~w#~w', [Id, I]), P = p(Id1, L, Fl, Dir, F) ).
sp_reference(C, Cxx) :- ( getenv('LLVM', V), V \== '' -> atom_concat(V, '/bin/clang', C), atom_concat(V, '/bin/clang++', Cxx) ; C = clang, Cxx = 'clang++' ).

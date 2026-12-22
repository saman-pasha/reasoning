%% coding/repo/mend_main.pl -- mend.pl from a shell (coding/endpoint/tools/mend.sh):
%%   cocolog -s coding/repo/mend_main.pl -- REPO WORK JOBS FILE...
%%   FILE is a C or C++ program the repository's compiler gets wrong; its first line may give flags, `// FLAGS: ...'.
%%   With no FILE the loop looks for them itself (seek.pl), MEND_SEEK seconds and with the seed MEND_SEED
:- use_module('coding/repo/mend.pl').
:- use_module('coding/repo/seek.pl').
main :-
    current_prolog_flag(argv, [_, Repo, W, JA|Fs]), atom_number(JA, J),
    ( Fs == [] -> main_number('MEND_SEEK', 60, S), main_number('MEND_SEED', 1, D), atom_concat(W, '/seek', WS), seek(Repo, [work(WS), jobs(J), seconds(S), seed(D)], Ps)
    ; findall(p(F, L, Fl, A), ( member(F, Fs), read_file_to_codes(F, Cs), atom_codes(A, Cs), ( atom_concat(FB, '.c', F) -> L = c ; atom_concat(FB, '.cpp', F), L = cpp ), mend_flags('', FB, A, Fl) ), Ps) ),
    ( getenv('MEND_RULES', RA), RA \== '' -> atomic_list_concat(Rs, ',', RA), O1 = [rules(Rs)] ; O1 = [] ),
    ( mend(Repo, Ps, [work(W), jobs(J)|O1], M) -> true ; format("the loop has no change that mends any of them~n"), halt(1) ),
    M = mended(Faults, Ids, Rules, _, Lost, Tree), length(Faults, NF), length(Ids, NI),
    format("~w of ~w faults mended by ~w; the repository's programs lost: ~w~nthe tree: ~w~nthe change: ~w/mend.patch~n", [NI, NF, Rules, Lost, Tree, W]),
    findall(P, ( member(P, Ps), P = p(Id, _, _, _), memberchk(f(Id, _), Faults), \+ memberchk(Id, Ids) ), Left), mend_left(Left, Tree, Hs),
    forall(member(f(Id, V), Faults), ( memberchk(Id, Ids) -> format("mended ~w (~w)~n", [Id, V]) ; memberchk(h(Id, HRs), Hs), ( HRs == [] -> H = 'no form of its meaning is right' ; atomic_list_concat(HRs, ', ', HA), atom_concat('right in the form of: ', HA, H) ), format("open ~w (~w): ~w~n", [Id, V, H]) )),
    ( NI > 0 -> halt(0) ; halt(1) ).
main_number(V, D, N) :- ( getenv(V, A), atom_number(A, N) -> true ; N = D ).

%% coding/repo/seek.pl -- THE LOOP LOOKS FOR A TRANSLATOR'S FAULTS BY ITSELF (2.102.0).
%%
%% The review judges a change; this judges the repository as it stands: the
%% small programs it has are the seeds, the review's forms beside them go to
%% the reference and to the repository's compiler, and what the compiler gets
%% wrong or refuses is made small, one of a kind kept. What it finds is what
%% mend.pl takes. No model is asked, and nothing says beforehand where to look.
%%
%% A translator may refuse on purpose what the reference takes (cicilang: a
%% program that leaks). Its own programs say so: those of them that it
%% refuses as they stand are there to be refused, and what they are refused
%% for is a rule of the repository, not a fault.
%%
%%   seek(+Repo, +Opts, -Programs)
%%       Opts      work(Dir)     an empty directory; the programs are left in Dir/found
%%                 jobs(J)       programs at a time (2)
%%                 seconds(S)    for the forms (60); making them small takes 9 s each at most
%%                 seed(N)       another seed deals other forms (1)
%%                 seeds(N)      of the repository's programs at most (170)
%%                 most(M)       this many at most (60)
%%       Programs  [p(File, c|cpp, Flags, Text), ...]

:- use_module('coding/repo/review.pl').
:- use_module('coding/repo/c_forms.pl').

seek(Repo0, Opts, Ps) :-
    absolute_file_name(Repo0, Repo), seek_opt(work('.'), Opts, work(W0)), absolute_file_name(W0, W), seek_opt(jobs(2), Opts, jobs(J)), seek_opt(seconds(60), Opts, seconds(Secs)), seek_opt(seed(1), Opts, seed(Seed)), seek_opt(seeds(170), Opts, seeds(Many)), seek_opt(most(60), Opts, most(Most)),
    review_sh('mkdir -p ''~w/p'' ''~w/found''', [W, W], 60000, _, 0), review_target(Repo, T),
    nb_setval('$rv', rv(W, Repo, none, T, J)), nb_setval('$rv_n', 0), nb_setval('$rv_seen', []), nb_setval('$rv_counts', []), nb_setval('$rv_signs', []), nb_setval('$rv_exact', no),
    T = target(_, ref(RC, RCxx), _), seek_files(Repo, W, RC, RCxx, J, Fs), length(Fs, N1),
    findall(E/K-F, ( nth1(I, Fs, E-F), K is (I * 7919 + Seed * 104729) mod 100003 ), KFs), msort(KFs, Ks), findall(F, member(_-F, Ks), Fs1), ( length(Pre, Many), append(Pre, _, Fs1) -> true ; Pre = Fs1 ),
    findall(seed(F, L, Fl, Ns), ( member(F, Pre), once(review_program(Repo, F, L, Fl, Ns)) ), Seeds), length(Seeds, NS), seek_say('~w small programs of the repository are the reference''s too, ~w taken', [N1, NS]),
    get_time(T0), End is T0 + Secs, review_first(Seeds, Good0, F0), findall(Fr, member(f(_, try(Fr, _, _, _, _, _, _), _, _, _), F0), Frs), findall(seed(Fr, L, Fl, Ns), ( member(seed(Fr, L, Fl, Ns), Good0), \+ memberchk(Fr, Frs) ), Good), length(Good, NG), length(F0, NF0),
    findall(P0, ( member(f(_, _, refused, _, Id0), F0), review_message(Id0, M0), review_plain(M0, P0) ), Rules0), sort(Rules0, Rules), length(Rules, NR), seek_say('~w are right as they stand; ~w are not, for ~w reasons that are the repository''s own', [NG, NF0, NR]),
    review_pools(Good, Seed, Pools), review_rounds(Pools, End, [], F01), findall(X, ( member(X, F01), \+ ( X = f(_, _, refused, _, Id1), review_message(Id1, M1), review_plain(M1, P1), memberchk(P1, Rules) ) ), F1), length(F01, NF01), length(F1, NF1), nb_getval('$rv_counts', Cs), seek_say('~w forms are not right, ~w for no such reason; ~w', [NF01, NF1, Cs]),
    review_pick(F1, Most, F2), length(F2, NF2), nb_setval('$rv_exact', yes), get_time(T1), End2 is T1 + 9 * NF2, review_small(F2, End2, F3), review_unlike(F3, F4), length(F4, NF4), seek_say('~w kinds, ~w made small and unlike', [NF2, NF4]),
    findall(p(P, L, Fl, A), ( nth1(I, F4, f(_, try(_, _, _, L, Fl, _, A0), _, _, _)), ( L == c -> X = c ; X = cpp ), format(atom(P), '~w/found/~w.~w', [W, I, X]),
        ( Fl == [] -> A = A0 ; atomic_list_concat(Fl, ' ', FlA), atomic_list_concat(['// FLAGS: ', FlA, '\n', A0], A) ), atom_codes(A, Cd), write_file_from_codes(P, Cd) ), Ps).

seek_opt(D, Opts, V) :- functor(D, N, 1), functor(G, N, 1), ( member(G, Opts) -> V = G ; V = D ).
seek_say(F, As) :- format(user_error, F, As), nl(user_error).

%% the repository's own small programs that include nothing and that the reference takes: 0-File where what it prints
%% stands beside it, as such a program is there to run, else 1-File
seek_files(Repo, W, RC, RCxx, J, Fs) :-
    review_sh('cd ''~w'' && find . \\( -name ''*.c'' -o -name ''*.cpp'' \\) -size -3 | sed ''s|^\\./||'' | grep -v -E ''^(module|third_party|vendor)/|err|bad|refus|warn'' | sort | while read -r f; do s=$(wc -c < "$f"); [ "$s" -lt 1100 ] && grep -q ''main('' "$f" && ! grep -q -E ''# *include|# *embed|import |FLAGS|__asm|std::'' "$f" && [ ! -f "${f%.*}.flags" ] && [ ! -f "${f%.*}.std" ] && { if [ -f "${f%.*}.expect" ] || [ -f "${f%.*}.out" ] || [ -f "${f%.*}.exp" ]; then echo "0 $f"; else echo "1 $f"; fi; }; done > ''~w/candidates''; xargs -P ~w -L 1 sh -c ''case "$4" in (*.c) r=$1;; (*) r="$2 -stdlib=libc++";; esac; if $r -w -fsyntax-only "$4" 2> /dev/null; then echo "$3 $4"; fi'' x ~w ~w < ''~w/candidates'' | sort', [Repo, W, J, RC, RCxx, W], 120000, O, _),
    atomic_list_concat(Ls, '\n', O), findall(E-F, ( member(L, Ls), sub_atom(L, 0, 1, _, EA), atom_number(EA, E), sub_atom(L, 2, _, 0, F) ), Fs).

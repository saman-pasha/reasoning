%% library(reasoning/coding/repo/tiers) -- the target's libraries in its
%% own tiers, read from a commit of its repository (2.43.0).
%%
%%     tiers_read(+Checkout, +Commit, +Exe, -Tiers)
%%     tiers_where(+Tiers, +Name/Arity, -Where)
%%     tiers_place(+Tiers, +Name/Arity, +SwiplModule, -Place)
%%     tiers_swipl_module(+Name/Arity, -SwiplModule)
%%     tiers_sort(+Tiers, +PIs, -Missing, -Reached, -InLibrary)
%%
%% Cocolog's CLAUDE.md says where a predicate lives. TIER 1 is always
%% present: the modules compiled into the binary (lib/*.cicili, their C
%% rows and their Prolog halves) and the libraries read at start-up
%% (lib/library.cicili's lb_always, swipl's files in lib/swipl, and
%% coco_library_preload's library/async.pl and library/print_message.pl).
%% TIER 2 is loaded when asked: the libraries of library/*.pl, the
%% loadable modules of modules/NAME, and swipl's files in lib/swipl no
%% start reads. A first call of a name lib/autoload.cicili lists loads its
%% module (tools/autoload/tables.pl's at_modules/1 and at_libraries/1);
%% any other tier 2 name wants a use_module/1 of its library.
%%
%% tiers_read/4 reads all of it from the commit: the files of lib,
%% modules, library and tools by git archive into a scratch directory,
%% the public names of each module by the target's own scanners (the
%% autoload generator's at_names/2, over cocolint's), run there by the
%% binary Exe, and each library's exports from its module/2. Tiers is a
%% list of lib(Name, Tier, Load, File, Exports), Load compiled,
%% preloaded, autoload or use_module, Exports a sorted list of N/A.
%%
%% tiers_where/3: where(Name, Tier, Load) of the first library that
%% defines the predicate, in the order a call finds it (compiled,
%% preloaded, autoload, use_module); fails where none does.
%%
%% tiers_place/4: where a change that adds the predicate puts it, by
%% CLAUDE.md's rules: there(Lib, Tier, Load) where the target defines it
%% already; beside(Lib, Tier, Load) where a library of the
%% target defines the name at another arity (its sibling), else
%% builtins for one of swipl's system predicates (tier 1, the builtins
%% module), else in(Lib, Tier, Load) where a library of the target has
%% swipl's library's name, else carry(Lib) (swipl's file in lib/swipl,
%% tier 2, loaded by its exports' first call). tiers_swipl_module/2 asks
%% the reference swipl which module defines a predicate: system, or
%% library(Name) by the file it is loaded from.
%%
%% tiers_sort/5: the predicates a binary does not define, sorted by the
%% tiers: Missing defined nowhere; Reached, PI-where(...), defined in tier
%% 1 or loaded by its first call (the binary's current_predicate/1 says
%% no of a preloaded library's export, or of an autoloaded name, until it
%% is loaded); InLibrary, PI-where(...), defined by a tier 2 library a
%% program loads with use_module/1.

:- module(tiers, [tiers_read/4, tiers_where/3, tiers_place/4, tiers_swipl_module/2, tiers_sort/5]).

:- use_module(library(process)).

tiers_read(Checkout, Commit, Exe, Tiers) :-
    tmp_file(tiers, D0), atom_concat(D0, '_d', D),
    format(atom(Mk), 'mkdir -p ''~w'' && git -C ''~w'' archive ~w lib modules library tools | tar -x -C ''~w''', [D, Checkout, Commit, D]),
    tr_sh(Mk, _, 0),
    catch(tiers_read_in(D, Exe, Tiers), E, ( tr_clean(D), throw(E) )),
    tr_clean(D).

tr_clean(D) :- format(atom(Rm), 'rm -rf ''~w''', [D]), tr_sh(Rm, _, _).

tr_sh(Cmd, Out, Exit) :-
    proc_run(Cmd, 600000, Codes, Exit0), atom_codes(Out, Codes), Exit = Exit0.

tiers_read_in(D, Exe, Tiers) :-
    atom_concat(D, '/tiers_driver.pl', Drv),
    tr_driver(Text), atom_codes(Text, TCs), write_file_from_codes(Drv, TCs),
    format(atom(Cmd), 'cd ''~w'' && ''~w'' -q --local run tools/cocolint/clauses.pl tools/cocolint/build.pl tools/autoload/tables.pl tiers_driver.pl tiers_main 2>/dev/null', [D, Exe]),
    tr_sh(Cmd, Out, 0),
    atomic_list_concat(Lines, '\n', Out),
    findall(T, ( member(L, Lines), L \== '', catch(term_to_atom(T, L), _, fail) ), Facts),
    tr_text(D, 'lib/library.cicili', LibT),
    tr_text(D, 'tools/autoload/tables.pl', AutoT),
    tr_quoted_after(LibT, 'lb_always []', '})', Always),
    findall(N, ( sub_atom(LibT, B, _, _, '(lb_load_pl path "'), B1 is B + 18,
                 sub_atom(LibT, B1, _, 0, R), sub_atom(R, L1, _, _, '"'), sub_atom(R, 0, L1, _, N) ), Pre0),
    sort(Pre0, Preloaded),
    tr_list_after(AutoT, 'at_modules([', AtMods),
    tr_list_after(AutoT, 'at_libraries([', AtLibs),
    %% a piece of a compiled module with no public name of its own is no
    %% library (the builtins' dispatcher, the engine's files)
    findall(T, ( tr_lib(Facts, Always, Preloaded, AtMods, AtLibs, T), T = lib(_, _, _, _, Ks), Ks \== [] ), Tiers0),
    %% (2.54.0) a module whose dispatcher is written by hand, which no
    %% scanner of the target reads (bigint's, tensorflow's): its names
    %% read from the dispatcher it registers
    findall(N, member(lib(N, 2, _, _, _), Tiers0), Have),
    findall(L, tr_hand_module(D, AtMods, Have, L), Hand),
    append(Tiers0, Hand, Tiers1),
    sort(Tiers1, Tiers).

%% (2.54.0) a module of modules/NAME that registers a dispatcher written
%% by hand, `(coco_module_register "NAME" FN ...)': lib(NAME, 2, Load,
%% File, Names), Names read from FN's body (tr_dispatch_names/3)
tr_hand_module(D, AtMods, Have, lib(Name, 2, Load, Rel, Ks)) :-
    atom_concat(D, '/modules/*/*.cicili', Pat),
    expand_file_name(Pat, Fs), member(F, Fs),
    read_file_to_codes(F, Cs), atom_codes(T, Cs),
    sub_atom(T, B, L, _, '(coco_module_register "'), B1 is B + L,
    sub_atom(T, B1, _, 0, R), once(sub_atom(R, Q, _, _, '"')), sub_atom(R, 0, Q, _, Name),
    Q1 is Q + 1, sub_atom(R, Q1, _, 0, R1),
    tr_ident(R1, FN),
    \+ memberchk(Name, Have),
    tr_dispatch_names(T, FN, Ks), Ks \== [],
    atom_concat(D, '/', DS), atom_concat(DS, Rel, F),
    ( memberchk(Name, AtMods) -> Load = autoload ; Load = use_module ).

%% the identifier at the start of a text, after its spaces
tr_ident(R, Id) :-
    atom_codes(R, Cs0), tr_skip_spaces(Cs0, Cs1),
    tr_ident_codes(Cs1, ICs), ICs \== [], atom_codes(Id, ICs).

tr_skip_spaces([C|Cs], R) :- memberchk(C, [0' , 0'\n, 0'\t]), !, tr_skip_spaces(Cs, R).
tr_skip_spaces(Cs, Cs).

tr_ident_codes([C|Cs], [C|Is]) :- ( code_type(C, csym) ; C =:= 0'- ), !, tr_ident_codes(Cs, Is).
tr_ident_codes(_, []).

%% (2.54.0) the names a dispatcher written by hand answers: in the body of
%% `(func FN ...)', each `(strcmp Var "Name")' under the last `(== arity
%% N)' before it is Name/N, sorted
tr_dispatch_names(T, FN, Ks) :-
    format(atom(Head), '(func ~w (', [FN]),
    once(sub_atom(T, B, _, _, Head)),
    sub_atom(T, B, _, 0, R0),
    (   findall(P, ( sub_atom(R0, P, _, _, '(func '), P > 0 ), [P1|_]) -> sub_atom(R0, 0, P1, _, Body) ; Body = R0 ),
    findall(P-a(N), ( sub_atom(Body, P, L, _, '(== arity '), P2 is P + L,
                      sub_atom(Body, P2, _, 0, Ra), once(sub_atom(Ra, E, _, _, ')')),
                      sub_atom(Ra, 0, E, _, NA), atom_number(NA, N), integer(N) ), As),
    findall(P-n(X), ( sub_atom(Body, P, L, _, '(strcmp '), P2 is P + L,
                      sub_atom(Body, P2, _, 0, Rn), once(sub_atom(Rn, Q, _, _, ' "')),
                      sub_atom(Rn, 0, Q, _, Id), \+ sub_atom(Id, _, _, _, ' '), \+ sub_atom(Id, _, _, _, '('),
                      Q2 is Q + 2, sub_atom(Rn, Q2, _, 0, Rs), once(sub_atom(Rs, Q3, _, _, '"')),
                      sub_atom(Rs, 0, Q3, _, X) ), Ns),
    append(As, Ns, Es0), keysort(Es0, Es),
    tr_dispatch_fold(Es, none, Ks0),
    sort(Ks0, Ks).

tr_dispatch_fold([], _, []).
tr_dispatch_fold([_-a(N)|Es], _, Ks) :- !, tr_dispatch_fold(Es, N, Ks).
tr_dispatch_fold([_-n(X)|Es], A, Ks) :-
    (   integer(A) -> Ks = [X/A|Ks1] ; Ks = Ks1 ),
    tr_dispatch_fold(Es, A, Ks1).

tr_text(D, Rel, T) :-
    atomic_list_concat([D, '/', Rel], F),
    read_file_to_codes(F, Cs), atom_codes(T, Cs).

%% the quoted names between Open's first `'{' and Close: lb_always
tr_quoted_after(T, Open, Close, Names) :-
    sub_atom(T, B, _, _, Open), !,
    sub_atom(T, B, _, 0, R0),
    sub_atom(R0, C, _, _, Close), !,
    sub_atom(R0, 0, C, _, R),
    atomic_list_concat(Ps, '"', R),
    findall(N, ( nth1(I, Ps, N), I mod 2 =:= 0 ), Names).

%% the names of a list `at_modules([a, b])'
tr_list_after(T, Open, Names) :-
    sub_atom(T, B, L, _, Open), !,
    B1 is B + L, sub_atom(T, B1, _, 0, R),
    sub_atom(R, C, _, _, ']'), !,
    sub_atom(R, 0, C, _, In),
    atomic_list_concat(Ps0, ',', In),
    findall(N, ( member(P0, Ps0), normalize_name(P0, N), N \== '' ), Names).

normalize_name(P0, N) :-
    atom_codes(P0, Cs0), exclude([C]>>memberchk(C, [0' , 0'\n, 0'\t]), Cs0, Cs), atom_codes(N, Cs).

%% one library of the model, from the driver's facts
tr_lib(Facts, _, _, _, _, lib(Name, 1, compiled, F, Ks)) :-
    member(names(F, Ks), Facts), sub_atom(F, 0, 4, _, 'lib/'),
    file_base_name(F, B), file_name_extension(Name, _, B).
tr_lib(Facts, Always, _, _, _, lib(Name, 1, preloaded, F, Ks)) :-
    member(exports(F, _, Ks), Facts), sub_atom(F, 0, 9, _, 'lib/swipl'),
    file_base_name(F, B), file_name_extension(Name, _, B), memberchk(Name, Always).
tr_lib(Facts, Always, _, _, AtLibs, lib(Name, 2, Load, F, Ks)) :-
    member(exports(F, _, Ks), Facts), sub_atom(F, 0, 9, _, 'lib/swipl'),
    file_base_name(F, B), file_name_extension(Name, _, B), \+ memberchk(Name, Always),
    ( memberchk(Name, AtLibs) -> Load = autoload ; Load = use_module ).
%% library/*.pl and library/*/*.pl hold clauses, no module/2: a
%% library's names are its clause heads and those of its parts (a file
%% whose first line says `%% library(NAME), part: ...'), `$' names left out
tr_lib(Facts, _, Preloaded, _, _, lib(Name, T, Load, F, Ks)) :-
    member(heads(F, none, _), Facts),
    atom_concat('library/', R, F), file_name_extension(Name, pl, R),
    findall(K, ( ( member(heads(F, none, Hs), Facts) ; member(heads(_, Name, Hs), Facts) ),
                 member(K, Hs), K = N/_, \+ sub_atom(N, 0, _, _, '$') ), Ks0),
    sort(Ks0, Ks),
    ( memberchk(Name, Preloaded) -> T = 1, Load = preloaded ; T = 2, Load = use_module ).
tr_lib(Facts, _, _, AtMods, _, lib(Name, 2, Load, F, Ks)) :-
    member(names(F, Ks), Facts), sub_atom(F, 0, 8, _, 'modules/'),
    file_directory_name(F, D), file_base_name(D, Name),
    ( memberchk(Name, AtMods) -> Load = autoload ; Load = use_module ).

%% the driver the target's binary runs beside its own scanners: each
%% module's public names (at_names/2), each library's module/2
tr_driver(Text) :-
    atomic_list_concat([
'tiers_main :-',
'    expand_file_name(''lib/*.cicili'', Ls), expand_file_name(''modules/*/*.cicili'', Ms),',
'    forall(( member(F, Ls) ; member(F, Ms), tiers_own(F) ), tiers_names(F)),',
'    expand_file_name(''lib/swipl/*.pl'', Ss), forall(member(F, Ss), tiers_exports(F)),',
'    expand_file_name(''library/*.pl'', Ps1), expand_file_name(''library/*/*.pl'', Ps2), append(Ps1, Ps2, Ps),',
'    forall(member(F, Ps), tiers_heads(F)).',
'tiers_heads(F) :-',
'    read_file_to_codes(F, Cs), ( append(Pre, [10|_], Cs) -> true ; Pre = Cs ), atom_codes(L1, Pre),',
'    (   sub_atom(L1, 0, _, _, ''%% library(''), sub_atom(L1, B, _, _, ''), part:'')',
'    ->  sub_atom(L1, 11, Len, _, _), Len is B - 11, sub_atom(L1, 11, Len, _, Owner)',
'    ;   Owner = none',
'    ),',
'    catch(setup_call_cleanup(open(F, read, S), tiers_read_heads(S, Hs0), close(S)), _, Hs0 = []),',
'    sort(Hs0, Hs),',
'    writeq(heads(F, Owner, Hs)), nl.',
'tiers_read_heads(S, Hs) :-',
'    catch(read_term(S, T, []), _, T = ''$skip''),',
'    (   T == end_of_file -> Hs = []',
'    ;   tiers_term(T, Hs, Hs1), tiers_read_heads(S, Hs1)',
'    ).',
'tiers_term(''$skip'', Hs, Hs) :- !.',
'tiers_term((:- op(P, Ty, N)), Hs, Hs) :- !, catch(op(P, Ty, N), _, true).',
'tiers_term((:- _), Hs, Hs) :- !.',
'tiers_term((H --> _), [N/A|Hs], Hs) :- !, tiers_head(H, H1), functor(H1, N, A0), A is A0 + 2.',
'tiers_term((H :- _), [N/A|Hs], Hs) :- !, tiers_head(H, H1), functor(H1, N, A).',
'tiers_term((H => _), [N/A|Hs], Hs) :- !, tiers_head(H, H1), functor(H1, N, A).',
'tiers_term(H, [N/A|Hs], Hs) :- callable(H), !, tiers_head(H, H1), functor(H1, N, A).',
'tiers_term(_, Hs, Hs).',
'tiers_head(V, ''$var'') :- var(V), !.',
'tiers_head(_:H, H1) :- !, tiers_head(H, H1).',
'tiers_head((H, _), H1) :- !, tiers_head(H, H1).',
'tiers_head(H, H).',
'tiers_own(F) :- file_directory_name(F, D), file_base_name(D, N), file_base_name(F, B), ( file_name_extension(N, cicili, B) -> true ; atom_concat(''coco-'', N, CN), file_name_extension(CN, cicili, B) ).',
'tiers_names(F) :-',
'    (   catch(at_names(F, Ks0), _, fail), Ks0 \\== []',
'    ->  findall(N/A, ( member(K, Ks0), catch(at_key(K, N, A), _, fail), \\+ sub_atom(N, 0, _, _, ''$'') ), Ks1), sort(Ks1, Ks),',
'        writeq(names(F, Ks)), nl',
'    ;   true',
'    ).',
'tiers_exports(F) :-',
'    (   catch(setup_call_cleanup(open(F, read, S), read_term(S, T, []), close(S)), _, fail),',
'        T = (:- module(M, Es))',
'    ->  findall(N/A, ( member(E, Es), ( E = N/A -> true ; E = N//A0, A is A0 + 2 ) ), Ks0), sort(Ks0, Ks),',
'        writeq(exports(F, M, Ks)), nl',
'    ;   true',
'    ).',
''], '\n', Text).

%% ---- the questions --------------------------------------------------------------

tiers_where(Tiers, PI, where(Name, Tier, Load)) :-
    member(Load, [compiled, preloaded, autoload, use_module]),
    member(lib(Name, Tier, Load, _, Ks), Tiers),
    memberchk(PI, Ks), !.

tiers_place(Tiers, PI, _, there(Lib, Tier, Load)) :-
    tiers_where(Tiers, PI, where(Lib, Tier, Load)), !.
tiers_place(Tiers, N/A, _, beside(Lib, Tier, Load)) :-
    member(Load, [compiled, preloaded, autoload, use_module]),
    member(lib(Lib, Tier, Load, _, Ks), Tiers),
    member(N/A2, Ks), A2 \== A, !.
tiers_place(_, _, system, builtins) :- !.
tiers_place(Tiers, _, library(L), in(L, Tier, Load)) :-
    member(lib(L, Tier, Load, _, _), Tiers), !.
tiers_place(_, _, library(L), carry(L)).

tiers_swipl_module(N/A, M) :-
    format(atom(G), 'functor(H, ~q, ~w), ( predicate_property(H, built_in) -> M = system ; predicate_property(H, file(F)), file_base_name(F, B), file_name_extension(L, _, B), M = library(L) ), writeq(M), nl', [N, A]),
    format(atom(Cmd), 'swipl -q -g ~q -t halt 2>/dev/null', [G]),
    tr_sh(Cmd, Out, 0),
    atom_concat(MT, '\n', Out), term_to_atom(M, MT).

tiers_sort(Tiers, PIs, Missing, Reached, InLibrary) :-
    findall(PI, ( member(PI, PIs), \+ tiers_where(Tiers, PI, _) ), Missing),
    findall(PI-W, ( member(PI, PIs), tiers_where(Tiers, PI, W), W \= where(_, _, use_module) ), Reached),
    findall(PI-W, ( member(PI, PIs), tiers_where(Tiers, PI, W), W = where(_, _, use_module) ), InLibrary).

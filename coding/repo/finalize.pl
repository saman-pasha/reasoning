%% coding/repo/finalize.pl -- THE FINALIZING PIECES (2.85.0).
%%
%% Which of a repository's closing rules a change meets, from the files
%% it changed: the loop's FINALIZING step (loop.pl, 2.63.0 to 2.84.0,
%% where these clauses were) and, since 2.85.0, the coding endpoint's
%% closing check (coding/endpoint/closing.pl), which asks them of the
%% working tree an agent leaves when its turn ends (finalize_tree_open/2).
%% A rule is the repository's own (discover.pl's repo_rules/3: the line
%% of its CLAUDE.md that states it); its piece is done where the change
%% changed the rule's file (a directory's rule: a file under it),
%% not_needed where the change does not meet the rule's condition, else
%% open.

%% a rule's file changed, or a file under a rule's directory
loop_piece_changed(File, Changed) :-
    (   memberchk(File, Changed) -> true
    ;   sub_atom(File, _, 1, 0, '/'), member(C, Changed), sub_atom(C, 0, _, _, File) -> true
    ).

%% (2.69.0) the rules whose condition this change does not meet. The
%% loop finalizes an accepted attempt alone, which answered every goal as
%% swipl's: a COMPAT.md row is for what is not.
loop_piece_unneeded(compat, _, _, _, 'every goal answered as swipl''s: no row for what is not swipl''s').
loop_piece_unneeded(K, Changed, _, _, 'no file of lib/ changed: no new C builtin') :-
    memberchk(K, [builtin_modes, error_context]),
    \+ loop_changed_under('lib/', Changed).
loop_piece_unneeded(card, Changed, _, _, 'no edit to lib/ or cocolog.cicili') :-
    \+ loop_changed_under('lib/', Changed), \+ memberchk('cocolog.cicili', Changed).
loop_piece_unneeded(K, _, Status, _, 'no new library') :-
    memberchk(K, [new_library, tutorial_run, index_row]),
    \+ ( loop_added(Status, P),
         ( sub_atom(P, 0, _, _, 'library/') ; sub_atom(P, 0, _, _, 'modules/'), sub_atom(P, _, _, 0, '.cicili') ) ).
loop_piece_unneeded(new_case_skip, _, Status, _, 'no new case of test/') :-
    \+ ( loop_added(Status, P), sub_atom(P, 0, 5, _, 'test/'), sub_atom(P, 5, _, 0, R),
         \+ sub_atom(R, _, _, _, '/'), sub_atom(R, _, 3, 0, '.pl') ).
loop_piece_unneeded(autoload, _, _, Hunks, 'no new public name in a module''s table') :-
    \+ ( member(H, Hunks), loop_table_row_added(H) ).
loop_piece_unneeded(notdone, Changed, _, _, 'the item is no entry of NOTDONE.md') :-
    \+ memberchk('NOTDONE.md', Changed).
%% (2.79.0) the notes: CLAUDE.md is what a session needs to work (the
%% rule's "what will bite you"; a finding's full story goes in STATUS.md),
%% and the kinds' writers write by the rules it states. A change that adds
%% no file a session must find -- its added files a test, a lesson, a file
%% of swipl's carried, each listed where the repository lists them -- has
%% no note to write; one that adds such a file gets its row in the map of
%% where things are (loop_notes_write/6), and the piece is done.
loop_piece_unneeded(notes, _, Status, _, 'no file added that a session must find: the change''s added files are tests, lessons or swipl''s files carried, each listed where the repository lists them') :-
    \+ ( loop_added(Status, P), loop_found_file(P) ).

%% (2.97.0) cicilang's versions of the reader and of the lowering: raised
%% for a change of what a cached read holds, and of what the check or the
%% lowering emits
loop_piece_unneeded(ccl_lowering, Changed, _, _, 'no file of the check, the lowering or the C++ desugaring changed') :-
    \+ ( member(C, Changed), member(D, ['library/ccl_ir', 'library/ccl_check', 'library/ccl_cpp', 'library/ccl_infer']), sub_atom(C, 0, _, _, D) ).
loop_piece_unneeded(ccl_reader, Changed, _, _, 'no file of the reader, the preprocessor or the includes changed') :-
    \+ ( member(C, Changed), member(D, ['library/ccl_syntax', 'library/ccl_pp', 'library/ccl_include', 'library/ccl_cpp']), sub_atom(C, 0, _, _, D) ).

%% a file a session must find: not a test, a lesson, a file of swipl's
%% carried (lib/swipl/README.md has its row) or a document of the root
loop_found_file(P) :-
    \+ sub_atom(P, 0, _, _, 'test/'),
    \+ sub_atom(P, 0, _, _, 'tutorials/'),
    \+ sub_atom(P, 0, _, _, 'lib/swipl/'),
    \+ ( file_name_extension(_, md, P), \+ sub_atom(P, _, _, _, '/') ).

loop_changed_under(Dir, Changed) :-
    member(C, Changed), sub_atom(C, 0, _, _, Dir), !.

%% a path git's --name-status says was added
loop_added(Status, P) :-
    member(L, Status), sub_atom(L, 0, 2, _, 'A\t'), sub_atom(L, 2, _, 0, P).

%% an added line of a module's predicate table: ("name" N function)
loop_table_row_added(H) :-
    sub_atom(H, 0, 1, _, '+'), \+ sub_atom(H, 0, 3, _, '+++'),
    atomic_list_concat([_, _, After|_], '"', H),
    sub_atom(After, 0, 1, _, ' '), sub_atom(After, 1, 1, _, D), char_type(D, digit(_)).

%% (2.85.0) the rules a working tree's change leaves open: its files
%% against HEAD (git status, untracked files among them), the change's
%% kinds by where its files are (engine: lib/, cocolog.cicili, client/,
%% embed/; module(M): modules/M/; library(L): lib/swipl/L.pl or
%% library/L.pl), each kind's rules (repo_obligation/2) that the
%% repository states (an evidence line), each open(Rule, File, What,
%% Line). A COMPAT.md row is open where an agent's change has none: the
%% loop's reading (its accepted attempt answers every goal as swipl's) is
%% no agent's. No change, or none of a kind, opens nothing.
finalize_tree_open(Repo, Open) :-
    finalize_tree_open(Repo, 'HEAD', Open).

%% (2.97.0) against Base, the commit the agent's turn began at: what it
%% committed since and what its working tree holds
finalize_tree_open(Repo, Base, Open) :-
    repo_git(Repo, '-c core.quotePath=false status --porcelain --untracked-files=all', Lines),
    findall(S-P, ( member(L, Lines), fz_status_line(L, S, P) ), SPs0),
    (   Base == 'HEAD'
    ->  SPs1 = []
    ;   format(atom(NS), '-c core.quotePath=false diff --name-status ~w HEAD', [Base]),
        ( catch(repo_git(Repo, NS, NLines), _, fail) -> true ; NLines = [] ),
        findall(S-P, ( member(L, NLines), fz_name_status(L, S, P) ), SPs1)
    ),
    append(SPs0, SPs1, SPs2), sort(SPs2, SPs),
    findall(P, member(_-P, SPs), Changed0), sort(Changed0, Changed),
    findall(L2, ( member(S-P, SPs), ( S == added -> atom_concat('A\t', P, L2) ; atom_concat('M\t', P, L2) ) ), Status),
    findall(K, ( member(P, Changed), fz_kind(P, K) ), Ks0), sort(Ks0, Kinds),
    (   Kinds == []
    ->  Open = []
    ;   repo_rules(Repo, 'HEAD', Rules),
        format(atom(MD), 'diff -U0 ~w -- modules/', [Base]),
        ( catch(repo_git(Repo, MD, Hunks), _, fail) -> true ; Hunks = [] ),
        findall(open(RK, W, What, F:N),
                ( member(Kind, Kinds), repo_obligation(Kind, RK),
                  member(rule(RK, obligation(W, What), evidence(F, N)), Rules), F \== none,
                  \+ fz_piece_done(Repo, Base, RK, W, Changed),
                  \+ ( RK \== compat, loop_piece_unneeded(RK, Changed, Status, Hunks, _) ) ),
                Open0),
        sort(Open0, Open)
    ).

%% a rule's file changed and, where the rule is about one line of it
%% (repo_rule_mark/2), a line the change adds that holds the mark
fz_piece_done(Repo, Base, RK, W, Changed) :-
    loop_piece_changed(W, Changed),
    (   repo_rule_mark(RK, Mark)
    ->  format(atom(A), 'diff -U0 ~w -- ~w', [Base, W]),
        catch(repo_git(Repo, A, Ls), _, fail),
        member(L, Ls), sub_atom(L, 0, 1, _, '+'), sub_atom(L, _, _, _, Mark), !
    ;   true
    ).

%% a line of git diff --name-status: the letter, a tab, the path (a
%% rename's new path)
fz_name_status(L, S, P) :-
    atomic_list_concat([X|Ps], '\t', L), Ps \== [], last(Ps, P),
    ( X == 'D' -> fail ; X == 'A' -> S = added ; S = changed ).

%% a line of git status --porcelain: XY, a space, the path (a rename's
%% new path); `??' and `A' added
fz_status_line(L, S, P) :-
    atom_length(L, N), N > 3,
    sub_atom(L, 0, 2, _, XY), sub_atom(L, 3, _, 0, P0),
    (   sub_atom(P0, B, _, _, ' -> ') -> B1 is B + 4, sub_atom(P0, B1, _, 0, P1) ; P1 = P0 ),
    (   atom_concat('"', P2, P1), atom_concat(P3, '"', P2) -> P = P3 ; P = P1 ),    % a name with a space
    ( memberchk(XY, ['??', 'A ', 'AM', 'AD']) -> S = added ; S = changed ).

%% the kind of a change a file makes
fz_kind(P, cicilang) :-                    % (2.97.0) cicilang's repository
    member(D, ['library/ccl', 'library/include/', 'module/', 'bin/cicilang']),
    sub_atom(P, 0, _, _, D), !.
fz_kind(P, library(B)) :-
    ( sub_atom(P, 0, _, _, 'lib/swipl/') ; atom_concat('library/', R, P), \+ sub_atom(R, _, _, _, '/') ),
    file_name_extension(B0, pl, P), file_base_name(B0, B), !.
fz_kind(P, module(M)) :-
    atom_concat('modules/', R, P), sub_atom(R, B, _, _, '/'), !, sub_atom(R, 0, B, _, M).
fz_kind(P, engine) :-
    ( P == 'cocolog.cicili' ; sub_atom(P, 0, _, _, 'lib/'), \+ sub_atom(P, 0, _, _, 'lib/swipl/') ; sub_atom(P, 0, _, _, 'client/') ; sub_atom(P, 0, _, _, 'embed/') ), !.

%% coding/repo/discover.pl -- THE REPOSITORY MODEL (2.28.0; REPOSITORY-PLAN.md,
%% stage 2).
%%
%% What a Cocolog checkout holds at a commit, read with git alone (no
%% checkout of the commit, no model), as facts:
%%
%%     file(Path, Kind)            every file, and what it is (repo_kind/2)
%%     def(Def, Path, Line)        func(Name), a Cicili function;
%%                                 macro(Name) and table(Name), a Cicili
%%                                 DEFMACRO and a DEFPARAMETER (2.30.0), at the margin or two
%%                                 spaces in (2.30.3);
%%                                 row(Table, Name, Arity, Fn), a row of a
%%                                 macro table (*builtins*, *error-contexts*,
%%                                 a module's predicate table), Fn the C
%%                                 function after the arity, or '';
%%                                 clause(Name, Arity), a Prolog clause's
%%                                 head (Arity `?' where the line does not
%%                                 close it), in
%%                                 a .pl file or a Cicili file's Prolog half
%%     case(Name)                  a case of test/run.pl's pl_names/1
%%     rule(Kind, obligation(Where, What), evidence(File, Line))
%%                                 an obligation of the repository's own
%%                                 rules, written by hand from CLAUDE.md and
%%                                 NOTDONE.md (repo_rule/5), each found by
%%                                 its anchor in the file AT THE COMMIT;
%%                                 evidence(none, 0) where it is not there
%%     generator(Tool, Output, evidence(File, Line))
%%                                 a file a tool writes (repo_generator/4),
%%                                 which no definition is looked for in
%%     at_module(M)                a module whose public names a first call
%%                                 loads (tools/autoload/tables.pl)
%%
%%     repo_discover(+Checkout, +Commit, -Facts)
%%     repo_model(+Checkout, +Commit)     the facts as repo_fact(Commit, F)
%%                                        in the knowledge base, discovered
%%                                        once: under --embed they are kept
%%                                        in the store, keyed by the commit
%%     repo_predict(+Facts, +Change, -Files)
%%     repo_touched(+Checkout, +Commit, -Files)
%%     repo_score(+Checkout, +Commit, +Change, -score(Touched, Missed, InVain))
%%
%% A CHANGE is change(Kind, Subjects, Options) (change/2: no options), Kind
%% engine, module(M), library(L),
%% notes(Files) or tutorial(Path), Subjects the predicates it is about
%% (Name/Arity), Options [from(notdone)] for a change that does an item of
%% NOTDONE.md. repo_predict/3 says which files such a change touches: the
%% files that define its subjects (a new subject has none, and its
%% obligations say where it goes) and the files the kind's obligations name.
%% repo_score/4 holds a prediction made on the model of the commit's PARENT
%% -- the repository as the change found it -- to the files the commit
%% touched.

:- use_module(library(process)).
:- use_module(library(reasoning/coding/shell)).

%% ---- the model ----------------------------------------------------------

repo_discover(Checkout, Commit, Facts) :-
    repo_files(Checkout, Commit, Files),
    findall(file(P, K), ( member(P, Files), repo_kind(P, K) ), FileFacts),
    repo_defs(Checkout, Commit, Defs),
    repo_cases(Checkout, Commit, Cases),
    findall(case(C), member(C, Cases), CaseFacts),
    repo_rules(Checkout, Commit, Rules),
    append([FileFacts, Defs, CaseFacts, Rules], Facts).

:- dynamic(repo_fact/2).

repo_model(Checkout, Commit) :-
    (   repo_fact(Commit, _)
    ->  true
    ;   repo_discover(Checkout, Commit, Facts),
        forall(member(F, Facts), assertz(repo_fact(Commit, F)))
    ).

%% ---- git ------------------------------------------------------------------

repo_git(Checkout, Args, Lines) :-
    repo_git_lines(Checkout, Args, Lines0),
    exclude(==(''), Lines0, Lines).

%% every line, the blank ones too: for a file, whose lines have numbers
repo_git_lines(Checkout, Args, Lines) :-
    codegen_shell_quote(Checkout, QCheckout),
    format(atom(Cmd), 'cd ~w && exec git ~w 2>/dev/null', [QCheckout, Args]),
    proc_run(Cmd, 120000, Out, Exit),
    (   Exit =:= 0
    ->  true
    ;   Exit =:= 1, Out == []          % git grep: nothing found
    ->  true
    ;   throw(error(repo_git(Args, Exit), _))
    ),
    atom_codes(A, Out),
    atomic_list_concat(Lines, '\n', A).

repo_files(Checkout, Commit, Files) :-
    format(atom(Args), 'ls-tree -r --name-only ~w', [Commit]),
    repo_git(Checkout, Args, Files).

repo_touched(Checkout, Commit, Files) :-
    format(atom(Args), 'diff-tree --no-commit-id --name-only -r ~w', [Commit]),
    repo_git(Checkout, Args, Files0),
    msort(Files0, Files).

repo_parent(Checkout, Commit, Parent) :-
    format(atom(Args), 'rev-parse ~w^', [Commit]),
    repo_git(Checkout, Args, [Parent]).

%% ---- what a file is -------------------------------------------------------

repo_kind(P, K) :-
    atomic_list_concat(Parts, '/', P),
    repo_kind_parts(Parts, P, K),
    !.

repo_kind_parts([lib, swipl|_], _, vendored).
repo_kind_parts([lib, F], _, engine(B)) :- file_name_extension(B, cicili, F).
repo_kind_parts(['cocolog.cicili'], _, root).
repo_kind_parts([modules, M|_], _, module(M)).
repo_kind_parts([library, F], _, library(B)) :- file_name_extension(B, pl, F).
repo_kind_parts([library, D, _|_], _, library(D)).
repo_kind_parts([tutorials|_], _, tutorial).
repo_kind_parts([test, files|_], _, test_file).
repo_kind_parts([test, F], _, test_case(B)) :- file_name_extension(B, pl, F).
repo_kind_parts([test, F], _, test_binary(B)) :- file_name_extension(B, cicili, F).
repo_kind_parts([test|_], _, test_other).
repo_kind_parts([tools, T|_], _, tool(T)).
repo_kind_parts([embed|_], _, store).
repo_kind_parts([client|_], _, client).
repo_kind_parts([parsi|_], _, schema).
repo_kind_parts([bench|_], _, bench).
repo_kind_parts([install|_], _, install).
repo_kind_parts(['.github'|_], _, ci).
repo_kind_parts([F], _, doc(B)) :- file_name_extension(B, md, F).
repo_kind_parts(_, _, other).

%% ---- definitions ----------------------------------------------------------
%%
%% One git grep a kind of definition, each line COMMIT:PATH:LINE:TEXT. A
%% macro table's rows are the `("name" N' forms after its DEFPARAMETER line
%% and before the next one in the same file.

repo_defs(Checkout, Commit, Defs) :-
    format(atom(A1), 'grep -n -E "\\(func [A-Za-z_0-9]+" ~w -- "*.cicili"', [Commit]),
    repo_git(Checkout, A1, L1),
    findall(def(func(N), P, Ln),
            ( member(L, L1), repo_grep_line(L, Commit, P, Ln, T),
              \+ repo_kind(P, vendored),
              repo_after(T, '(func ', Rest), repo_word(Rest, N) ),
            Funcs),
    format(atom(A5), 'grep -n -E "^ {0,2}\\((DEFMACRO|DEFPARAMETER) " ~w -- "*.cicili"', [Commit]),
    repo_git(Checkout, A5, L5),
    findall(def(D, P, Ln),
            ( member(L, L5), repo_grep_line(L, Commit, P, Ln, T),
              \+ repo_kind(P, vendored),
              (   repo_after(T, '(DEFMACRO ', R1)
              ->  repo_macro_name(R1, N), D = macro(N)
              ;   repo_after(T, '(DEFPARAMETER *', R2),
                  repo_table_name(R2, N), D = table(N)
              ) ),
            Macros),
    format(atom(A2), 'grep -n -E "^\\(DEFPARAMETER \\*|\\(\\"[^\\"]+\\" +[0-9]+" ~w -- "*.cicili"', [Commit]),
    repo_git(Checkout, A2, L2),
    repo_rows(L2, Commit, '', '', Rows),
    format(atom(A3), 'grep -n -E "^([a-z][A-Za-z0-9_]*|''[^'']+'')( *\\(| *:-| *-->|\\.)" ~w -- "*.pl"', [Commit]),
    repo_git(Checkout, A3, L3),
    format(atom(A4), 'grep -n -E "^ *\\"([a-z\\$][A-Za-z0-9_\\$]*|''[^'']+'')\\(" ~w -- "*.cicili"', [Commit]),
    repo_git(Checkout, A4, L4),
    findall(def(clause(N, A), P, Ln),
            ( ( member(L, L3) ; member(L, L4) ),
              repo_grep_line(L, Commit, P, Ln, T0),
              \+ repo_kind(P, vendored),
              repo_trim_start(T0, T1),
              ( sub_atom(T1, 0, 1, _, '"') -> sub_atom(T1, 1, _, 0, T) ; T = T1 ),
              repo_head_name(T, N),
              repo_head_arity(T, N, A) ),
            Clauses0),
    sort(Clauses0, Clauses),
    append([Funcs, Macros, Rows, Clauses], Defs).

%% a macro's name: up to the first space or bracket
repo_macro_name(R, N) :-
    atom_codes(R, Cs),
    repo_macro_codes(Cs, Ns),
    atom_codes(N, Ns).

repo_macro_codes([C|Cs], [C|Ns]) :-
    \+ memberchk(C, [0' , 0'(, 0')]), !,
    repo_macro_codes(Cs, Ns).
repo_macro_codes(_, []).

%% COMMIT:PATH:LINE:TEXT
repo_grep_line(L, Commit, P, Ln, T) :-
    atom_length(Commit, CL),
    sub_atom(L, 0, CL, _, Commit),
    S is CL + 1,
    sub_atom(L, S, _, 0, R),
    sub_atom(R, B1, 1, _, ':'), !,
    sub_atom(R, 0, B1, _, P),
    S2 is B1 + 1,
    sub_atom(R, S2, _, 0, R2),
    sub_atom(R2, B2, 1, _, ':'), !,
    sub_atom(R2, 0, B2, _, LnA),
    atom_number(LnA, Ln),
    S3 is B2 + 1,
    sub_atom(R2, S3, _, 0, T).

repo_rows([], _, _, _, []).
repo_rows([L|Ls], Commit, File, Table, Rows) :-
    (   repo_grep_line(L, Commit, P, Ln, T)
    ->  (   P \== File
        ->  Table0 = ''
        ;   Table0 = Table
        ),
        (   repo_after(T, '(DEFPARAMETER *', R)
        ->  repo_table_name(R, Table1),
            Rows = Rows1
        ;   Table1 = Table0,
            (   Table0 \== '', \+ repo_kind(P, vendored)
            ->  findall(def(row(Table0, N, Ar, Fn), P, Ln), repo_row_in(T, N, Ar, Fn), Here)
            ;   Here = []
            ),
            append(Here, Rows1, Rows)
        ),
        repo_rows(Ls, Commit, P, Table1, Rows1)
    ;   repo_rows(Ls, Commit, File, Table, Rows)
    ).

repo_table_name(R, Name) :-
    sub_atom(R, B, 1, _, '*'), !,
    sub_atom(R, 0, B, _, Name).

%% each ("name" N on the line, and the C function after N ('' where none)
repo_row_in(T, Name, Arity, Fn) :-
    sub_atom(T, B, 2, _, '("'),
    S is B + 2,
    sub_atom(T, S, _, 0, R),
    repo_lisp_string(R, Name, R2),
    repo_trim_start(R2, R3),
    atom_codes(R3, Cs),
    repo_digits(Cs, Ds),
    Ds \== [],
    number_codes(Arity, Ds),
    length(Ds, ND),
    sub_atom(R3, ND, _, 0, R4),
    repo_trim_start(R4, R5),
    repo_word(R5, Fn).

%% a Lisp string's text up to its closing quote, \\ and \" unescaped
repo_lisp_string(R, Name, Rest) :-
    atom_codes(R, Cs),
    repo_lisp_codes(Cs, NCs, RCs),
    atom_codes(Name, NCs),
    atom_codes(Rest, RCs).

repo_lisp_codes([], [], []).
repo_lisp_codes([C|Cs], N, R) :-
    (   C == 34
    ->  N = [], R = Cs
    ;   C == 92, Cs = [D|Cs1]
    ->  N = [D|N1], repo_lisp_codes(Cs1, N1, R)
    ;   N = [C|N1], repo_lisp_codes(Cs, N1, R)
    ).

repo_digits([C|Cs], [C|Ds]) :- C >= 0'0, C =< 0'9, !, repo_digits(Cs, Ds).
repo_digits(_, []).

%% the name a clause's head begins with: a word, or a quoted atom
repo_head_name(T, N) :-
    (   sub_atom(T, 0, 1, _, '''')
    ->  sub_atom(T, 1, _, 0, R),
        sub_atom(R, E, 1, _, ''''), !,
        sub_atom(R, 0, E, _, N)
    ;   repo_word(T, N),
        N \== ''
    ).

%% the head's arity: its arguments up to the bracket that closes them on
%% the same line, else `?'
repo_head_arity(T, N, A) :-
    (   sub_atom(T, 0, 1, _, '''')
    ->  atom_length(N, L0), L is L0 + 2
    ;   atom_length(N, L)
    ),
    sub_atom(T, L, _, 0, R),
    atom_codes(R, Cs),
    (   Cs = [0'(|Rest]
    ->  (   repo_args(Rest, 0, 1, A0) -> A = A0 ; A = '?' )
    ;   A = 0
    ).

%% repo_args(+Codes, +Depth, +Count, -Arity): the commas at depth 0 to the
%% bracket that closes the head; a quoted item passed by
repo_args([C|Cs], D, K, A) :-
    (   C == 0'), D =:= 0
    ->  A = K
    ;   memberchk(C, [0'(, 0'[, 0'{])
    ->  D1 is D + 1, repo_args(Cs, D1, K, A)
    ;   memberchk(C, [0'), 0'], 0'}])
    ->  D1 is D - 1, repo_args(Cs, D1, K, A)
    ;   C == 0',, D =:= 0
    ->  K1 is K + 1, repo_args(Cs, D, K1, A)
    ;   C == 39
    ->  repo_skip_quoted(Cs, Cs1), repo_args(Cs1, D, K, A)
    ;   repo_args(Cs, D, K, A)
    ).

repo_skip_quoted([], []).
repo_skip_quoted([C|Cs], Rest) :-
    (   C == 39, Cs = [39|Cs1] -> repo_skip_quoted(Cs1, Rest)
    ;   C == 39 -> Rest = Cs
    ;   C == 92, Cs = [_|Cs1] -> repo_skip_quoted(Cs1, Rest)
    ;   repo_skip_quoted(Cs, Rest)
    ).

repo_word(T, W) :-
    atom_codes(T, Cs),
    repo_word_codes(Cs, Ws),
    atom_codes(W, Ws).

repo_word_codes([C|Cs], [C|Ws]) :-
    (   C >= 0'a, C =< 0'z ; C >= 0'A, C =< 0'Z ; C >= 0'0, C =< 0'9
    ;   C == 0'_ ; C == 0'$ ), !,
    repo_word_codes(Cs, Ws).
repo_word_codes(_, []).

repo_after(T, Prefix, Rest) :-
    sub_atom(T, B, L, _, Prefix), !,
    S is B + L,
    sub_atom(T, S, _, 0, Rest).

repo_trim_start(T, S) :-
    split_string(T, '', ' \t', [S0]),
    atom_string(S, S0).

%% ---- the cases --------------------------------------------------------------

repo_cases(Checkout, Commit, Cases) :-
    format(atom(Args), 'show ~w:test/run.pl', [Commit]),
    (   catch(repo_git(Checkout, Args, Lines), _, fail),
        atomic_list_concat(Lines, ' ', Text),
        repo_after(Text, 'pl_names([', R),
        sub_atom(R, E, 3, _, ']).'), !,
        sub_atom(R, 0, E, _, Inner),
        atomic_list_concat(['[', Inner, ']'], ListText),
        catch(term_to_atom(Cases0, ListText), _, fail),
        is_list(Cases0)
    ->  Cases = Cases0
    ;   Cases = []
    ).

%% ---- the rules ----------------------------------------------------------------
%%
%% repo_rule(Kind, Where, What, Anchor): an obligation the repository's
%% CLAUDE.md states, found by Anchor, a text of the line that states it.
%% Kind names when it applies (repo_obligation/3).

repo_rule(version, 'cocolog.cicili', 'the patch bumped in coco_version_text',
          'CLAUDE.md', 'bump it for every change to the binary or to a library').
repo_rule(status, 'STATUS.md', 'the finding''s full story',
          'CLAUDE.md', 'full story goes in its commit message or STATUS.md').
repo_rule(compat, 'COMPAT.md', 'a row for what is not swipl''s',
          'CLAUDE.md', 'COMPAT.md has what is not swipl').
repo_rule(builtin_modes, 'library/flow/modes.pl', 'a line for a new C builtin',
          'CLAUDE.md', 'A new C builtin wants a line in').
repo_rule(error_context, 'lib/solve.cicili', 'a row of *error-contexts* for a new builtin',
          'CLAUDE.md', 'A new builtin gets its row').
repo_rule(card, 'tools/cocolint/traps.jsonl', 'the card''s cites checked after an edit to lib/',
          'CLAUDE.md', 'After touching `lib/` or').
repo_rule(new_library, 'tutorials/library/', 'a tutorial in the same commit',
          'CLAUDE.md', 'A new library gets a tutorial in the same commit').
repo_rule(index_row, 'tools/cocolint/index.pl', 'a capability row for a new library, and in its header a signature line for each public predicate: no `thin` or `unrouted` note of `sh tools/cocolint/tool.sh index --check`, which the lint case refuses',
          'CLAUDE.md', 'and no `thin` or').
repo_rule(new_case_skip, 'tools/ci/verdict.sh', 'allowed_skips for a case that may SKIP',
          'CLAUDE.md', 'A case that may now SKIP on a plain').
repo_rule(autoload, 'lib/autoload.cicili', 'run again for a new public name of a module that holds what swipl has built in',
          'CLAUDE.md', 'GENERATED by tools/autoload/tables.pl').
repo_rule(notes, 'CLAUDE.md', 'what will bite the next session',
          'CLAUDE.md', 'and what will bite you').
repo_rule(swipl_file, 'test/files/', 'a file swipl also runs, holding the change to swipl',
          'CLAUDE.md', 'Only files swipl also runs (`test/files/*.pl`').
repo_rule(tutorial_run, 'test/tutorials.pl', 'a new lesson run with the others',
          'CLAUDE.md', 'and `test/tutorials.pl` runs them all').
repo_rule(notdone, 'NOTDONE.md', 'the item a change does taken out',
          'NOTDONE.md', 'This file lists what STATUS.md''s entries left NOT DONE').

%% (2.97.0) cicilang's: its CLAUDE.md states them, and no line of Cocolog's
%% does, so each repository has its own by its anchors (a rule of
%% cicilang's with no line is no rule of the repository read)
repo_rule(ccl_version, 'module/cicilang.cicili', 'the patch raised by one in ccl_p_version, and the modules built again',
          'CLAUDE.md', 'Every commit raises the version (owner''s rule)').
repo_rule(ccl_history, 'HISTORY.md', 'the step''s row in the index and its entry: what it did and found, its measurements, its gate numbers',
          'CLAUDE.md', '`HISTORY.md` keeps each step''s entry').
repo_rule(ccl_rules, 'RULES.md', 'the rule the step makes or changes, in its topic, and what it leaves of Not done',
          'CLAUDE.md', 'step that changes a rule edits that rule in place').
repo_rule(ccl_reader, 'library/ccl_syntax.pl', 'ccl_reader_version/1 raised for a change to the grammar or to what a cached read holds, its reason at the head of the comment',
          'CLAUDE.md', 'Bump `ccl_reader_version/1`').
repo_rule(ccl_lowering, 'library/ccl_ir.pl', 'ccl_lowering_version/1 raised for a change to what the check or the lowering emits, its reason at the head of the comment',
          'CLAUDE.md', 'Bump `ccl_lowering_version/1`').
repo_rule(ccl_notes, 'CLAUDE.md', 'the versions its head names',
          'CLAUDE.md', 'the versions are: the module').
repo_rule(ccl_gate, 'test/', 'a fixture or a gate''s check that holds each rule of the change',
          'CLAUDE.md', 'A rule is a check in a gate').

%% repo_rule_mark(Kind, Text): the rule is about one line of its file, and
%% is met by a change that adds a line with Text
repo_rule_mark(ccl_version, 'coco_m_unify_atom e (coco_m_arg e g 0) "').
repo_rule_mark(ccl_reader, 'ccl_reader_version(').
repo_rule_mark(ccl_lowering, 'ccl_lowering_version(').
repo_rule_mark(ccl_notes, 'the versions are: the module').

%% repo_generator(Tool, Output, File, Anchor): a file a tool writes, which
%% is run again and never edited (CLAUDE.md says so at Anchor)
repo_generator('tools/autoload/tables.pl', 'lib/autoload.cicili',
               'CLAUDE.md', 'GENERATED by tools/autoload/tables.pl').
repo_generator('tools/props/tables.pl', 'lib/swipl-props.cicili',
               'CLAUDE.md', '`tools/props/tables.pl` under the REFERENCE swipl').
repo_generator('tools/det/tables.pl', 'lib/swipl-det.cicili',
               'CLAUDE.md', 'generated by `tools/det/tables.pl`').
repo_generator('tools/dwim/system.pl', 'lib/swipl-system.cicili',
               'CLAUDE.md', '`tools/dwim/system.pl` under the REFERENCE swipl').
repo_generator('tools/ctype/tables.pl', 'lib/swipl-ctype.cicili',
               'CLAUDE.md', 'which tools/ctype/tables.pl generates').

repo_rules(Checkout, Commit, Rules) :-
    findall(F, ( repo_rule(_, _, _, F, _) ; repo_generator(_, _, F, _) ), Fs0),
    sort(Fs0, Fs),
    findall(F-Lines,
            ( member(F, Fs),
              format(atom(Args), 'show ~w:~w', [Commit, F]),
              (   catch(repo_git_lines(Checkout, Args, Lines), _, fail) -> true ; Lines = [] ) ),
            Texts),
    findall(rule(K, obligation(W, What), Ev),
            ( repo_rule(K, W, What, F, Anchor), repo_evidence(Texts, F, Anchor, Ev),
              \+ ( Ev = evidence(none, _), sub_atom(K, 0, _, _, ccl_) ) ),
            Rules0),
    findall(generator(T, O, Ev),
            ( repo_generator(T, O, F, Anchor), repo_evidence(Texts, F, Anchor, Ev) ),
            Gens),
    repo_at_modules(Checkout, Commit, Ats),
    findall(at_module(M), member(M, Ats), AtFacts),
    append([Rules0, Gens, AtFacts], Rules).

repo_evidence(Texts, F, Anchor, Ev) :-
    memberchk(F-Lines, Texts),
    (   nth1(N, Lines, L), sub_atom(L, _, _, _, Anchor)
    ->  Ev = evidence(F, N)
    ;   Ev = evidence(none, 0)
    ).

%% the modules whose public names a first call loads (3.66.0): at_modules/1
%% of the generator
repo_at_modules(Checkout, Commit, Mods) :-
    format(atom(Args), 'grep -h "^at_modules(" ~w -- tools/autoload/tables.pl', [Commit]),
    (   catch(repo_git(Checkout, Args, [L|_]), _, fail),
        sub_atom(L, B, _, 0, '.'),
        sub_atom(L, 0, B, _, T),
        catch(term_to_atom(at_modules(Mods0), T), _, fail),
        is_list(Mods0)
    ->  Mods = Mods0
    ;   Mods = []
    ).

%% ---- a change's files ----------------------------------------------------------
%%
%% repo_obligation(Kind, Change, RuleKind): the rules a change of Kind
%% obeys. `new' is a subject the model has no definition of.

repo_obligation(engine, version).
repo_obligation(engine, status).
repo_obligation(engine, compat).
repo_obligation(engine, notes).
repo_obligation(engine, swipl_file).
repo_obligation(module(_), version).
repo_obligation(module(_), status).
repo_obligation(module(_), compat).
repo_obligation(library(_), version).
repo_obligation(library(_), status).
repo_obligation(library(_), new_library).
repo_obligation(library(_), notes).
repo_obligation(library(_), tutorial_run).
repo_obligation(library(_), index_row).
repo_obligation(cicilang, RK) :-
    member(RK, [ccl_version, ccl_history, ccl_rules, ccl_reader, ccl_lowering, ccl_notes, ccl_gate]).

repo_obligation_new(engine, builtin_modes).
repo_obligation_new(engine, error_context).
repo_obligation_new(module(_), error_context).

repo_predict(Facts, change(Kind, Subjects), Files) :-
    repo_predict(Facts, change(Kind, Subjects, []), Files).
repo_predict(Facts, change(Kind, Subjects, Options), Files) :-
    findall(F, repo_predict_one(Facts, Kind, Subjects, F), Fs0),
    (   memberchk(from(notdone), Options)
    ->  findall(F, repo_rule_file(Facts, notdone, Kind, F), Fs1)
    ;   Fs1 = []
    ),
    append(Fs0, Fs1, Fs2),
    sort(Fs2, Files).

repo_predict_one(_, notes(Files), _, F) :- member(F, Files).
repo_predict_one(_, tutorial(P), _, P).
repo_predict_one(Facts, Kind, Subjects, F) :-
    \+ Kind = notes(_), \+ Kind = tutorial(_),
    (   member(S, Subjects),
        repo_subject_file(Facts, Kind, S, F)
    ;   repo_obligation(Kind, RK),
        repo_rule_file(Facts, RK, Kind, F)
    ;   member(S, Subjects),
        \+ repo_subject_file(Facts, Kind, S, _),
        repo_obligation_new(Kind, RK),
        repo_rule_file(Facts, RK, Kind, F)
    ;   Kind = module(M),
        memberchk(at_module(M), Facts),
        member(S, Subjects),
        \+ repo_subject_file(Facts, Kind, S, _),
        repo_rule_file(Facts, autoload, Kind, F)
    ;   repo_kind_file(Facts, Kind, F)
    ;   member(Name/_, Subjects),
        repo_test_file(Facts, Name, F)
    ).

%% where a subject is defined: a row of a table, or a clause of its
%% name in the kind's own files
repo_subject_file(Facts, Kind, Name/Arity, F) :-
    (   member(def(row(T, Name, Arity, Fn), F0, _), Facts),
        repo_def_table(T),
        (   Fn \== '', memberchk(def(func(Fn), F1, _), Facts)
        ->  F = F1
        ;   F = F0
        )
    ;   member(def(clause(Name, A), F, _), Facts),
        ( A == '?' -> true ; A =:= Arity )
    ),
    repo_in_kind(Facts, Kind, F),
    \+ memberchk(generator(_, F, _), Facts).

%% a table whose rows DEFINE predicates: the engine's *builtins* and a
%% module's *NAME-predicates*; *iso-predicates* and the generated tables
%% only say what swipl does
repo_def_table(builtins).
repo_def_table(T) :-
    atom_concat(M, '-predicates', T),
    \+ memberchk(M, [iso, 'swipl-system']).

repo_in_kind(Facts, engine, F) :-
    memberchk(file(F, K), Facts),
    ( K = engine(_) ; K == root ).
repo_in_kind(Facts, module(M), F) :-
    memberchk(file(F, K), Facts),
    ( K = module(M) ; K = engine(_) ).
repo_in_kind(Facts, library(L), F) :-
    memberchk(file(F, library(L)), Facts).

repo_rule_file(Facts, RK, Kind, F) :-
    memberchk(rule(RK, obligation(Where, _), _), Facts),
    (   sub_atom(Where, _, 1, 0, '/')
    ->  repo_dir_file(Facts, RK, Where, Kind, F)
    ;   F = Where
    ).

%% a rule that names a directory: a NEW file there, new_file(Dir, Suffix),
%% which a file the change adds under Dir and ending in Suffix is
repo_dir_file(_, new_library, Dir, library(L), new_file(Dir, Suffix)) :-
    atomic_list_concat(['-', L, '.pl'], Suffix).
repo_dir_file(_, swipl_file, Dir, _, new_file(Dir, '.pl')).

repo_kind_file(_, module(M), F) :-
    atomic_list_concat(['modules/', M, '/', M, '.cicili'], F).
repo_kind_file(Facts, module(M), F) :-
    memberchk(case(M), Facts),
    atomic_list_concat(['test/', M, '.pl'], F).
repo_kind_file(_, library(L), F) :-
    atomic_list_concat(['library/', L, '.pl'], F).
repo_kind_file(_, library(L), F) :-
    atomic_list_concat(['test/', L, '.pl'], F).

%% a test file named for a subject: test/files/NAME*.pl
repo_test_file(Facts, Name, F) :-
    member(file(F, test_file), Facts),
    atom_concat('test/files/', Rest, F),
    sub_atom(Rest, 0, _, _, Name),
    sub_atom(Rest, _, 3, 0, '.pl').

%% ---- the score ----------------------------------------------------------------

repo_score(Checkout, Commit, Change, score(Touched, Missed, InVain)) :-
    repo_parent(Checkout, Commit, Parent),
    repo_discover(Checkout, Parent, Facts),
    repo_predict(Facts, Change, Predicted),
    repo_touched(Checkout, Commit, Touched),
    exclude(repo_covered(Facts, Predicted), Touched, Missed),
    exclude(repo_used(Facts, Touched), Predicted, InVain).

%% a touched file is covered by a file predicted, or by new_file(Dir,
%% Suffix) where the change added it
repo_covered(Facts, Predicted, F) :-
    (   memberchk(F, Predicted)
    ->  true
    ;   member(new_file(Dir, Suffix), Predicted),
        repo_new_match(Facts, Dir, Suffix, F)
    ->  true
    ).

repo_used(Facts, Touched, P) :-
    (   P = new_file(Dir, Suffix)
    ->  member(F, Touched), repo_new_match(Facts, Dir, Suffix, F), !
    ;   memberchk(P, Touched)
    ).

repo_new_match(Facts, Dir, Suffix, F) :-
    sub_atom(F, 0, _, _, Dir),
    sub_atom(F, _, _, 0, Suffix),
    \+ memberchk(file(F, _), Facts).

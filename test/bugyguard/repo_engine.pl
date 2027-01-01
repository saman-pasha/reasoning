%% test/bugyguard/repo_engine.pl -- the engines over a repository: changes, counterexamples, knowledge, the loops and the analyser
%%
%%     cocolog -s test/bugyguard/repo_engine.pl      from this repository's root
%%
%% No run here calls a model: where one is asked, a stub answers. All files
%% stand in one scratch directory, which is HOME too: git reads no
%% configuration of the user, and no state file of the user is read or
%% written.

:- use_module('test/prelude.pl').
:- use_module('coding/workflow/repo_intel.pl').
:- use_module('coding/workflow/repo_transform.pl').
:- use_module('coding/workflow/counterexample.pl').
:- use_module('coding/workflow/knowledge_loop.pl').
:- use_module('coding/workflow/autonomous.pl').
:- use_module('coding/workflow/autonomous_repo_loop.pl').
:- use_module(library(reasoning/live)).
:- use_module(library(json)).

main :-
    once(( between(1, 50, _), catch(scratch(Root), _, fail) )),   % a name that an earlier process left is passed by
    tre_t_isolate(Root),
    forall(member(S, [tre_s_changes, tre_s_refused, tre_s_in_place, tre_s_taken_back,
                      tre_s_own_out, tre_s_work_copy, tre_s_spec_texts, tre_s_random, tre_s_switches,
                      tre_s_reduction, tre_s_repairs, tre_s_more_repairs,
                      tre_s_reply, tre_s_ledger, tre_s_more_claims,
                      tre_s_no_start, tre_s_command_lines, tre_s_no_out,
                      tre_s_refused_step, tre_s_loop_told, tre_s_loop_report,
                      tre_s_loop_spec, tre_s_analysis_time, tre_s_analysis,
                      tre_s_analysis_rest]),
           tre_t_section(S, Root)),
    tre_t_remove(Root),
    checks_done.

%% A section that fails or raises is a red check of its own; the next one runs.
tre_t_section(S, Root) :-
    retractall(reason_live_stub(_, _, _)),
    G =.. [S, Root],
    (   catch(G, E, true)
    ->  ( var(E) -> true ; check(S, raised(E), ended) )
    ;   check(S, failed, ended)
    ).

%% ---- the shared parts ----------------------------------------------------

tre_t_isolate(Root) :-
    tre_t_path([Root, '/home'], Home),
    tre_t_write(Home, '.gitconfig', '[user]\n\tname = tester\n\temail = tester@localhost\n'),
    setenv('HOME', Home),
    setenv('GIT_CONFIG_NOSYSTEM', '1'),
    tre_t_path([Home, '/no-templates'], NoTemplates), tre_t_mkdir(NoTemplates),
    setenv('GIT_TEMPLATE_DIR', NoTemplates),              % no sample hooks in each repository
    forall(member(V, ['XDG_CONFIG_HOME', 'XDG_STATE_HOME', 'XDG_CACHE_HOME',
                      'GIT_CONFIG_GLOBAL', 'GIT_DIR', 'GIT_WORK_TREE', 'GIT_INDEX_FILE',
                      'BUGYGUARD_HISTORY', 'BUGYGUARD_REGRESSIONS', 'BUGYGUARD_CACHE_DIR',
                      'REASON_LIVE_KEY', 'ANTHROPIC_API_KEY', 'OPENAI_API_KEY']),
           unsetenv(V)).

tre_t_remove(Root) :-
    (   sub_atom(Root, _, _, _, 'cocolog_test')
    ->  format(atom(C), 'rm -rf -- ''~w''', [Root]), shell(C, _, _)
    ;   true
    ).

tre_t_path(Parts, Path) :- atomic_list_concat(Parts, '', Path).

tre_t_mkdir(D) :-
    (   exists_directory(D) -> true
    ;   file_directory_name(D, P), tre_t_mkdir(P), make_directory(D)
    ).

%% The text is an atom, or a list of codes where it holds a NUL.
tre_t_write(Dir, Name, Text) :-
    tre_t_path([Dir, '/', Name], File),
    file_directory_name(File, D), tre_t_mkdir(D),
    ( is_list(Text) -> Cs = Text ; atom_codes(Text, Cs) ),
    write_file_from_codes(File, Cs).

%% Does the file hold the text: `as_wanted', `absent', or the text there.
tre_t_holds(File, Want, Said) :-
    ( is_list(Want) -> Cs = Want ; atom_codes(Want, Cs) ),
    (   exists_file(File), read_file_to_codes(File, Now)
    ->  ( Now == Cs -> Said = as_wanted ; atom_codes(Said, Now) )
    ;   Said = absent
    ).

tre_t_names(Dir, Names) :-
    (   exists_directory(Dir)
    ->  directory_files(Dir, Fs0),
        findall(F, ( member(F, Fs0), \+ memberchk(F, ['.', '..']) ), Fs), sort(Fs, Names)
    ;   Names = absent
    ).

tre_t_json(Dir, Name, Json) :-
    tre_t_path([Dir, '/', Name], File),
    (   exists_file(File), read_file_to_codes(File, Cs), atom_codes(Text, Cs),
        catch(json_parse(Text, J), _, fail)
    ->  Json = J
    ;   Json = none
    ).

%% tre_t_get(+Json, +Keys, -Value): the field at the end of Keys, or `missing'.
tre_t_get(J, [], V) :- !, V = J.
tre_t_get(J, [K|Ks], V) :-
    (   J = json(Ps), memberchk(K-J1, Ps) -> tre_t_get(J1, Ks, V) ; V = missing ).

tre_t_gets(J, Ks, Vs) :- findall(V, ( member(K, Ks), tre_t_get(J, [K], V) ), Vs).

%% `yes' where the text holds each part, else what it is.
tre_t_says(Text, Parts, Said) :-
    (   atom(Text), forall(member(P, Parts), sub_atom(Text, _, _, _, P)) -> Said = yes
    ;   Said = no(Text)
    ).

tre_t_git(Repo, Args, Text) :-
    format(atom(C), 'git -C ''~w'' ~w 2>&1', [Repo, Args]), shell(C, Text, _).

%% tre_t_repo(+Root, +Name, +Files, -Repo): a repository of one commit with
%% the files Name-Text.
tre_t_repo(Root, Name, Files, Repo) :-
    tre_t_path([Root, '/', Name], Repo),
    forall(member(F-T, Files), tre_t_write(Repo, F, T)),
    format(atom(C), 'git init -q ''~w'' && git -C ''~w'' add -A && git -C ''~w'' -c user.name=tester -c user.email=tester@localhost commit -q -m initial',
           [Repo, Repo, Repo]),
    shell(C, _, 0).

%% tre_t_report(:Goal, ?Report, -Pass, -Quality): what the report of a runner
%% says; `no_report' where the runner fails or raises.
tre_t_report(Goal, Report, Pass, Quality) :-
    (   catch(Goal, _, fail), nonvar(Report), Report = wp_report(Pass0, Quality0, _, _, _, _)
    ->  Pass = Pass0, Quality = Quality0
    ;   Pass = no_report, Quality = json([])
    ).

tre_t_transform(Spec, Out, Pass, Q) :-
    tre_t_report(workflow_repo_transform_run(json(Spec), [out(Out)], R), R, Pass, Q).

%% The rows of a transformation, one for each operation.
tre_t_rows(Q, Rows) :-
    tre_t_get(Q, [transformations, operations], Rows0), ( is_list(Rows0) -> Rows = Rows0 ; Rows = [] ).

tre_t_python :- shell('command -v python3', _, 0).

%% `yes' where each byte of the file is a part of a character of UTF-8.
tre_t_utf8(File, Said) :-
    (   \+ exists_file(File) -> Said = absent
    ;   read_file_to_codes(File, Cs), member(C, Cs), C >= 0xDC80, C =< 0xDCFF -> Said = no
    ;   Said = yes
    ).

%% ---- changes of files: one dry run, each operation in a file of its own -----

%% tre_f_change(Label, File, Operation, Before, After)
tre_f_change('one line of a file with CRLF line ends', 'src/data.csv',
    [kind-replace_range, start_line-2, end_line-2, expected_text-'b,2', replacement-'b,9'],
    'a,1\r\nb,2\r\nc,3\r\n', 'a,1\r\nb,9\r\nc,3\r\n').
tre_f_change('a file with a byte order mark keeps it', 'src/mark.pl',
    [kind-replace_range, start_line-2, end_line-2, expected_text-'b(1).', replacement-'b(2).'],
    '\xFEFF\a(1).\nb(1).\n', '\xFEFF\a(1).\nb(2).\n').
tre_f_change('insert_after goes after end_line, and the last line stays with no newline', 'src/list.txt',
    [kind-insert_after, start_line-1, end_line-2, expected_text-'one\ntwo', replacement-new],
    'one\ntwo\nthree', 'one\ntwo\nnew\nthree').
tre_f_change('delete_range with the text that is there', 'src/del.txt',
    [kind-delete_range, start_line-2, end_line-2, expected_text-y], 'x\ny\nz\n', 'x\nz\n').
tre_f_change('a predicate with clauses over two lines', 'src/two.pl',
    [kind-replace_predicate, name-big, arity-1, replacement-'big(X) :- X > 11.'],
    'big(X) :-\n    X > 10.\nsmall(X) :-\n    X < 3.\n', 'big(X) :- X > 11.\nsmall(X) :-\n    X < 3.\n').
tre_f_change('a predicate in a file with a directive, facts and a cut', 'src/facts.pl',
    [kind-replace_predicate, name-top, arity-3, replacement-'top(X, Y, Z) :- Z is max(X, Y).'],
    ':- dynamic seen/1.\ncolour(red).\ntop(X, Y, X) :- X >= Y, !.\ntop(_, Y, Y).\n',
    ':- dynamic seen/1.\ncolour(red).\ntop(X, Y, Z) :- Z is max(X, Y).\n').
tre_f_change('a file that declares an operator', 'src/ops.pl',
    [kind-replace_range, start_line-3, end_line-3, expected_text-'other(1).', replacement-'other(2).'],
    ':- op(700, xfx, ===>).\nrule(a ===> b).\nother(1).\n', ':- op(700, xfx, ===>).\nrule(a ===> b).\nother(2).\n').
tre_f_change('a file with an operator of a library that it imports', 'src/imported.pl',
    [kind-replace_range, start_line-3, end_line-3, expected_text-'other(1).', replacement-'other(2).'],
    ':- use_module(library(andpar)).\nboth :- a & b.\nother(1).\n', ':- use_module(library(andpar)).\nboth :- a & b.\nother(2).\n').
tre_f_change('a program of Perl, whose name ends in .pl too', 'src/perl.pl',
    [kind-replace_range, start_line-3, end_line-3, expected_text-'exit 0;', replacement-'print "a" . "b". "c";\nexit 0;'],
    'use strict;\nprint "one.\\n";\nexit 0;\n', 'use strict;\nprint "one.\\n";\nprint "a" . "b". "c";\nexit 0;\n').
tre_f_change('a file through a link that stays in the repository', 'src/inside.txt',
    [kind-replace_range, start_line-1, end_line-1, replacement-new], 'old\n', 'new\n').
tre_f_change('a file whose name is not ASCII', 'src/\x65E5\\x672C\.txt',
    [kind-replace_range, start_line-1, end_line-1, expected_text-one, replacement-two], 'one\n', 'two\n').
tre_f_change('a grammar rule is the predicate with two arguments more', 'src/grammar.pl',
    [kind-replace_predicate, name-greet, arity-2, replacement-'greet --> [hi].'],
    'greet --> [hello], name(_).\nname(N) --> [N].\n', 'greet --> [hi].\nname(N) --> [N].\n').
tre_f_change('a single-sided rule is a clause of its head', 'src/rules.pl',
    [kind-replace_predicate, name-size, arity-2, replacement-'size(L, N) => length(L, N).'],
    'size([], N) => N = 0.\nsize([_|T], N), true => size(T, M), N is M + 1.\nend.\n', 'size(L, N) => length(L, N).\nend.\n').
tre_f_change('a comment between the clauses goes with them', 'src/notes.pl',
    [kind-replace_predicate, name-a, arity-1, replacement-'a(3).'],
    'a(1).\n% the second\na(2).\nb.\n', 'a(3).\nb.\n').
tre_f_change('insert_after that is given by its end_line alone', 'src/after.txt',
    [kind-insert_after, end_line-2, expected_text-two, replacement-new], 'one\ntwo\nthree\n', 'one\ntwo\nnew\nthree\n').
tre_f_change('a null line is a line that is not given', 'src/null.txt',
    [kind-insert_after, start_line- @(null), end_line-1, replacement-new], 'one\ntwo\n', 'one\nnew\ntwo\n').
tre_f_change('a predicate of a script whose first line is #!', 'src/script.pl',
    [kind-replace_predicate, name-one, arity-1, replacement-'one(2).'],
    '#!/usr/bin/env cocolog\none(1).\ntwo(1).\n', '#!/usr/bin/env cocolog\none(2).\ntwo(1).\n').
tre_f_change('a predicate beside the one of a module that has its name', 'src/hook.pl',
    [kind-replace_predicate, name-message, arity-3, replacement-'message(new, X, X).'],
    'message(one, X, X).\nprolog:message(three) --> [].\nuse(X) :- message(X, [], _).\n',
    'message(new, X, X).\nprolog:message(three) --> [].\nuse(X) :- message(X, [], _).\n').
tre_f_change('a comment that ends on the last line of the predicate goes with it', 'src/last.pl',
    [kind-replace_predicate, name-a, arity-1, replacement-'a(3).'],
    'a(1).\na(2). /* b(1). */ % the last\nc(1).\n', 'a(3).\nc(1).\n').
tre_f_change('a file that an attribute calls binary', 'src/called_binary.txt',
    [kind-replace_range, start_line-2, end_line-2, replacement-'new text'], 'one\nold text\n', 'one\nnew text\n').
tre_f_change(python, 'a function in a block, with a helper before it', 'src/block.py',
    [kind-replace_python_function, name-f, replacement-'    def half(x):\n        return x / 2\n\n    def f(x):\n        return half(x)\n'],
    'if True:\n    z = 1\n    def f(x):\n        return x\n    y = 2\n',
    'if True:\n    z = 1\n    def half(x):\n        return x / 2\n\n    def f(x):\n        return half(x)\n    y = 2\n').
tre_f_change(python, 'the last function of a class is deleted', 'src/fewer.py',
    [kind-replace_python_function, name-b, replacement-''],
    'class A:\n    def a(self):\n        return 1\n\n    def b(self):\n        return 2\n\n\nx = 1\n',
    'class A:\n    def a(self):\n        return 1\n\n\n\nx = 1\n').
tre_f_change(python, 'a function with spaces on its blank line', 'src/box.py',
    [kind-replace_python_function, name-add, replacement-'    def add(self, v):\n        self.items.append(v)\n        self.count += 1'],
    'class Box:\n    def add(self, v):\n        self.items.append(v)\n    \n        self.count += 1\n\n    def size(self):\n        return self.count\n',
    'class Box:\n    def add(self, v):\n        self.items.append(v)\n        self.count += 1\n\n    def size(self):\n        return self.count\n').
tre_f_change(python, 'a function with its signature over several lines', 'src/price.py',
    [kind-replace_python_function, name-price, replacement-'def price(amount, rate=3):\n    return amount * rate'],
    'def price(\n    amount,\n    rate=2,\n):\n    return amount * rate\n\n\ndef other():\n    return 0\n',
    'def price(amount, rate=3):\n    return amount * rate\n\n\ndef other():\n    return 0\n').
tre_f_change(python, 'a function with a string at the left margin', 'src/text.py',
    [kind-replace_python_function, name-text, replacement-'def text():\n    return 1'],
    'def text():\n    return """\nat the margin\n"""\n\n\ndef last():\n    return 1\n',
    'def text():\n    return 1\n\n\ndef last():\n    return 1\n').
tre_f_change(python, 'a function with a decorator, which stays', 'src/cached.py',
    [kind-replace_python_function, name-cached, replacement-'def cached(x):\n    return x * 3'],
    'import functools\n\n\n@functools.cache\ndef cached(x):\n    return x * 2\n', 'import functools\n\n\n@functools.cache\ndef cached(x):\n    return x * 3\n').
tre_f_change(python, 'a function with a comment at the left margin', 'src/total.py',
    [kind-replace_python_function, name-total, replacement-'def total(xs):\n    return sum(xs)'],
    'def total(xs):\n    n = 0\n# each item\n    for x in xs:\n        n += x\n    return n\n', 'def total(xs):\n    return sum(xs)\n').

%% 82,893 bytes: more than a digest of a text in memory takes.
tre_t_large(Text) :-
    findall(L, ( between(1, 3000, I), format(atom(L), 'line ~d of the large file\n', [I]) ), Ls),
    atomic_list_concat(Ls, Text).

tre_s_changes(Root) :-
    section('a change of a file: its bytes, its lines and its digests'),
    findall(c(L, F, Op, Old, New), tre_f_change(L, F, Op, Old, New), Cs0),
    (   tre_t_python
    ->  findall(c(L1, F1, Op1, Old1, New1), tre_f_change(python, L1, F1, Op1, Old1, New1), Cs1)
    ;   Cs1 = [], format("     (the functions of Python are skipped: no python3)~n", [])
    ),
    append(Cs0, Cs1, Cs),
    tre_t_large(Large),
    atom_codes(rec, Bytes), append(Bytes, [0, 1, 2, 10, 0'e, 0'n, 0'd, 10], Binary),
    findall(F2-Old2, member(c(_, F2, _, Old2, _), Cs), Fs),
    tre_t_path([Root, '/changes/src'], Src), tre_t_mkdir(Src), tre_t_write(Root, 'changes/data/real.txt', ''),
    format(atom(Ln), 'ln -s ../data/real.txt ''~w/inside.txt''', [Src]), shell(Ln, _, 0),
    tre_t_repo(Root, changes, ['.gitattributes'-'src/called_binary.txt -diff\n', 'src/large.txt'-Large, 'src/bin.dat'-Binary|Fs], Repo),
    LargeSha = '83cf69516b50337c3b1feb3ffe060ebf77782e8fdbba9e51ca4bd50aab2224bc',
    findall(json([file-F3|Op3]), member(c(_, F3, Op3, _, _), Cs), Ops),
    findall(P-T-N, current_op(P, T, N), OpsBefore0), sort(OpsBefore0, OpsBefore),
    tre_t_path([Root, '/changes-out'], Out),
    tre_t_git(Repo, 'rev-parse HEAD', Head),
    tre_t_transform([repo-Repo, revision-Head, test_cmd-'grep -qx two src/list.txt',
                     operations-[json([file-'src/large.txt', kind-replace_range, start_line-3, end_line-3,
                                       expected_sha256-LargeSha, replacement-'another line 3'])|Ops]], Out, Pass, Q),
    length(Ops, NOps0), NOps is NOps0 + 1,
    tre_t_gets(Q, [operations_passed, operations_failed, test_pass, target_unchanged, error], Vs),
    check('a dry run with each kind of operation passes, its test and its patch check too',
          Pass-Vs, true-[NOps, 0, @(true), @(true), '']),
    tre_t_path([Out, '/work/repo'], Work),
    forall(member(c(L4, F4, _, Old4, New4), Cs),
           ( tre_t_path([Work, '/', F4], W4), tre_t_holds(W4, New4, S4),
             tre_t_path([Repo, '/', F4], R4), tre_t_holds(R4, Old4, S5),
             check(L4, S4-S5, as_wanted-as_wanted) )),
    tre_t_path([Work, '/src/large.txt'], WL),
    ( atom_concat('line 1 of the large file\nline 2 of the large file\nline 3 of the large file\n', Tail, Large) -> true ; Tail = '' ),
    atom_concat('line 1 of the large file\nline 2 of the large file\nanother line 3\n', Tail, LargeNew),
    tre_t_holds(WL, LargeNew, SL0), ( SL0 == as_wanted -> SL = SL0 ; SL = another_text ),
    check('the digest of a file of more than 64 KB holds, and its one line is changed', SL, as_wanted),
    tre_t_git(Work, 'diff --numstat -- src/data.csv', Stat),
    check('the change of one line of a CRLF file is one line of the diff', Stat, '1\t1\tsrc/data.csv'),
    tre_t_path([Out, '/changes.patch'], PatchF), ( read_file_to_codes(PatchF, PatchCs) -> atom_codes(Patch, PatchCs) ; Patch = '' ),
    tre_t_says(Patch, ['\n-old text\n+new text\n'], InPatch), ( InPatch == yes -> Bin = yes ; Bin = no ),
    check('the patch has the lines of the file that an attribute calls binary', Bin, yes),
    tre_t_get(Q, [repo_ir, base_files], Base0), ( is_list(Base0) -> Base = Base0 ; Base = [] ),
    findall(H, ( member(F5, ['src/bin.dat', 'src/large.txt', 'src/\x65E5\\x672C\.txt']), member(B5, Base),
                 tre_t_gets(B5, [file, sha256], [F5, H]) ), Hs),
    check('the digests of repo_ir.json: a binary file, a large one and one whose name is not ASCII',
          Hs, ['294ff54066d287eaabe0b1bf24796ed98fbd1f2e8b71727f967aa0bd04867d08', LargeSha,
               '2c8b08da5ce60398e1f19af0e5dccc744df274b826abe585eaba68c525434806']),
    tre_t_rows(Q, Rows),
    findall(Ls6, ( member(Row6, Rows), tre_t_gets(Row6, [file, comment_lines], ['src/notes.pl', Ls6]) ), Notes),
    check('the row names the comment lines that went', Notes, [[2]]),
    findall(F7-Ps7, ( member(Row7, Rows), tre_t_gets(Row7, [file, parse_status], [F7, Ps7]),
                      memberchk(F7, ['src/ops.pl', 'src/imported.pl', 'src/del.txt']) ), Read),
    check('what the read of the new text says', Read,
          ['src/del.txt'-not_applicable, 'src/ops.pl'-ok, 'src/imported.pl'-not_applicable]),
    findall(P1-T1-N1, current_op(P1, T1, N1), OpsAfter0), sort(OpsAfter0, OpsAfter),
    ( OpsAfter == OpsBefore -> OpsSame = same ; OpsSame = changed ),
    check('the operators of the files are no operators of the program after it', OpsSame, same).

%% ---- operations that are refused ------------------------------------------

%% tre_f_refused(Label, File, Operation, Before)
tre_f_refused('delete_range where another text stands there', 'src/del.txt',
    [kind-delete_range, start_line-2, end_line-2, expected_text-'this is not line 2'], 'one\ntwo\nthree\n').
tre_f_refused('insert_after where another text stands there', 'src/ins.txt',
    [kind-insert_after, start_line-2, end_line-2, expected_text-'this is not line 2', replacement-new], 'one\ntwo\nthree\n').
tre_f_refused('a replacement that is not there deletes nothing', 'src/none.txt',
    [kind-replace_range, start_line-2, end_line-2], 'one\ntwo\nthree\n').
tre_f_refused('lines that the file does not have', 'src/short.txt',
    [kind-replace_range, start_line-3, end_line-5, replacement-new], 'one\ntwo\nthree\n').
tre_f_refused('a digest that is not the one of the file', 'src/sha.txt',
    [kind-replace_range, start_line-1, end_line-1, replacement-new,
     expected_sha256-'83cf69516b50337c3b1feb3ffe060ebf77782e8fdbba9e51ca4bd50aab2224bc'], 'one\n').
tre_f_refused('a new text that does not read', 'src/bad.pl',
    [kind-replace_range, start_line-1, end_line-1, replacement-'a(1'], 'a(1).\nb(1).\n').
tre_f_refused('a new text that does not read, in a file with an operator of a library', 'src/worse.pl',
    [kind-replace_range, start_line-3, end_line-3, replacement-'other(2'],
    ':- use_module(library(andpar)).\nboth :- a & b.\nother(1).\n').
tre_f_refused('a directive between the clauses of a predicate', 'src/gap.pl',
    [kind-replace_predicate, name-alpha, arity-1, replacement-'alpha(three).'],
    'alpha(one).\n:- use_module(library(lists)).\nalpha(two).\nlast_of(L, X) :- last(L, X).\n').
tre_f_refused('a comment that ends on the line of the first clause', 'src/head.pl',
    [kind-replace_predicate, name-foo, arity-1, replacement-'foo(3).'],
    '/* header of the file,\n   up to here */ foo(1).\nfoo(2).\n/* another note */\nbar(1).\n').
tre_f_refused('a comment that begins on the last line of the predicate', 'src/tail.pl',
    [kind-replace_predicate, name-a, arity-1, replacement-'a(3).'],
    'a(1).\na(2). /* as it was:\nb(1). % */\nc(1).\n').
tre_f_refused('a clause of a module between the clauses', 'src/inner.pl',
    [kind-replace_predicate, name-sel, arity-1, replacement-'sel(0).'],
    'sel(9).\nuser:(sel(X) :- X > 1).\nsel(3).\n').
tre_f_refused('replace_predicate with no arity', 'src/arity.pl',
    [kind-replace_predicate, name-go, replacement-'go :- true.'], 'go.\ngo(1).\n').
tre_f_refused('a line of a script that does not read', 'src/script2.pl',
    [kind-replace_range, start_line-2, end_line-2, replacement-'one(2'], '#!/usr/bin/env cocolog\none(1).\ntwo(1).\n').
tre_f_refused(python, 'a function that loses its indent takes the statement after it', 'src/block2.py',
    [kind-replace_python_function, name-f, replacement-'def f(x):\n    return 3'],
    'if True:\n    z = 1\n    def f(x):\n        return x\n    y = 2\n').
tre_f_refused(python, 'a function that is deleted leaves its decorator to the next one', 'src/decorated.py',
    [kind-replace_python_function, name-a, replacement-''],
    'import functools\n\n\n@functools.cache\ndef a():\n    return 1\n\n\ndef b():\n    return 2\n').
tre_f_refused(python, 'a function whose name the file defines twice', 'src/twice.py',
    [kind-replace_python_function, name-f, replacement-'    def f(self):\n        return 3'],
    'class A:\n    def f(self):\n        return 1\n\n\nclass B:\n    def f(self):\n        return 2\n').
tre_f_refused(python, 'a function that takes the method after it out of its class', 'src/a.py',
    [kind-replace_python_function, name-f, replacement-'def f(self):\n    return 1'],
    'class A:\n    x = 1\n\n    def f(self):\n        return 1\n\n    def g(self):\n        return 2\n').

tre_s_refused(Root) :-
    section('an operation that does not fit is refused, and the file stays'),
    findall(c(L, F, Op, Old), tre_f_refused(L, F, Op, Old), Cs0),
    ( tre_t_python -> findall(c(L1, F1, Op1, Old1), tre_f_refused(python, L1, F1, Op1, Old1), Cs1) ; Cs1 = [] ),
    append(Cs0, Cs1, Cs),
    atom_codes('one\nrec', NB), append(NB, [0, 1, 10, 0'e, 0'n, 0'd, 10], Nul),
    findall(F2-Old2, member(c(_, F2, _, Old2), Cs), Fs),
    tre_t_write(Root, 'outside.txt', 'my own settings\n'),
    tre_t_path([Root, '/outside.txt'], Outside),
    tre_t_path([Root, '/refused/src'], Src), tre_t_mkdir(Src),
    format(atom(Ln), 'ln -s ''~w'' ''~w/link.txt''', [Outside, Src]), shell(Ln, _, 0),
    tre_t_repo(Root, refused, ['src/nul.dat'-Nul, 'src/touched.txt'-'as it was\n'|Fs], Repo),
    findall(json([file-F3|Op3]), member(c(_, F3, Op3, _), Cs), Ops),
    tre_t_path([Root, '/refused-out'], Out),
    format(atom(Touch), 'echo more >> ''~w/src/touched.txt''', [Repo]),
    One = [start_line-1, end_line-1, replacement-'WRITTEN'],
    tre_t_transform([repo-Repo, test_cmd-Touch,
                     operations-[json([kind-replace_range, file-'src/link.txt'|One]),
                                 json([kind-replace_range, file-'src/nul.dat'|One])|Ops]], Out, Pass, Q),
    tre_t_rows(Q, Rows),
    findall(P4, ( member(Row4, Rows), tre_t_get(Row4, [pass], P4) ), Ps),
    (   append([PLink, PNul], PRest, Ps) -> true ; PLink = none, PNul = none, PRest = [] ),
    tre_t_holds(Outside, 'my own settings\n', SOut),
    check('a symbolic link that leaves the repository, and the file that it leads to',
          PLink-SOut, @(false)-as_wanted),
    tre_t_path([Out, '/work/repo'], Work),
    tre_t_path([Work, '/src/nul.dat'], WNul), tre_t_holds(WNul, Nul, SNul),
    check('a file with a NUL byte', PNul-SNul, @(false)-as_wanted),
    forall(nth1(I, Cs, c(L5, F5, _, Old5)),
           ( ( nth1(I, PRest, P5) -> true ; P5 = none ),
             tre_t_path([Work, '/', F5], W5), tre_t_holds(W5, Old5, S5),
             check(L5, P5-S5, @(false)-as_wanted) )),
    findall(E5, ( member(Row5, Rows), tre_t_get(Row5, [error], E5), atom(E5), sub_atom(E5, _, _, _, 'the file has no lines 3 to 5') ), Es5),
    check('the lines that are not there are named', Es5, ['the file has no lines 3 to 5: it has 3']),
    tre_t_get(Q, [error], E6), tre_t_says(E6, ['operation 1: '], E7),
    check('the run does not pass and names its first operation that is refused', Pass-E7, false-yes),
    tre_t_get(Q, [target_unchanged], TU),
    check('target_unchanged is looked at after the run: the test command wrote in the repository', TU, @(false)).

%% ---- a change in the repository itself --------------------------------------

tre_s_in_place(Root) :-
    section('dry_run false: the whole change that is tested, or nothing'),
    Lib = 'def old_name(x):\n    return x\n', App = 'from lib import old_name\n',
    tre_t_repo(Root, 'a place', ['src/lib.txt'-Lib, 'src/app.txt'-App, 'src/user.txt'-'1\n'], Repo),
    tre_t_write(Repo, 'src/user.txt', '1\nan edit of the user\n'),
    tre_t_path([Repo, '/src/lib.txt'], LibF), tre_t_path([Repo, '/src/app.txt'], AppF),
    tre_t_path([Repo, '/src/user.txt'], UserF),
    New = json([kind-replace_range, file-'src/lib.txt', start_line-1, end_line-1,
                expected_text-'def old_name(x):', replacement-'def new_name(x):']),
    tre_t_path([Root, '/place-1'], O1),
    tre_t_transform([repo-Repo, dry_run- @(false),
                     operations-[New, json([kind-replace_range, file-'src/app.txt', start_line-1, end_line-1,
                                            expected_text-'not what is there', replacement-'from lib import new_name'])]], O1, P1, _),
    tre_t_holds(LibF, Lib, S1), tre_t_holds(AppF, App, S2),
    check('one of two operations is refused: no file is changed', [P1, S1, S2], [false, as_wanted, as_wanted]),
    tre_t_path([Root, '/place-2'], O2),
    tre_t_transform([repo-Repo, dry_run- @(false), operations-[New], test_cmd-'grep -q old_name src/lib.txt'], O2, P2, Q2),
    tre_t_holds(LibF, Lib, S3), tre_t_get(Q2, [test_pass], TP2),
    check('the test fails: the file has its old bytes again', [P2, TP2, S3], [false, @(false), as_wanted]),
    tre_t_path([Root, '/place-3'], O3),
    tre_t_transform([repo-Repo, dry_run- @(null), operations-[New]], O3, P3, _),
    tre_t_holds(LibF, Lib, S4),
    check('only an explicit false writes in the repository', [P3, S4], [false, as_wanted]),
    tre_t_path([Root, '/place-4'], O4),
    tre_t_transform([repo-Repo, dry_run- @(false), write_dir-src,
                     operations-[json([kind-replace_range, file-'lib.txt', start_line-1, end_line-1, replacement-'def new_name(x):'])]], O4, P4, Q4),
    tre_t_holds(LibF, 'def new_name(x):\n    return x\n', S5), tre_t_holds(UserF, '1\nan edit of the user\n', S6),
    tre_t_path([O4, '/changes.patch'], PF), ( read_file_to_codes(PF, PCs) -> atom_codes(Patch, PCs) ; Patch = '' ),
    ( sub_atom(Patch, _, _, _, 'user.txt') -> UserIn = in_the_patch ; UserIn = not_in_the_patch ),
    tre_t_gets(Q4, [test_pass, target_unchanged], V4),
    check('a change that fits is made, the edit of the user stays and is not in the patch; a test that was not run has no result',
          [P4, S5, S6, UserIn, V4], [true, as_wanted, as_wanted, not_in_the_patch, [@(null), @(false)]]),
    tre_t_path([Root, '/place-7'], O7), tre_t_mkdir(O7), tre_t_path([O7, '/report.json'], Taken), tre_t_mkdir(Taken),
    tre_t_transform([repo-Repo, dry_run- @(false), operations-[json([kind-delete_range, file-'src/lib.txt', start_line-2, end_line-2])]], O7, P7, Q7),
    tre_t_holds(LibF, 'def new_name(x):\n    return x\n', S8), tre_t_get(Q7, [error], E7), tre_t_says(E7, ['report cannot be written'], W7),
    check('a run whose report cannot be written changes nothing', [P7, S8, W7], [false, as_wanted, yes]),
    tre_t_path([Root, '/place-5'], O5),
    tre_t_transform([repo-Repo, dry_run- @(false), test_cmd-'grep -q old_name src/lib.txt # the old name',
                     operations-[json([kind-replace_range, file-'src/lib.txt', start_line-1, end_line-1, replacement-'def old_name(x):'])]], O5, P5, Q5),
    tre_t_get(Q5, [test_pass], TP5), tre_t_holds(LibF, Lib, S7),
    check('a test command that ends in a comment is run', [P5, TP5, S7], [true, @(true), as_wanted]),
    tre_t_git(Repo, 'checkout -q -- .', _),
    tre_t_write(Root, 'other.gitconfig', '[diff]\n\tnoprefix = true\n\tcontext = 0\n[apply]\n\twhitespace = error\n[color]\n\tui = always\n'),
    tre_t_path([Root, '/other.gitconfig'], GC), tre_t_path([Root, '/place-6'], O6),
    setup_call_cleanup(setenv('GIT_CONFIG_GLOBAL', GC),
        tre_t_transform([repo-Repo, operations-[json([kind-replace_range, file-'src/lib.txt', start_line-2, end_line-2, replacement-'    return x  '])]], O6, P6, Q6),
        unsetenv('GIT_CONFIG_GLOBAL')),
    tre_t_get(Q6, [patch, apply_check], AC6),
    check('the patch of a dry run applies, whatever git is told by the user', [P6, AC6], [true, @(true)]).

%% ---- a change that is taken back, and one that a stopped run left ------------------

tre_s_taken_back(Root) :-
    section('dry_run false: what is saved while the test runs, what Python compiled, and a run that was stopped'),
    Old = 'def f(n):\n    return n\n',
    tre_t_repo(Root, 'taken back', ['f.py'-Old], Repo), tre_t_path([Repo, '/f.py'], F),
    Op = json([kind-replace_range, file-'f.py', start_line-2, end_line-2, expected_text-'    return n', replacement-'    return 0']),
    Here = [repo-Repo, dry_run- @(false), operations-[Op]],
    tre_t_path([Root, '/taken-1'], O1),
    tre_t_transform([test_cmd-'printf "# a line of the user\\n" >> f.py; exit 1'|Here], O1, P1, Q1),
    tre_t_holds(F, Old, S1), tre_t_path([O1, '/backup/f.py.changed-1'], K1),
    tre_t_holds(K1, 'def f(n):\n    return 0\n# a line of the user\n', H1),
    tre_t_get(Q1, [error], E1), tre_t_says(E1, [K1], N1),
    check('the test fails after somebody saved the file: it has its old bytes, and his text is kept and named',
          [P1, S1, H1, N1], [false, as_wanted, as_wanted, yes]),
    %% A test that looks for the report of the run before it. With that report
    %% gone the directory is as a run leaves it that is stopped in its test.
    tre_t_path([Root, '/taken-3'], O3), tre_t_path([O3, '/report.json'], R3), tre_t_path([O3, '/changes.patch'], D3),
    tre_t_transform([repo-Repo, operations-[Op]], O3, P3, _),
    format(atom(T4), 'test ! -e ''~w''', [R3]), tre_t_transform([test_cmd-T4|Here], O3, P4, _),
    check('while the test runs no report of an earlier run stands beside the patch', P3-P4, true-true),
    catch(delete_file(R3), _, true), ( exists_file(D3), read_file_to_codes(D3, Patch3) -> true ; Patch3 = [] ),
    tre_t_transform(Here, O3, P5, Q5), tre_t_holds(D3, Patch3, S5), tre_t_get(Q5, [error], E5), tre_t_says(E5, ['apply -R', D3], N5),
    tre_t_names(O3, Ns5), ( memberchk('report.json', Ns5) -> W5 = written ; W5 = nothing ),
    check('a run in the directory of a stopped one writes nothing there: the patch that takes its change back stays',
          [P5, S5, N5, W5], [false, as_wanted, yes, nothing]),
    ( atom(E5), atomic_list_concat([_, Back|_], '`', E5) -> shell(Back, _, _) ; true ),
    tre_t_holds(F, Old, S6), tre_t_transform(Here, O3, P6, _),
    check('the command that it names takes the change back, and then the directory can be used', S6-P6, as_wanted-true),
    tre_t_git(Repo, 'checkout -q -- .', _),
    %% The two texts have one length, and both are written in one second: the
    %% test waits for the begin of the next one (the clock of the files is late).
    (   tre_t_python
    ->  tre_t_path([Root, '/taken-2'], O2),
        tre_t_transform([test_cmd-'python3 -c "import os, time; time.sleep(1.1 - time.time() % 1); os.utime(\'f.py\'); import f; assert f.f(5) == 5"'|Here], O2, P2, _),
        tre_t_holds(F, Old, S2),
        format(atom(C2), 'cd ''~w'' && python3 -c "import f; print(f.f(5), end=str())"', [Repo]), shell(C2, T2, _),
        check('the program that the test refused is not what Python runs after it', [P2, S2, T2], [false, as_wanted, '5'])
    ;   true
    ).

%% ---- the output directory --------------------------------------------------------

%% tre_t_engine(+Engine, +Repo, +Root, +Out, -Pass, -Error, -Said): a run that
%% comes to its end in a directory of its own, but for the loop, which there is not.
tre_t_engine(Engine, Repo, Root, Out, Pass, Error, Said) :-
    tre_t_engine_goal(Engine, Repo, Root, Out, R, Goal), tre_t_report(Goal, R, Pass, Q),
    tre_t_get(Q, [error], Error), ( nonvar(R), R = wp_report(_, _, _, _, _, Said0) -> Said = Said0 ; Said = none ).

tre_t_engine_goal(transform, Repo, _, Out, R, workflow_repo_transform_run(json([repo-Repo, operations-[Op]]), [out(Out)], R)) :-
    Op = json([kind-replace_range, file-'a.txt', start_line-1, end_line-1, replacement-two]).
tre_t_engine_goal(counterexample, _, Root, Out, R, workflow_counterexample_run(Spec, [out(Out)], R)) :-
    Spec = json([runner-'grep -q bad "$BUGYGUARD_INPUT_FILE" && { echo bad seen; exit 1; }; exit 0', cwd-Root, input-[ok, bad],
                 invariants-[json([id-'I1', statement-s, symptom-'bad seen'])]]).
tre_t_engine_goal(knowledge, _, _, Out, R, workflow_knowledge_run(Spec, [out(Out)], R)) :-
    Spec = json([request-json([id-'K-40', kind-fact, question-q]), candidates-[json([claim-c, experiments-[json([name-t, command-true])]])]]).
tre_t_engine_goal(autonomous, Repo, _, Out, R, workflow_autonomous_run(json([repo-Repo, rounds-1, jobs-1]), [out(Out)], R)).
tre_t_engine_goal(loop, Repo, Root, Out, R, workflow_autonomous_repo_loop_run(Spec, [out(Out)], R)) :-
    Spec = json([task-tre_none, action-report, item-'an_item/3', checkout-Repo, base-'1111111111', spec_commit-'2222222', proposals-[],
                 work-Root, keep-Root, kind_term-'option_list(x/1, m, p, [])']).

tre_s_own_out(Root) :-
    section('the output directory is not the repository, and no file of somebody else in it is written over'),
    Mine = ['report.json'-'{"mine": 1}\n', 'summary.json'-'{"mine": 2}\n', 'report.md'-'mine\n', 'changes.patch'-'mine\n', 'counterexample.json'-'{"runner": "mine"}\n'],
    tre_t_repo(Root, 'own out', ['a.txt'-'one\n', 'test/run.sh'-'exit 0\n'|Mine], Repo), tre_t_path([Repo, '/../own out'], Again),
    findall(N1-P1-S1-D1-G1, ( member(N1-O1, [transform-Repo, autonomous-Again, loop-Repo]), tre_t_engine(N1, Repo, Root, O1, P1, E1, D1),
                              tre_t_says(E1, ['is the repository'], S1), tre_t_git(Repo, 'status --porcelain', G1) ), Vs1),
    check('the repository itself is refused, and it stays as it is', Vs1, [transform-false-yes-''-'', autonomous-false-yes-''-'', loop-false-yes-''-'']),
    tre_t_repo(Root, 'own repo', ['a.txt'-'one\n', 'test/run.sh'-'exit 0\n'], Other),
    findall(N2-P2-S2-Ws2, ( member(N2-First, [transform-'report.json', counterexample-'report.json', knowledge-'report.json', autonomous-'summary.json', loop-'summary.json']),
                            tre_t_path([Root, '/own-', N2], O2), forall(member(F2-T2, Mine), tre_t_write(O2, F2, T2)),
                            tre_t_engine(N2, Other, Root, O2, P2, E2, _), tre_t_says(E2, [First], S2),
                            findall(F3, ( member(F3-T3, Mine), tre_t_path([O2, '/', F3], Path3), \+ tre_t_holds(Path3, T3, as_wanted) ), Ws2) ), Vs2),
    check('a directory with a report of somebody else is refused, and his files stay', Vs2,
          [transform-false-yes-[], counterexample-false-yes-[], knowledge-false-yes-[], autonomous-false-yes-[], loop-false-yes-[]]),
    tre_t_engine_goal(counterexample, Other, Root, Other, R3, workflow_counterexample_run(json(Spec3), Options3, R3)),
    Repair3 = json([id-'R1', invariant-'I1', repo-Other, operations-[json([kind-replace_range, file-'a.txt', start_line-1, end_line-1, replacement-two])], test_cmd-true]),
    tre_t_report(workflow_counterexample_run(json([repairs-[Repair3]|Spec3]), Options3, R3), R3, P3, Q3),
    tre_t_get(Q3, [error], E3), tre_t_says(E3, ['is the repository'], S3), tre_t_git(Other, 'status --porcelain', G3),
    check('the repository of a repair is refused too', [P3, S3, G3], [false, yes, '']),
    tre_t_write(Root, 'own-spec/counterexample.json', '{"runner": "mine"}\n'), tre_t_path([Root, '/own-spec'], O4),
    tre_t_engine(counterexample, Other, Root, O4, P4, E4, _), tre_t_says(E4, ['counterexample.json'], S4),
    tre_t_path([O4, '/counterexample.json'], F4), tre_t_holds(F4, '{"runner": "mine"}\n', H4),
    check('nor does a counterexample take the place of a spec with the name of its artifact', [P4, S4, H4], [false, yes, as_wanted]),
    tre_t_path([Root, '/own-again'], O5),
    findall(N5-P5, ( member(N5, [transform, counterexample, knowledge, transform]), tre_t_engine(N5, Other, Root, O5, P5, _, _) ), Vs5),
    check('a directory where one of these engines ran is used again', Vs5, [transform-true, counterexample-true, knowledge-true, transform-true]),
    %% a full disk leaves the report empty beside what was written before it, or cut
    findall(N7-Size7-P7, ( member(N7, [transform, counterexample, knowledge]), member(Size7, [0, 200]), tre_t_path([Root, '/own-full-', N7, '-', Size7], O7),
                           tre_t_engine(N7, Other, Root, O7, _, _, _), tre_t_path([O7, '/report.json'], F7), read_file_to_codes(F7, Cs7), length(Left7, Size7), append(Left7, _, Cs7),
                           write_file_from_codes(F7, Left7), tre_t_engine(N7, Other, Root, O7, P7, _, _) ), Vs7),
    check('so is one where a full disk took its report, or the end of it', Vs7,
          [transform-0-true, transform-200-true, counterexample-0-true, counterexample-200-true, knowledge-0-true, knowledge-200-true]),
    %% a directory stands where the report goes
    findall(N6-P6-S6, ( member(N6, [counterexample, knowledge]), tre_t_path([Root, '/own-taken-', N6], O6), tre_t_path([O6, '/report.json'], T6), tre_t_mkdir(T6),
                        tre_t_engine(N6, Other, Root, O6, P6, E6, _), tre_t_says(E6, ['the report cannot be written'], S6) ), Vs6),
    check('a report that cannot be written is the reason that is given', Vs6, [counterexample-false-yes, knowledge-false-yes]).

%% ---- the work copy of a dry run --------------------------------------------------

tre_s_work_copy(Root) :-
    section('a dry run removes nothing below its output directory'),
    Files = ['a.txt'-'one\ntwo\n'], Ops = operations-[json([kind-replace_range, file-'a.txt', start_line-1, end_line-1, replacement-new])],
    tre_t_repo(Root, 'copy-of', Files, Repo),
    tre_t_path([Root, '/copy-out'], O1), tre_t_path([O1, '/work/repo'], Copy),
    tre_t_transform([repo-Repo, Ops], O1, P1, _),
    tre_t_git(Copy, '-c user.name=tester -c user.email=tester@localhost commit -q -am ''my own work on the copy''', _),
    tre_t_transform([repo-Repo, Ops], O1, P2, Q2),
    tre_t_git(Copy, 'log -1 --format=%s', L2), tre_t_get(Q2, [work_repo], W2),
    tre_t_path([W2, '/a.txt'], F2), tre_t_holds(F2, 'new\ntwo\n', S2),
    check('a second run with the same directory has a copy of its own, and the work of the user in the first one stays',
          [P1, P2, L2, S2], [true, true, 'my own work on the copy', as_wanted]),
    tre_t_path([Root, '/copy-two'], O3), tre_t_repo(O3, 'work/repo', Files, R3),
    tre_t_transform([repo-R3, Ops], O3, P3, _),
    tre_t_path([R3, '/a.txt'], F3), tre_t_holds(F3, 'one\ntwo\n', S3),
    check('a repository that stands where the copy of the run would be stays', [P3, S3], [true, as_wanted]),
    tre_t_write(Root, 'copy-three/work/repo/thesis.txt', 'my own text\n'),
    tre_t_path([Root, '/copy-three'], O4),
    tre_t_transform([repo-Repo, Ops], O4, P4, _),
    tre_t_path([O4, '/work/repo/thesis.txt'], F4), tre_t_holds(F4, 'my own text\n', S4),
    check('a directory of the user that has that name stays', [P4, S4], [true, as_wanted]).

%% ---- the texts of a spec and the names of the files -------------------------------------

tre_s_spec_texts(Root) :-
    section('the revision, the test command, the directory and the names of files as they come'),
    tre_t_repo(Root, texts, ['a.txt'-'one\n'], Repo),
    %% a file system that takes no such name has the file b.txt alone
    format(atom(Odd), 'cd ''~w'' && echo x > b.txt && { echo x > "$(printf "caf\\351.txt")" || :; } && git add -A && git -c user.name=tester -c user.email=tester@localhost commit -q -m odd && git branch other HEAD~~1 && git branch same', [Repo]),
    shell(Odd, _, 0), tre_t_git(Repo, 'rev-parse HEAD', Head), sub_atom(Head, 0, 7, _, Short), sub_atom(Head, 0, 1, _, First),
    Ops = operations-[json([kind-replace_range, file-'a.txt', start_line-1, end_line-1, replacement-two])],
    tre_t_path([Root, '/texts-out'], O1),
    findall(P1, ( member(R1, [Head, Short, 'HEAD', same, other, First]), tre_t_transform([repo-Repo, revision-R1, Ops], O1, P1, _) ), Ps1),
    check('a commit by the names that git knows; another one and a single character are not it', Ps1, [true, true, true, true, false, false]),
    tre_t_transform([repo-Repo, test_cmd-'  ', Ops], O1, P2, Q2), tre_t_get(Q2, [test, status], T2), tre_t_get(Q2, [test_pass], V2),
    check('a test command of blanks is none: nothing was tested', [P2, T2, V2], [true, not_configured, @(null)]),
    findall(U3, ( member(F3, ['repo_ir.json', 'report.json']), tre_t_path([O1, '/', F3], Fi3), tre_t_utf8(Fi3, U3) ), Us3),
    check('a tracked file whose name is no UTF-8 leaves the reports UTF-8', Us3, [yes, yes]),
    tre_t_path([Repo, '/a.txt/below'], O4), tre_t_transform([repo-Repo, Ops], O4, P4, Q4), tre_t_get(Q4, [error], E4), tre_t_says(E4, ['output directory'], S4),
    check('an output directory that cannot be made is the reason that is given', P4-S4, false-yes),
    tre_t_report(workflow_repo_transform_run(json([repo-Repo, test_cmd-'sleep 5', Ops]), [out(O1), test_timeout(300)], R5), R5, P5, Q5), tre_t_get(Q5, [test, exit], X5),
    check('the time that the caller gives the test command', P5-X5, false-124),
    wp_closed_cmd('cat', Closed6), format(atom(Typed6), 'printf "typed by the user" | ( ~w )', [Closed6]), shell(Typed6, T6, X6),
    check('a command of a spec that reads its input has none, and does not wait for the user of the tool', T6-X6, ''-0).

%% ---- random files ------------------------------------------------------------------

%% A generator of its own, from a fixed seed: each machine has the same files.
tre_g_next(N, K) :-
    nb_getval('$tre_seed', S0), S is (S0 * 1103515245 + 12345) mod 2147483648,
    nb_setval('$tre_seed', S), K is (S >> 16) mod N.
tre_g_pick(Xs, X) :- length(Xs, N), tre_g_next(N, K), nth0(K, Xs, X).

%% A piece is Kind-Text. What begins a comment or ends a clause stands in
%% texts, characters and comments too.
tre_g_piece(Kind-Text) :-
    tre_g_next(10, K),
    (   K < 5
    ->  tre_g_pick([p/1-'p(X)', p/1-'p([a|X])', p/1-'p(0''.)', p/1-'p( "a. b" )', q/1-'q(X)', q/1-'q(''/* q. '')',
                    'r.s'/2-'''r.s''(X, ''it''''s'')', 'r.s'/2-'''r.s''(X,\n   Y)', '\xFC\n\xEF\'/1-'\xFC\n\xEF\(X)'], Kind0-Head),
        tre_g_pick(['.', '.', '.', ' :- true.', ' :-\n\ttrue,\n\t!.', ' :- X = ''a. b'',\n    nl.', ' /* no. end. */ :- true.',
                    ' :- X == 0''\\n, ( a\n  ; b ).', ' :- X = "% no. end",  % p(0).\n  nl.', ' :- X = f(0''''''), \\+ q(X).', '\n  .',
                    ' :- X = [0''/, 0''*], Y = `a. b`, Y = X.', ' :- X = 1.5, Y is X * 2.'], Body),
        Kind = def(Kind0), atom_concat(Head, Body, Text)
    ;   K =:= 5 -> tre_g_pick(['g --> [a], { true }.', 'g -->\n    "x. y".', 'g, [b] --> [a].'], Text), Kind = def(g/2)
    ;   K =:= 6 -> tre_g_pick([':- dynamic p/1.', ':- dynamic\n   q/1.', '?- true.', ':- op(700, xfx, ===>).'], Text), Kind = def((:-)/1)
    ;   K =:= 7 -> tre_g_pick(['% p(1). q', '%', '%% 0'' " /* q(2).'], Text), Kind = line
    ;   tre_g_pick(['/* p(2). */', '/* one /* two. */', '/* q(1).\n   two lines. */', '/* as it was:\nq(3). % */', '/*\n\n*/'], Text), Kind = note
    ).

%% g(Mark, End, Text, Rows): the text with \n alone, and for each piece
%% r(Kind, Line, EndLine). Pieces can share a line.
tre_g_file(g(Mark, End, Text, Rows)) :-
    tre_g_next(9, N0), N is N0 + 3, tre_g_pieces(N, 1, Parts, Rows), atomic_list_concat(Parts, Text0),
    tre_g_pick(['', '', '', '', '', '', '\xFEFF\'], Mark), tre_g_pick(['\n', '\n', '\n', '\n', '\r\n'], End),
    tre_g_next(4, Cut),
    ( Cut =:= 0, atom_concat(Text1, '\n', Text0) -> Text = Text1 ; Text = Text0 ).

tre_g_pieces(0, _, [], []) :- !.
tre_g_pieces(N, L, [Text, Gap|Parts], [r(Kind, L, E)|Rows]) :-
    tre_g_piece(Kind-Text),
    ( ( Kind == line ; N =:= 1 ) -> Gap = '\n' ; tre_g_pick(['\n', '\n', '\n\n', ' ', '\t'], Gap) ),
    tre_g_newlines(Text, N1), E is L + N1, tre_g_newlines(Gap, N2), L1 is E + N2,
    M is N - 1, tre_g_pieces(M, L1, Parts, Rows).
tre_g_newlines(T, N) :- atomic_list_concat(Ps, '\n', T), length(Ps, N1), N is N1 - 1.

%% The file as it is written.
tre_g_text(g(Mark, End, Text, _), Written) :-
    atomic_list_concat(Ls, '\n', Text), atomic_list_concat(Ls, End, T1), atom_concat(Mark, T1, Written).

%% What replace_predicate has to make of it: the new file; or `refused', where
%% another clause, a directive or a part of a comment stands on the lines.
tre_g_wanted(g(Mark, End, Text, Rows), Pred, New, Wanted) :-
    findall(L, member(r(def(Pred), L, _), Rows), Ls), min_list(Ls, S),
    findall(E, member(r(def(Pred), _, E), Rows), Es), max_list(Es, T),
    (   member(r(Kind, L1, E1), Rows), L1 =< T, E1 >= S,
        ( Kind = def(Other) -> Other \== Pred ; ( L1 < S ; E1 > T ) )
    ->  Wanted = refused
    ;   atomic_list_concat(Lines, '\n', Text), K is S - 1, length(Before, K), append(Before, Rest, Lines),
        M is T - S + 1, length(Gone, M), append(Gone, After, Rest),
        append(Before, [New|After], Lines1), atomic_list_concat(Lines1, '\n', Text1),
        tre_g_text(g(Mark, End, Text1, []), Wanted)
    ).

tre_s_random(Root) :-
    section('three hundred random files: the lines of each clause, and a predicate replaced'),
    nb_setval('$tre_seed', 20270101),
    findall(G, ( between(1, 300, _), tre_g_file(G) ), Gs),
    findall(T1-Found, ( member(G1, Gs), tre_g_text(G1, T1), G1 = g(_, _, _, Rows1),
                        findall(r(def(N1/A1), L1, E1), member(r(def(N1/A1), L1, E1), Rows1), Want1),
                        ( catch(repository_intel_text_definitions(T1, Ds1), X1, ( Found = X1 )) -> true ; Found = failed ),
                        ( nonvar(Found) -> true
                        ; findall(r(def(N2/A2), L2, E2), member(def(N2, A2, _, L2, E2), Ds1), Found), Found \== Want1 ) ), Wrong1),
    ( Wrong1 = [First1|_] -> Said1 = First1 ; Said1 = none ),
    check('each clause and each directive has its first and its last line; a file where it has another', Said1, none),
    findall(c(F3, T3, Op3, W3),
            ( nth1(I3, Gs, G3), I3 =< 150, G3 = g(_, _, _, Rows3),
              findall(P, ( member(r(def(P), _, _), Rows3), P \== (:-)/1 ), Ps0), Ps0 \== [], sort(Ps0, Ps3),
              I4 is I3 mod 7, length(Ps3, NPs), K3 is I4 mod NPs, nth0(K3, Ps3, N3/A3),
              length(As3, A3), findall(new, member(_, As3), News3), H3 =.. [N3|News3], format(atom(New3), '~q.', [H3]),
              tre_g_text(G3, T3), tre_g_wanted(G3, N3/A3, New3, W3), format(atom(F3), 'src/g~d.pl', [I3]),
              Op3 = json([kind-replace_predicate, file-F3, name-N3, arity-A3, replacement-New3]) ), Cs),
    findall(F4-T4, member(c(F4, T4, _, _), Cs), Files), tre_t_repo(Root, random, Files, Repo),
    findall(Op5, member(c(_, _, Op5, _), Cs), Ops), tre_t_path([Root, '/random-out'], Out),
    tre_t_transform([repo-Repo, operations-Ops], Out, _, Q), tre_t_rows(Q, Rows), tre_t_get(Q, [work_repo], Work),
    findall(F6-Got6, ( nth1(I6, Cs, c(F6, T6, _, W6)), ( nth1(I6, Rows, Row6) -> true ; Row6 = json([]) ),
                       tre_t_get(Row6, [pass], P6), tre_t_path([Work, '/', F6], Path6),
                       ( W6 == refused -> Want6 = @(false)-as_wanted, tre_t_holds(Path6, T6, S6) ; Want6 = @(true)-as_wanted, tre_t_holds(Path6, W6, S6) ),
                       Got6 = P6-S6, Got6 \== Want6 ), Wrong6),
    ( Wrong6 = [First6|_] -> Said6 = First6 ; Said6 = none ),
    check('the new clause stands on the lines of the predicate alone, or the change is refused; a file where it is not so', Said6, none),
    findall(x, member(c(_, _, _, refused), Cs), Rs), length(Rs, NR), length(Cs, NC), NP is NC - NR,
    ( NR >= 30, NP >= 30 -> Both = yes ; Both = NR/NP ),
    check('there are thirty of each kind or more', Both, yes).

%% ---- the switches and the numbers ------------------------------------------------------

%% tre_t_told(+Repo, +Out, +Fields, -Told, -Error): what the autonomous runner
%% tells its loop, a stub: Rounds-Jobs-Commit, or `not_started'.
tre_t_told(Repo, Out, Fields, Told, E) :-
    nb_setval('$tre_told', not_started),
    Stub = (pick_rounds(_, Os, N, []) :- !, memberchk(jobs(J), Os), memberchk(commit(C), Os), nb_setval('$tre_told', N-J-C)),
    setup_call_cleanup(asserta(Stub),
        tre_t_report(workflow_autonomous_run(json([repo-Repo|Fields]), [out(Out)], R), R, _, Q),
        retract(Stub)),
    nb_getval('$tre_told', Told), tre_t_get(Q, [error], E).

%% `named' where the text has the name of the field in quotes.
tre_t_named(E, Field, Said) :- format(atom(F), '"~w"', [Field]), tre_t_says(E, [F], S), ( S == yes -> Said = named ; Said = S ).

tre_s_switches(Root) :-
    section('a switch is true or false, a number is a whole one: another value is refused by its name'),
    tre_t_repo(Root, switch, ['a.txt'-'one\n', 'test/run.sh'-'exit 0\n'], Repo),
    tre_t_path([Repo, '/a.txt'], A), tre_t_path([Root, '/switch-out'], O),
    Ops = operations-[json([kind-replace_range, file-'a.txt', start_line-1, end_line-1, replacement-two])],
    findall(P1-S1, ( member(V1, [1, never, 'False', '']), tre_t_transform([repo-Repo, dry_run-V1, Ops], O, P1, Q1),
                     tre_t_get(Q1, [error], E1), tre_t_named(E1, dry_run, S1) ), Ss1),
    check('dry_run that is neither', Ss1, [false-named, false-named, false-named, false-named]),
    findall(P2, ( member(V2, [on, yes, @(null)]), tre_t_transform([repo-Repo, dry_run-V2, Ops], O, P2, _) ), Ps2),
    tre_t_holds(A, 'one\n', H2),
    tre_t_transform([repo-Repo, dry_run-off, Ops], O, P3, _), tre_t_holds(A, 'two\n', H3),
    tre_t_git(Repo, 'checkout -q -- .', _),
    check('on, yes and null are a dry run, and off is none', [Ps2, H2, P3, H3], [[true, true, true], as_wanted, true, as_wanted]),
    Exp = experiments-[json([name-four, command-'grep -q four "$BUGYGUARD_CLAIM_FILE"'])],
    assertz(reason_live_stub('KNOWLEDGE REQUEST K-', knowledge, '{"candidates":[{"claim":"four"}]}')),
    findall(C4-S4, ( member(V4, [0, never, '']),
                     tre_t_report(workflow_knowledge_run(json([request-json([id-'K-20', kind-fact, question-q]), ask-V4, Exp]), [out(O)], R4), R4, _, Q4),
                     tre_t_gets(Q4, [model_calls, error], [C4, E4]), tre_t_named(E4, ask, S4) ), Ss4),
    check('ask that is neither asks no model', Ss4, [0-named, 0-named, 0-named]),
    tre_t_report(workflow_knowledge_run(json([request-json([id-'K-21', kind-fact, question-q]), ask-yes, Exp]), [out(O)], R5), R5, P5, Q5),
    tre_t_gets(Q5, [model_calls, verified_count], V5),
    check('ask yes asks it', P5-V5, true-[1, 1]),
    findall(T6-S6, ( member(F6-V6, [rounds-0, rounds-'3', jobs-0, review_secs-(-1), commit-never]),
                     tre_t_told(Repo, O, [F6-V6], T6, E6), tre_t_named(E6, F6, S6) ), Ss6), sort(Ss6, Us6),
    check('the loop is not started with rounds 0, a number that is a text, or another commit', Us6, [not_started-named]),
    tre_t_told(Repo, O, [rounds- @(null), commit-yes, jobs-3], T7, _), tre_t_told(Repo, O, [rounds-3, commit-off], T8, _),
    check('what a right spec tells it', [T7, T8], [2-3-true, 3-2-false]),
    tre_t_path([Root, '/it''s'], O9), tre_t_told(Repo, O9, [], T9, E9), tre_t_says(E9, ['quote'], S9),
    check('a path that the commands of the loop cannot hold', T9-S9, not_started-yes).

%% ---- a counterexample ---------------------------------------------------------

%% Said: pass, the minimal input, the error.
tre_t_reduce(Root, Name, Runner, Input, Symptom, [Pass, Min, E]) :-
    tre_t_path([Root, '/programs'], Cwd), tre_t_path([Root, '/', Name], Out),
    tre_t_report(workflow_counterexample_run(json([runner-Runner, cwd-Cwd, input-Input,
                     invariants-[json([id-'I1', statement-s, symptom-Symptom])]]), [out(Out)], R), R, Pass, Q),
    tre_t_get(Q, [counterexample, minimal_input], Min), tre_t_get(Q, [error], E).

tre_s_reduction(Root) :-
    section('the reduction of a counterexample keeps the same failure'),
    tre_t_path([Root, '/programs'], Dir),
    tre_t_write(Dir, 'bank.sh',
        'name=\ntotal=0\nwhile read -r op who n; do\n  if [ "$op" = open ]; then name=$who; continue; fi\n  [ "$name" = "$who" ] || { echo "no account $who"; exit 1; }\n  if [ "$op" = put ]; then total=$((total + n)); else total=$((total - n)); fi\n  [ $total -ge 0 ] || { echo "negative balance $total"; exit 1; }\ndone < "$BUGYGUARD_INPUT_FILE"\n'),
    tre_t_write(Dir, 'long.sh',
        'grep -qx bad "$BUGYGUARD_INPUT_FILE" || exit 0\necho "bad token accepted"\ni=0\nwhile [ $i -lt 30 ]; do echo "  trace line $i of the program, which is long"; i=$((i+1)); done\nexit 1\n'),
    In = ['open a', 'put a 5', 'take a 9'],
    tre_t_reduce(Root, 'ce-1', 'sh bank.sh', In, 'negative balance', S1),
    check('an input with another failure is not the minimal one', S1, [true, ['open a', 'take a 9'], '']),
    tre_t_reduce(Root, 'ce-2', 'true && sh bank.sh', In, 'negative balance', S2),
    check('each command of the runner sees the input file', S2, [true, ['open a', 'take a 9'], '']),
    tre_t_reduce(Root, 'ce-3', 'sh long.sh', [ok, bad], 'bad token accepted', S3),
    check('a symptom at the head of a long log is found', S3, [true, [bad], '']),
    tre_t_reduce(Root, 'ce-4', 'sh no-such-file.sh', [ok, bad], 'bad token accepted', [P4, Min4, E4]),
    ( E4 == '' -> Why4 = no_reason ; Why4 = says_why ),
    check('a runner that is not there gives no minimal input', [P4, Min4, Why4], [false, missing, says_why]),
    findall(L5, ( between(1, 23, I5), format(atom(L5), 'line ~d', [I5]) ), Ls5), append(Ls5, [bad], In5),
    tre_t_reduce(Root, 'ce-5', 'sh long.sh', In5, 'bad token accepted', S5),
    tre_t_path([Root, '/ce-5'], O5), tre_t_json(O5, 'report.json', J5), tre_t_get(J5, [trials], N5),
    ( integer(N5), N5 =< 72 -> Runs5 = few ; Runs5 = N5 ),
    check('twenty-four lines are reduced to one with three runs for each line at most', S5-Runs5, [true, [bad], '']-few).

tre_s_repairs(Root) :-
    section('a repair of a counterexample passes by a test, and the one that is selected stands'),
    tre_t_path([Root, '/programs'], Cwd),
    tre_t_write(Cwd, 'checker.sh', 'grep -qx bad "$BUGYGUARD_INPUT_FILE" && { echo "bad token accepted"; exit 1; }\nexit 0\n'),
    tre_t_repo(Root, repairs, ['src/core.txt'-'first\nbad\nlast\n'], Repo),
    tre_t_path([Repo, '/src/core.txt'], Core),
    Base = [runner-'sh checker.sh', cwd-Cwd, input-[ok, bad],
            invariants-[json([id-'I1', statement-'bad is refused', symptom-'bad token accepted'])]],
    Lines = [file-'src/core.txt', start_line-2, end_line-2],
    tre_t_path([Root, '/repairs-1'], O1),
    tre_t_report(workflow_counterexample_run(json([repairs-[json([id-'R1', invariant-'I1', repo-Repo,
                     operations-[json([kind-replace_range, replacement-'still bad'|Lines])]])]|Base]), [out(O1)], R1), R1, P1, Q1),
    tre_t_get(Q1, [repairs, candidates], Rows1), ( is_list(Rows1) -> true ; Rows1 = none ),
    findall(RP1, ( is_list(Rows1), member(Row1, Rows1), tre_t_get(Row1, [pass], RP1) ), RPs1),
    check('a repair with no test_cmd and no regression_cmds does not pass', P1-RPs1, false-[@(false)]),
    tre_t_path([Root, '/repairs-2'], O2),
    tre_t_report(workflow_counterexample_run(json([repairs-[json([id-'R2', invariant-'I1', repo-Repo, dry_run- @(false),
                     replacement_candidates-[good, worse], test_cmd-'grep -qx good src/core.txt'|Lines])]|Base]), [out(O2)], R2), R2, P2, Q2),
    tre_t_get(Q2, [repairs, candidates], Rows2),
    findall(Sel2, ( is_list(Rows2), member(Row2, Rows2), tre_t_get(Row2, [selected_candidate], Sel2) ), Sels2),
    tre_t_holds(Core, 'first\ngood\nlast\n', S2), tre_t_git(Repo, 'status --porcelain', St2),
    check('of two candidates the repository holds the one that passed, with dry_run false',
          [P2, Sels2, S2, St2], [true, [good], as_wanted, ' M src/core.txt']).

%% The rows of the repairs, the named fields of each.
tre_t_repairs(Q, Keys, Rows) :-
    tre_t_get(Q, [repairs, candidates], Rows0),
    findall(Vs, ( is_list(Rows0), member(R, Rows0), tre_t_gets(R, Keys, Vs) ), Rows).

tre_s_more_repairs(Root) :-
    section('repairs: each command that is given is run, and two of them stand together or not at all'),
    tre_t_path([Root, '/programs'], Cwd),
    tre_t_repo(Root, 'repairs-b', ['a.txt'-'bad\n', 'b.txt'-'bad\n', 'c.txt'-'x\n'], Repo),
    Runs = [runner-'grep -qx bad "$BUGYGUARD_INPUT_FILE" && { echo "bad token accepted"; exit 1; }; exit 0', cwd-Cwd, input-[ok, bad],
            invariants-[json([id-'I1', statement-s, symptom-'bad token accepted'])]],
    Write = [X, F, T]>>( X = json([kind-replace_range, file-F, start_line-1, end_line-1, replacement-T]) ),
    call(Write, OpA, 'a.txt', good), call(Write, OpB, 'b.txt', good), call(Write, OpC, 'c.txt', y), call(Write, OpA2, 'a.txt', better),
    One = [invariant-'I1', repo-Repo, test_cmd-true],
    tre_t_path([Root, '/repairs-3'], O1),
    tre_t_report(workflow_counterexample_run(json([repairs-[json([operations-[OpA], regression_cmds-false|One]),
                                                            json([operations-[OpA], replacement_candidates-[good], file-'a.txt', start_line-1, end_line-1|One]),
                                                            json([operations-[OpA], dry_run-never|One]),
                                                            json([operations-[OpA], regression_cmds-['grep -qx good a.txt']|One])]|Runs]), [out(O1)], R1), R1, _, Q1),
    tre_t_repairs(Q1, [pass, error], Rows1),
    findall(P1-S1, ( nth1(I1, Rows1, [P1, E1]), ( nth1(I1, [regression_cmds, replacement_candidates, dry_run], Part) -> tre_t_says(E1, [Part], S1) ; S1 = E1 ) ), Ss1),
    check('commands that are no list, two kinds of change and a switch of another value are refused; a right one passes',
          Ss1, [@(false)-yes, @(false)-yes, @(false)-yes, @(true)-'']),
    Real = [invariant-'I1', repo-Repo, dry_run- @(false)],
    tre_t_path([Root, '/repairs-4'], O2),
    tre_t_report(workflow_counterexample_run(json([repairs-[json([operations-[OpA], test_cmd-'grep -qx good a.txt && grep -qx x c.txt'|Real]),
                                                            json([operations-[OpB], test_cmd-'grep -qx good b.txt'|Real]),
                                                            json([operations-[OpC], test_cmd-'grep -qx y c.txt'|Real]),
                                                            json([operations-[OpA2], test_cmd-true|Real])]|Runs]), [out(O2)], R2), R2, P2, Q2),
    tre_t_repairs(Q2, [pass, applied], Rows2), tre_t_repairs(Q2, [error], Es2), last(Es2, [E2]), tre_t_says(E2, ['the repairs before it'], S2),
    findall(H, ( member(F-T, ['a.txt'-'good\n', 'b.txt'-'good\n', 'c.txt'-'x\n']), tre_t_path([Repo, '/', F], Fi), tre_t_holds(Fi, T, H) ), Hs),
    check('two repairs of one invariant are both applied; one that breaks the test of the first is taken back, and one of the same file is refused',
          [P2, Rows2, S2, Hs], [true, [[@(true), @(true)], [@(true), @(true)], [@(false), @(false)], [@(false), @(false)]], yes, [as_wanted, as_wanted, as_wanted]]),
    tre_t_path([Root, '/repairs-5'], O3), tre_t_path([O3, '/report.json'], RF3),
    select(runner-_, Runs, Rest), select(input-_, Runs, NoInput),
    tre_t_report(workflow_counterexample_run(json([runner-'printf "caf\\351\\000 bad token accepted"; exit 1'|Rest]), [out(O3)], R3), R3, P3, Q3),
    tre_t_get(Q3, [counterexample, initial_log], L3), tre_t_says(L3, ['bad token accepted'], S3), tre_t_utf8(RF3, U3),
    check('a log with a byte that is no UTF-8 and with a NUL stands whole in a report that is UTF-8', [P3, S3, U3], [true, yes, yes]),
    tre_t_path([Root, '/repairs-6'], O4),
    tre_t_report(workflow_counterexample_run(json([input-[ok, @(null), bad]|NoInput]), [out(O4)], R4), R4, P4, Q4),
    tre_t_get(Q4, [error], E4), tre_t_says(E4, ['element of the input'], S4),
    check('an input with an element that is no text', P4-S4, false-yes),
    tre_t_path([Root, '/repairs-7'], O5), tre_t_path([Repo, '/c.txt'], FiC),
    tre_t_git(Repo, 'commit -q -am repaired', _),
    tre_t_report(workflow_counterexample_run(json([repairs-[json([invariant-'I1', repo-Repo, dry_run- @(false), file-'c.txt', start_line-1, end_line-1,
                                                                   replacement_candidates-[@(null)], regression_cmds-[true]])]|Runs]), [out(O5)], R5), R5, P5, _),
    tre_t_holds(FiC, 'x\n', S5),
    check('a candidate that is no text is not written into the repository', P5-S5, false-as_wanted).

%% ---- the knowledge loop ---------------------------------------------------------

tre_t_claims(Q, Key, Cs) :-
    tre_t_get(Q, [Key], Rows), findall(C, ( is_list(Rows), member(R, Rows), tre_t_get(R, [claim], C) ), Cs).

tre_s_reply(Root) :-
    section('a reply of the model gives claims, and nothing of it is run or names a file'),
    tre_t_path([Root, '/reply'], Dir), tre_t_path([Dir, '/out'], Out), tre_t_mkdir(Dir),
    format(atom(Reply), '{"candidates":[{"id":"../../escaped","claim":"two plus two is five","provenance":"doc","experiments":[{"name":"own","command":"echo ran > \\"~w/made\\"","expect_exit":0}]},{"id":"H2","claim":"two plus two is four"}]}', [Dir]),
    assertz(reason_live_stub('KNOWLEDGE REQUEST K-1', knowledge, Reply)),
    Exp = json([name-'contains four', command-'grep -q four "$BUGYGUARD_CLAIM_FILE"', expect_exit-0]),
    tre_t_report(workflow_knowledge_run(json([request-json([id-'K-1', kind-fact, question-'Which sum is true?']),
                     ask- @(true), experiments-[Exp]]), [out(Out)], R), R, _, Q),
    tre_t_claims(Q, verified_facts, V), tre_t_claims(Q, rejected_hypotheses, J),
    check('the experiment of the caller decides, not one of the reply',
          V-J, ['two plus two is four']-['two plus two is five']),
    tre_t_names(Dir, Names),
    check('the command of the reply is not run, and its id is no file name', Names, [out]),
    findall(Pr, ( member(K, [verified_facts, rejected_hypotheses]), tre_t_get(Q, [K], Rs), is_list(Rs), member(R1, Rs),
                  tre_t_get(R1, [provenance], Pr) ), Prs0), sort(Prs0, Prs),
    check('a claim of the reply has the provenance model, whatever the reply says', Prs, [model]),
    format(atom(Fenced), 'Here it is:\n```json\n~w\n```\n', ['{"candidates":[{"claim":"two plus two is four"}]}']),
    assertz(reason_live_stub('KNOWLEDGE REQUEST K-2', knowledge, Fenced)),
    tre_t_path([Root, '/fenced'], Out2),
    tre_t_report(workflow_knowledge_run(json([request-json([id-'K-2', kind-fact, question-'Which sum is true?']),
                     ask- @(true), experiments-[Exp]]), [out(Out2)], R2), R2, P2, Q2),
    tre_t_claims(Q2, verified_facts, V2),
    check('a reply in a code fence is read', P2-V2, true-['two plus two is four']).

tre_t_state(Root, Ver, Content, Vs) :-
    tre_t_write(Root, 'state.txt', Content),
    format(atom(Cmd), 'grep -q ready ''~w/state.txt''', [Root]),
    tre_t_path([Root, '/ledger'], Out),
    tre_t_report(workflow_knowledge_run(json([request-json([id-'K-5', kind-fact, question-'Is it ready?']),
                     candidates-[json([id-'H1', claim-'the service is ready', provenance-doc, source-'state.txt', source_version-Ver,
                                       experiments-[json([name-ready, command-Cmd, expect_exit-0])]])]]), [out(Out)], R), R, _, Q),
    tre_t_gets(Q, [verified_count, rejected_count, ledger_appended], Vs).

tre_s_ledger(Root) :-
    section('the ledger ends with the last verdict of a claim'),
    tre_t_state(Root, '1', 'ready\n', A1), tre_t_state(Root, '2', 'down\n', A2), tre_t_state(Root, '3', 'ready\n', A3),
    check('a claim that changes its status is written each time', [A1, A2, A3], [[1, 0, 1], [0, 1, 1], [1, 0, 1]]),
    tre_t_state(Root, '3', 'ready\n', A4),
    check('the same verdict at the same version is no second row', A4, [1, 0, 0]),
    tre_t_path([Root, '/ledger/knowledge.jsonl'], File),
    ( read_file_to_codes(File, Cs) -> atom_codes(Text, Cs) ; Text = '' ),
    atomic_list_concat(Ls, '\n', Text),
    findall(Ver-St, ( member(L, Ls), L \== '', json_parse(L, J), tre_t_gets(J, [source_version, status], [Ver, St]) ), Rows),
    check('the rows of the ledger', Rows, ['1'-verified, '2'-rejected, '3'-verified]),
    tre_t_path([Root, '/untested'], Out2),
    Many = 'echo ready; i=0; while [ $i -lt 30 ]; do echo "line $i of a long output of the program"; i=$((i+1)); done',
    findall(json([id-Id, claim-Cl, experiments-[json([name-t, command-Cmd|More])]]),
            member(t(Id, Cl, Cmd, More), [t('H1', 'it says ready first', Many, [expect_contains-ready]),
                                          t('H2', 'a comment ends the command', 'true # a note', []),
                                          t('H3', 'nobody can tell', 'no-such-program-here', [])]), Claims),
    tre_t_report(workflow_knowledge_run(json([request-json([id-'K-6', kind-fact, question-q]), candidates-Claims]), [out(Out2)], R2), R2, P2, Q2),
    tre_t_claims(Q2, verified_facts, V2), tre_t_claims(Q2, rejected_hypotheses, J2), tre_t_gets(Q2, [untested_count, ledger_appended], N2),
    ( memberchk('it says ready first', V2) -> First = found ; First = not_found ),
    check('an expected text at the head of a long output is found', First, found),
    ( memberchk('a comment ends the command', V2) -> Note = run ; Note = not_run ),
    check('an experiment that ends in a comment is run', Note, run),
    check('a program that is not there rejects no claim: no row is written for it, and the run does not pass',
          [P2, J2, N2], [false, [], [1, 2]]).

tre_t_know(Root, Dir, Id, Fields, Pass, Q) :-
    tre_t_path([Root, '/', Dir], Out),
    tre_t_report(workflow_knowledge_run(json([request-json([id-Id, kind-fact, question-q])|Fields]), [out(Out)], R), R, Pass, Q).

%% The rows of a ledger that read, as Claim-Status, and the number of its lines.
tre_t_ledger(File, N-Rows) :-
    ( exists_file(File), read_file_to_codes(File, Cs) -> atom_codes(Text, Cs) ; Text = '' ),
    atomic_list_concat(Ls0, '\n', Text), findall(L, ( member(L, Ls0), L \== '' ), Ls), length(Ls, N),
    findall(C-S, ( member(L1, Ls), catch(json_parse(L1, J), _, fail), tre_t_gets(J, [claim, status], [C, S]) ), Rows).

tre_s_more_claims(Root) :-
    section('the replies, the experiments and the ledger that are not the plain ones'),
    Four = json([name-four, command-'grep -q four "$BUGYGUARD_CLAIM_FILE"']),
    assertz(reason_live_stub('KNOWLEDGE REQUEST K-31', knowledge, 'As asked [JSON, no code]: {"candidates":[{"claim":"two and two is four"}]}')),
    assertz(reason_live_stub('KNOWLEDGE REQUEST K-32', knowledge, '{"candidates":[{"claim":""},{"claim":"two and two is four"},{"note":"no claim"},"text"]}')),
    findall(P1-V1, ( member(Id1, ['K-31', 'K-32']), tre_t_know(Root, Id1, Id1, [ask- @(true), experiments-[Four]], P1, Q1), tre_t_claims(Q1, verified_facts, V1) ), Ss1),
    check('a reply with a bracket before its object, and one with rows that have no claim',
          Ss1, [true-['two and two is four'], true-['two and two is four']]),
    assertz(reason_live_stub('KNOWLEDGE REQUEST K-36', knowledge, '{"candidates":[{"claim":{"text":"four"}},{"claim":["four"]},{"claim":"it is four"}]}')),
    tre_t_know(Root, 'K-36', 'K-36', [ask- @(true), experiments-[Four]], P6, Q6), tre_t_claims(Q6, verified_facts, V6),
    check('a claim that is an object or a list is no fact', P6-V6, true-['it is four']),
    tre_t_path([Root, '/shared.jsonl'], Ledger),
    tre_t_write(Root, 'shared.jsonl', '{"request_id":"K-33","claim":"old","status":"verified"}'),
    Claim = [Cmd, C]>>( C = json([claim-'it is ready', experiments-[json([name-t, command-Cmd])]]) ),
    call(Claim, true, C1), call(Claim, false, C2),
    forall(member(_, [1, 2, 3]), tre_t_know(Root, 'K-33', 'K-33', [ledger_file-Ledger, candidates-[C1, C2]], _, _)),
    tre_t_ledger(Ledger, L3),
    check('a row after one that ends with no newline, and one row for each of two experiments of a claim, however often they run',
          L3, 3-[old-verified, 'it is ready'-verified, 'it is ready'-rejected]),
    tre_t_know(Root, 'K-34', 'K-34', [candidates-[json([claim-c, experiments-[json([name-t, command-'printf "caf\\351\\000 and the end"', expect_contains-'the end'])]])]], P4, Q4),
    tre_t_get(Q4, [verified_count], N4),
    findall(U4, ( member(F4, ['report.json', 'knowledge.jsonl']), tre_t_path([Root, '/K-34/', F4], Fi4), tre_t_utf8(Fi4, U4) ), Us4),
    ( tre_t_get(Q4, [verified_facts], [Fact4]), tre_t_get(Fact4, [experiments], [Row4]), tre_t_get(Row4, [log_tail], T4) -> tre_t_says(T4, ['and the end'], S4) ; S4 = no_row ),
    check('an output with a byte that is no UTF-8 and with a NUL: the report and the ledger are UTF-8, and its end is there',
          [P4, N4, Us4, S4], [true, 1, [yes, yes], yes]),
    tre_t_know(Root, 'K-35', 'K-35', [candidates-[json([claim-c, experiments-[json([name-t, command-'echo hello', expect_contains-[hello]])]])]], P5, Q5),
    tre_t_get(Q5, [error], E5), tre_t_says(E5, ['expect_contains'], S5),
    check('an expected text that is no text rejects no claim: it is refused', P5-S5, false-yes),
    tre_t_know(Root, 'K-37', 'K-37', [candidates-[json([claim-c, experiments-[json([name-t, command-'  \n\t'])]])]], P7, Q7),
    tre_t_get(Q7, [error], E7), tre_t_says(E7, ['has no command'], S7),
    check('an experiment whose command is blanks verifies nothing: it is refused', P7-S7, false-yes).

%% ---- a report for every run ----------------------------------------------------

tre_s_no_start(Root) :-
    section('a run that cannot begin has a report with the reason'),
    tre_t_repo(Root, begin, ['src/l.txt'-'one\ntwo\n'], Repo),
    tre_t_path([Root, '/nowhere'], Nowhere),
    Ops = operations-[json([kind-delete_range, file-'src/l.txt', start_line-2, end_line-2])],
    tre_t_path([Root, '/begin-out'], Out),
    forall(member(L-Spec-Part, ['another revision'-[repo-Repo, revision-'0000000', Ops]-'revision',
                                'no such repository'-[repo-Nowhere, Ops]-'does not exist',
                                'no operation'-[repo-Repo]-'no operations']),
           ( tre_t_transform(Spec, Out, P, Q), tre_t_get(Q, [error], E), tre_t_says(E, [Part], S),
             tre_t_json(Out, 'report.json', J), tre_t_get(J, [error], E1), ( E1 == E -> W = written ; W = E1 ),
             check(L, [P, S, W], [false, yes, written]) )),
    tre_t_write(Repo, 'untracked.txt', 'x\n'),
    tre_t_transform([repo-Repo, Ops], Out, P2, Q2), tre_t_get(Q2, [error], E2), tre_t_says(E2, ['not committed'], S2),
    check('a repository with a file that no commit has', P2-S2, false-yes),
    tre_t_path([Root, '/begin-know'], KOut),
    tre_t_report(workflow_knowledge_run(json([request-json([id-'K-7', kind-fact, question-q]), sources-[Nowhere],
                     candidates-[json([claim-four, experiments-[json([name-t, command-true])]])]]), [out(KOut)], R3), R3, P3, Q3),
    tre_t_get(Q3, [error], E3), tre_t_says(E3, ['source'], S3),
    tre_t_json(KOut, 'report.json', J3), ( J3 == none -> W3 = none ; W3 = written ),
    check('a source file that is not there', [P3, S3, W3], [false, yes, written]).

%% tre_t_cli(+Program, +Args, +Out, +Name, -Json, -Said): the exit status of a
%% command line, whether it names the directory OUT, and the report NAME there.
tre_t_cli(Program, Args, Out, Name, Json, Exit-Said) :-
    format(atom(All), '-s ~w -- ~w', [Program, Args]),
    cocolog_run(All, Text, Exit), tre_t_says(Text, [Out], Said),
    tre_t_json(Out, Name, Json).

tre_s_command_lines(Root) :-
    section('the command lines: the exit status, the report and where it is'),
    tre_t_path([Root, '/cli-1'], O1),
    format(atom(A1), '--repo ''~w/nowhere'' --out ''~w''', [Root, O1]),
    tre_t_cli('coding/workflow/bugyguard_autonomous.pl', A1, O1, 'summary.json', J1, X1),
    tre_t_get(J1, [error], E1), tre_t_says(E1, ['does not exist'], S1),
    check('the autonomous run over a repository that is not there', X1-S1, 1-yes-yes),
    tre_t_repo(Root, 'cli repo', ['report.md'-'mine\n'], R5), format(atom(A5), '--repo ''~w'' --out ''~w''', [R5, R5]),
    tre_t_cli('coding/workflow/bugyguard_autonomous.pl', A5, 'is the repository', 'summary.json', J5, X5), tre_t_git(R5, 'status --porcelain', G5),
    check('the repository as the output directory: an error, and nothing is written there', [X5, J5, G5], [1-yes, none, '']),
    tre_t_path([Root, '/cli-2'], O2),
    format(atom(T2), '{"runner":"grep -q bad \\"$BUGYGUARD_INPUT_FILE\\" && { echo bad seen; exit 1; }; exit 0","input":["ok","bad"],"invariants":[{"id":"I1","statement":"s","symptom":"bad seen"}],"out":"~w"}', [O2]),
    tre_t_write(Root, 'spec-2.json', T2), format(atom(A2), '--file ''~w/spec-2.json''', [Root]),
    tre_t_cli('coding/workflow/bugyguard_counterexample.pl', A2, O2, 'report.json', J2, X2), tre_t_get(J2, [counterexample, minimal_input], M2),
    check('a counterexample, its directory named by the spec', X2-M2, 0-yes-[bad]),
    tre_t_path([Root, '/cli-3'], O3),
    format(atom(T3), '{"request":{"id":"K-9","kind":"fact","question":"q"},"candidates":[{"id":"H1","claim":"it holds","experiments":[{"name":"t","command":"true"}]}],"out":"~w"}', [O3]),
    tre_t_write(Root, 'spec-3.json', T3), format(atom(A3), '--file ''~w/spec-3.json''', [Root]),
    tre_t_cli('coding/workflow/bugyguard_knowledge.pl', A3, O3, 'report.json', J3, X3), tre_t_get(J3, [verified_count], N3),
    check('a claim with its experiment, its directory named by the spec', X3-N3, 0-yes-1),
    tre_t_path([Root, '/cli-4'], O4),
    format(atom(T4), '{"task":"tre_none","action":"report","checkout":"~w","base":"1111111","spec_commit":"2222222","item":"an_item/3","proposals":[],"work":"~w/w","keep":"~w/k","kind_term":"option_list(x/1, m, p, [])"}', [Root, Root, Root]),
    tre_t_write(Root, 'spec-4.json', T4), format(atom(A4), '--file ''~w/spec-4.json'' --out ''~w''', [Root, O4]),
    tre_t_cli('coding/workflow/bugyguard_repo_loop.pl', A4, O4, 'summary.json', J4, X4), tre_t_get(J4, [error], E4),
    ( memberchk(E4, ['', missing]) -> S4 = no_reason ; S4 = says_why ),
    check('the report of a loop that is not there', X4-S4, 1-yes-says_why).

%% In another working directory: the default directory of a run is below it.
tre_s_no_out(Root) :-
    section('with no output directory each runner makes one, and its result is the same'),
    tre_t_repo(Root, noout, ['src/l.txt'-'one\ntwo\n'], Repo),
    tre_t_path([Root, '/cwd'], Cwd), tre_t_path([Cwd, '/coding'], CodingD), tre_t_mkdir(CodingD),
    working_directory(Here, Here),
    format(atom(Ln), 'ln -s ''~w/coding/endpoint'' ''~w/coding/endpoint''', [Here, Cwd]), shell(Ln, _, 0),
    setup_call_cleanup(working_directory(Old, Cwd), tre_t_three(Repo, Root, Ps), working_directory(_, Old)),
    Ps = [Three, Dirs],
    check('the transformation passes, the claim is verified and the counterexample is found',
          Three, [true, ['one and one is two'], true]),
    tre_t_path([Cwd, '/coding/workflow/runs'], Runs), tre_t_names(Runs, Ns), ( is_list(Ns) -> length(Ns, N) ; N = 0 ),
    findall(D, ( member(D0, Dirs), sub_atom(D0, 0, 1, _, '/'), exists_directory(D0), file_base_name(D0, D), is_list(Ns), memberchk(D, Ns) ), Named0),
    sort(Named0, Named), length(Named, NNamed),
    check('five runs have a directory each, and each report names its own from the root on', N-NNamed, 5-5),
    %% two runs that begin in one second, before either has made a file
    tre_t_path([Root, '/cwd-2'], Cwd2), tre_t_mkdir(Cwd2),
    setup_call_cleanup(working_directory(Old2, Cwd2),
        findall(S2, ( member(Out2, [rtr_out, ce_out, kn_out, aut_out, arl_out_dir]),
                      call(Out2, json([]), [], A2), call(Out2, json([]), [], B2), ( A2 == B2 -> S2 = one(Out2) ; S2 = two ) ), Ss2),
        working_directory(_, Old2)),
    check('two runs of each kind that begin at one time have two directories', Ss2, [two, two, two, two, two]).

%% The three that end well, then the two runs over a repository that cannot begin.
tre_t_three(Repo, Root, [[P1, V2, P3], Dirs]) :-
    tre_t_report(workflow_repo_transform_run(json([repo-Repo, operations-[json([kind-replace_range, file-'src/l.txt', start_line-1, end_line-1, replacement-first])]]), [], R1), R1, P1, _),
    tre_t_report(workflow_knowledge_run(json([request-json([id-'K-8', kind-fact, question-q]),
                     candidates-[json([id-'H1', claim-'one and one is two', experiments-[json([name-two, command-'grep two "$BUGYGUARD_CLAIM_FILE"', cwd-Root])]])]]), [], R2), R2, _, Q2),
    tre_t_claims(Q2, verified_facts, V2),
    tre_t_report(workflow_counterexample_run(json([runner-'grep -q bad "$BUGYGUARD_INPUT_FILE" && { echo bad seen; exit 1; }; exit 0', cwd-Root, input-[ok, bad],
                     invariants-[json([id-'I1', statement-s, symptom-'bad seen'])]]), [], R3), R3, P3, _),
    tre_t_report(workflow_autonomous_run(json([repo-'/nowhere/at/all']), [], R4), R4, _, _),
    tre_t_report(workflow_autonomous_repo_loop_run(json([task-tre_none, action-report]), [], R5), R5, _, _),
    findall(D, ( member(R, [R1, R2, R3, R4, R5]), nonvar(R), R = wp_report(_, _, _, _, _, D) ), Dirs).

%% ---- the loop over a repository ----------------------------------------------------

%% A run over REPO whose loop is a stub: pick_rounds/4 runs Work and answers Dones.
tre_t_rounds(Repo, Commit, Out, Work, Dones, Pass, Q) :-
    Stub = (pick_rounds(_, _, _, Ds) :- !, call(Work), Ds = Dones),
    setup_call_cleanup(asserta(Stub),
        tre_t_report(workflow_autonomous_run(json([repo-Repo, rounds-1, jobs-1, commit-Commit]), [out(Out)], R), R, Pass, Q),
        retract(Stub)).

tre_s_refused_step(Root) :-
    section('only a step that the loop made changes the repository'),
    tre_t_repo(Root, steps, ['a.txt'-'right\n', 'test/run.sh'-'exit 0\n'], Repo),
    tre_t_path([Repo, '/a.txt'], AF), tre_t_git(Repo, 'rev-parse HEAD', Head),
    tre_t_path([Root, '/steps-1'], O1),
    tre_t_report(workflow_autonomous_run(json([repo-Repo, rounds-1, jobs-1]), [out(O1)], R1), R1, P1, Q1),
    tre_t_get(Q1, [rounds], Rows1), ( Rows1 = [_] -> S1 = the_loop_ran ; S1 = Rows1 ),
    check('a repository with no change of its own is taken: the loop looks for work in it', P1-S1, false-the_loop_ran),
    tre_t_path([Root, '/refused-tree'], Tree), tre_t_write(Tree, 'a.txt', 'wrong\n'),
    Lost = no_step(picked(task([], [], []), []), mended([], [1], [], none, ['a program that was right and is lost now'], Tree)),
    tre_t_path([Root, '/steps-2'], O2),
    tre_t_rounds(Repo, @(false), O2, true, [Lost], P2, Q2),
    tre_t_gets(Q2, [done_rounds, commits], V2), tre_t_get(Q2, [salvage, refused_trees], T2),
    tre_t_holds(AF, 'right\n', S2), tre_t_git(Repo, 'rev-parse HEAD', H2), tre_t_git(Repo, 'status --porcelain', St2),
    ( H2 == Head -> C2 = same_commit ; C2 = another_commit ),
    check('a repair that the loop refused is not put into the repository, its round is not done and its tree is named',
          [P2, V2, T2, S2, C2, St2], [false, [0, []], [Tree], as_wanted, same_commit, '']),
    tre_t_path([Root, '/steps-3'], O3),
    Done = done(picked(task([], [], []), []), mended([], [1], [], none, [], Tree), step('1.0.1', abc, [], [])),
    tre_t_rounds(Repo, @(false), O3, tre_t_write(O3, '1/mend/step/test/run.sh', 'echo in the clone of the step\n'), [Done], P3, Q3),
    tre_t_get(Q3, [done_rounds], N3), tre_t_get(Q3, [test, log_tail], Tail3), tre_t_says(Tail3, ['in the clone of the step'], S3),
    tre_t_git(Repo, 'status --porcelain', St3),
    check('with no commit wanted a step that the loop made counts, and the tests run in its clone',
          [P3, N3, S3, St3], [true, 1, yes, '']),
    tre_t_path([Root, '/steps-5'], O6), tre_t_path([O6, '/summary.json'], T6), tre_t_mkdir(T6),
    tre_t_rounds(Repo, @(false), O6, tre_t_write(O6, '1/mend/step/test/run.sh', 'exit 0\n'), [Done], P6, Q6),
    tre_t_get(Q6, [error], E6), tre_t_says(E6, ['the report cannot be written', 'committed'], S6),
    check('a summary that cannot be written is the reason that is given, and no pass', P6-S6, false-yes),
    tre_t_rounds(Repo, @(false), O3, true, [Done], P5, Q5),
    tre_t_get(Q5, [error], E5), tre_t_says(E5, ['earlier run'], S5),
    check('an output directory with the rounds of an earlier run is refused', P5-S5, false-yes),
    tre_t_json(O3, 'summary.json', J5), tre_t_gets(J5, [pass, done_rounds], V5),
    check('and the summary of that run stays', V5, [@(true), 1]),
    tre_t_write(Repo, 'private.txt', 'a note of the user\n'),
    tre_t_path([Root, '/steps-4'], O4),
    tre_t_rounds(Repo, @(true), O4, true, [Lost], P4, Q4),
    tre_t_get(Q4, [error], E4), tre_t_says(E4, ['not committed'], S4),
    tre_t_git(Repo, 'rev-parse HEAD', H4), ( H4 == Head -> C4 = same_commit ; C4 = another_commit ),
    tre_t_git(Repo, 'status --porcelain', St4),
    check('a repository with a file that no commit has is refused, and the file stays as it is',
          [P4, S4, C4, St4], [false, yes, same_commit, '?? private.txt']).

tre_s_loop_told(Root) :-
    section('the loop and the tests of the repository: what they see, and how the tests end'),
    tre_t_repo(Root, tested, ['a.txt'-'x\n', 'test/run.sh'-'echo "the key: $REASON_LIVE_KEY."\nexit 3\n'], Repo),
    tre_t_path([Root, '/tested-out'], Out),
    Done = done(picked(task([], [], []), []), mended([], [1], [], none, [], Repo), step('1.0.1', abc, [], [])),
    Look = ( catch(getenv('REASON_LIVE_KEY', _), _, fail) -> nb_setval('$tre_seen', seen) ; nb_setval('$tre_seen', not_seen) ),
    setup_call_cleanup(setenv('REASON_LIVE_KEY', 'not-a-real-key'),
        ( tre_t_rounds(Repo, @(true), Out, Look, [Done], P, Q), nb_getval('$tre_seen', Loop), ( getenv('REASON_LIVE_KEY', After) -> true ; After = gone ) ),
        unsetenv('REASON_LIVE_KEY')),
    tre_t_get(Q, [test, log_tail], Tail), tre_t_says(Tail, ['the key: .'], S), tre_t_get(Q, [error], E), tre_t_says(E, ['exit 3'], X),
    check('they see no key of the program, nor does the loop, and the program has it again after the run', [S, Loop, After], [yes, not_seen, 'not-a-real-key']),
    check('the report has the status that they end with', P-X, false-yes).

%% The rows of a loop that came to its end, and of one that gave up.
tre_t_loop(Task, Own, closed) :-
    tre_t_seed(Task, [chosen-config(Own), specified-spec(s, 23, 1, [1, 2], [3]),
                      patched(1)-patch(f, 0, [], [], model(3, 900, 100)), tested(1)-results(r, [], [], [], none),
                      accepted(1)-attempt(1), documented-docs(c, '1.0.1', [], share(20, 0, 100)),
                      finalized-finalized([]), lessons-lessons([], [], none, none)]).
tre_t_loop(Task, Own, given_up) :-
    tre_t_seed(Task, [chosen-config(Own), specified-spec(s, 23, 1, [1, 2], [3]),
                      patched(1)-patch(f, 0, [], [], model(3, 900, 100)), tested(1)-results(r, [1], [], [], none),
                      patched(2)-patch(f, 0, [], [], model(1, 150, 50)), given_up(calls(4))-kept]).
%% a loop whose next step is a build in a work directory that git does not know
tre_t_loop(Task, Own, stands) :-
    memberchk(work(Wk), Own), tre_t_mkdir(Wk),
    tre_t_seed(Task, [chosen-config(Own), worktree-Wk, specified-spec(s, 23, 1, [1, 2], [3]),
                      patched(1)-patch(f, 1, [], [], model(2, 300, 30))]).

tre_t_seed(Task, Rows) :- forall(nth1(N, Rows, S-D), assertz(loop_row(Task, N, S, D))).

tre_s_loop_report(Root) :-
    section('the wrapper of the repository loop says what the loop did'),
    tre_t_repo(Root, checkout, ['x.txt'-'x\n'], Co),
    tre_t_path([Root, '/loop-work'], Wk), tre_t_path([Root, '/loop-keep'], Kp),
    Own = [base('1111111111'), checkout(Co), spec_commit('2222222'), item('an_item/3'), work(Wk), keep(Kp), proposals([]), calls(4), rounds(2)],
    forall(member(T-How, [tre_closed-closed, tre_lost-given_up, tre_stands-stands]), tre_t_loop(T, Own, How)),
    Spec = [checkout-Co, base-'1111111111', spec_commit-'2222222', proposals-[], work-Wk, keep-Kp, kind_term-'option_list(x/1, m, p, [])'],
    Keys = [item, base_revision, model_calls, model_tokens, row_count],
    tre_t_path([Root, '/loop-1'], O1),
    tre_t_report(workflow_autonomous_repo_loop_run(json([task-tre_closed, action-report, item-'an_item/3'|Spec]), [out(O1)], R1), R1, P1, Q1),
    tre_t_gets(Q1, [error|Keys], V1),
    check('a loop that came to its end, reported as itself', P1-V1, true-['', 'an_item/3', '1111111111', 3, 1000, 8]),
    tre_t_path([Root, '/loop-2'], O2),
    tre_t_report(workflow_autonomous_repo_loop_run(json([task-tre_lost, action-report, item-'an_item/3'|Spec]), [out(O2)], R2), R2, P2, Q2),
    tre_t_get(Q2, [error], E2), tre_t_says(E2, ['given_up(calls(4))'], S2), tre_t_gets(Q2, Keys, V2),
    check('a loop that gave up: what it used, its rows and its last step', [P2, S2, V2], [false, yes, ['an_item/3', '1111111111', 4, 1200, 6]]),
    tre_t_path([Root, '/loop-3'], O3),
    tre_t_report(workflow_autonomous_repo_loop_run(json([task-tre_closed, action-report, item-'another/7'|Spec]), [out(O3)], R3), R3, P3, Q3),
    tre_t_get(Q3, [error], E3), tre_t_says(E3, ['an_item/3'], S3),
    check('a loop is not reported as the loop of another item', P3-S3, false-yes),
    tre_t_path([Root, '/loop-4'], O4),
    tre_t_report(workflow_autonomous_repo_loop_run(json([task-tre_stands, action-run, item-'an_item/3'|Spec]), [out(O4)], R4), R4, P4, Q4),
    tre_t_get(Q4, [error], E4), ( atom(E4), E4 \== '' -> S4 = says_why ; S4 = E4 ), tre_t_gets(Q4, [model_calls, model_tokens, row_count], V4),
    check('a loop that ends by an error keeps what it has used', [P4, S4, V4], [false, says_why, [2, 330, 4]]),
    tre_t_path([Root, '/loop-5'], O5), tre_t_path([O5, '/summary.json'], Taken5), tre_t_mkdir(Taken5),
    tre_t_report(workflow_autonomous_repo_loop_run(json([task-tre_closed, action-report, item-'an_item/3'|Spec]), [out(O5)], R5), R5, P5, Q5),
    tre_t_get(Q5, [error], E5), tre_t_says(E5, ['the report cannot be written'], S5),
    check('a summary that cannot be written is the reason that is given', P5-S5, false-yes),
    Fails = (loop_start(T6, _) :- !, assertz(loop_row(T6, 1, based, built([], none))), fail), tre_t_path([Root, '/loop-6'], O6),
    setup_call_cleanup(asserta(Fails),
        tre_t_report(workflow_autonomous_repo_loop_run(json([task-tre_fails, action-start, item-'an_item/3'|Spec]), [out(O6)], R6), R6, P6, Q6),
        retract(Fails)),
    tre_t_get(Q6, [error], E6), tre_t_says(E6, ['the loop failed', 'its last step is based'], S6), retractall(loop_row(tre_fails, _, _, _)),
    check('a loop that fails: how far it came', P6-S6, false-yes),
    forall(member(T5, [tre_closed, tre_lost, tre_stands]), retractall(loop_row(T5, _, _, _))).

%% What a loop that is started with the fields has: some of its options, or `no_loop'.
tre_t_started(Co, Root, Task, Fields, Said, E) :-
    tre_t_path([Root, '/', Task, '-work'], Wk), tre_t_path([Root, '/', Task, '-keep'], Kp), tre_t_path([Root, '/', Task, '-out'], O),
    append(Fields, [task-Task, action-start, checkout-Co, base-'HEAD', spec_commit-'HEAD', item-'x/1', work-Wk, keep-Kp,
                    kind_term-'option_list(x/1, m, p, [])', extra_options_term-'[stop_after(chosen)]'], Spec),
    tre_t_report(workflow_autonomous_repo_loop_run(json(Spec), [out(O)], R), R, _, Q), tre_t_get(Q, [error], E),
    (   catch(loop_config(Task, Own), _, fail), is_list(Own), Own \== []
    ->  findall(Op, ( member(Op, [calls(_), costs(_), commit(_)]), memberchk(Op, Own) ), Said)
    ;   Said = no_loop
    ),
    retractall(loop_row(Task, _, _, _)).

tre_s_loop_spec(Root) :-
    section('what the wrapper of the repository loop takes from its spec'),
    tre_t_repo(Root, started, ['x.txt'-'x\n'], Co),
    tre_t_path([Root, '/made-by-a-field'], Made),
    findall(S1-T1, ( member(F1, [base, cases]), format(atom(V1), 'HEAD; touch ''~w''', [Made]), ( F1 == cases -> W1 = [V1] ; W1 = V1 ),
                     tre_t_started(Co, Root, tre_one, [F1-W1], T1, E1), tre_t_named(E1, F1, S1) ), Ss1),
    ( exists_file(Made) -> M1 = made ; M1 = nothing ),
    check('a field with a command in it starts no loop, and the command is not run', M1-Ss1, nothing-[named-no_loop, named-no_loop]),
    findall(S2-T2, ( member(F2-V2, [calls-0, rounds-'1', costs-never]), tre_t_started(Co, Root, tre_two, [F2-V2], T2, E2), tre_t_named(E2, F2, S2) ), Ss2),
    check('a number that is none and a switch of another value start no loop', Ss2, [named-no_loop, named-no_loop, named-no_loop]),
    tre_t_started(Co, Root, tre_three, [costs- @(false), commit-yes, calls-3], T3, _),
    tre_t_started(Co, Root, tre_four, [costs- @(null), commit- @(null), calls- @(null), cicili- @(null), facts_stub- @(null), build_modules- @(null)], T4, _),
    check('the switches as they are written, and a null field as one that is not there',
          [T3, T4], [[calls(3), costs(no), commit(local)], [calls(4), costs(no), commit(none)]]),
    Own = [base('1111111111'), checkout(Co), spec_commit('2222222'), item('an_item/3'), work(Root), keep(Root), proposals([]), calls(4), rounds(2)],
    tre_t_loop(tre_used, Own, given_up),
    tre_t_path([Root, '/used-out'], O5),
    tre_t_report(workflow_autonomous_repo_loop_run(json([task-tre_used, action-report, item-'an_item/3', checkout-Co, base-'1111111111', spec_commit-'2222222',
                     work-Root, keep-Root, kind_term-'option_list(x/1, m, p, [])']), [out(O5)], R5), R5, _, _),
    ( nonvar(R5), R5 = wp_report(_, _, U5, _, _, _) -> tre_t_gets(U5, [calls, prompt_tokens, completion_tokens], V5) ; V5 = none ),
    check('the tokens of the prompts and of the answers are told apart', V5, [4, 1050, 150]),
    retractall(loop_row(tre_used, _, _, _)).

%% ---- the analyser -----------------------------------------------------------------

tre_t_analysis(Dir, Files, Symbols, J) :-
    (   catch(repository_intel_analyze(Dir, Files, Symbols, J0), _, fail) -> J = J0 ; J = json([]) ).

%% One analysis for each thing that is checked, over the files that show it.
tre_s_analysis(Root) :-
    section('the analyser reads each file of a repository, and says what it cannot'),
    tre_t_path([Root, '/intel'], Dir),
    Files = ['LICENSE'-'a licence\n', 'src/Makefile'-'all:\n', 'a.dir/notes'-'x\n',
             'src/lines.pl'-'one(1).\none(X) :-\n    X > 1,\n    true.\n/* a comment\n   over lines */\ntwo(X) :- one(X),\r\n    !.\r\nend(1).',
             'src/facts.pl'-':- module(facts, [colour/1]).\n:- dynamic seen/1.\ncolour(red).\nmost(X, Y, X) :- X >= Y, !.\nmost(_, Y, Y) :- nl, colour(Y).\n',
             'src/target.pl'-'target(X, Y) :- plus(X, 1, Y).\n',
             'src/a1.pl'-'a1(X) :- not(target(X, 1)).\n',
             'src/a2.pl'-'a2(L, N) :- aggregate_all(count, ( member(X, L), target(X, 1) ), N).\n',
             'src/a3.pl'-'a3(X) :- setup_call_cleanup(true, target(X, 1), true).\n',
             'src/a4.pl'-'a4(L, M) :- maplist(target, L, M).\n',
             'src/a5.pl'-'a5(G, X) :- target(X, 1), call(G, X).\n',
             'src/a6.pl'-':- op(700, xfx, ===>).\na6 ===> b.\na7(X) :- target(X, 2).\n'],
    forall(member(F-T, Files), tre_t_write(Dir, F, T)),
    Keys = [cocolog_files_total, cocolog_files_parsed, other_files, parse_errors],
    tre_t_analysis(Dir, ['LICENSE', 'src/Makefile', 'a.dir/notes', 'src/target.pl'], [], J1),
    tre_t_get(J1, [completeness], C1), tre_t_gets(C1, Keys, V1),
    check('files with no dot in their name are other files', V1, [1, 1, 3, []]),
    tre_t_analysis(Dir, ['src/lines.pl'], [], J2),
    tre_t_definitions(J2, Lines),
    check('the lines of clauses over more than one line, with a comment between them',
          Lines, [one/1-1-1, one/1-2-4, two/1-7-8, end/1-9-9]),
    tre_t_analysis(Dir, ['src/facts.pl'], [], J3),
    tre_t_definitions(J3, Facts),
    check('a file with directives, a fact, a cut and nl gives all its clauses',
          Facts, [colour/1-3-3, most/3-4-4, most/3-5-5]),
    Callers = ['src/a1.pl', 'src/a2.pl', 'src/a3.pl', 'src/a4.pl', 'src/a5.pl'],
    tre_t_analysis(Dir, ['src/target.pl'|Callers], [target], J4),
    tre_t_get(J4, [impact], Im4),
    findall(F4, ( is_list(Im4), member(I4, Im4), tre_t_get(I4, [file], F4) ), Hit0), sort(Hit0, Hit),
    append(Callers, ['src/target.pl'], Hit4),
    check('the callers of a predicate through meta-predicates are in its impact', Hit, Hit4),
    findall(F5, ( is_list(Im4), member(I5, Im4), tre_t_gets(I5, [file, uncertainty], [F5, [_|_]]) ), Unsure),
    check('a file with a call of a variable is uncertain, and no other', Unsure, ['src/a5.pl']),
    tre_t_analysis(Dir, ['src/a6.pl'], [], J6),
    tre_t_definitions(J6, Ops), tre_t_get(J6, [completeness, parse_errors], E6),
    check('a file is read with the operator that it declares', Ops-E6, [(===>)/2-2-2, a7/1-3-3]-[]),
    ( current_op(_, _, ===>) -> O6 = still_there ; O6 = gone ),
    check('the operator is none after the analysis', O6, gone),
    findall(F7, member(F7-_, Files), All),
    tre_t_analysis(Dir, All, [], J7), tre_t_get(J7, [pass], P7),
    tre_t_get(J7, [completeness], C7), tre_t_gets(C7, Keys, V7),
    check('all of them together', P7-V7, @(true)-[9, 9, 3, []]),
    findall(N8, ( between(1, 300, I8), format(atom(N8), 'many/c~d.pl', [I8]),
                  format(atom(T8), 'c~d(X, Y, X) :- X >= Y, !.\n', [I8]), tre_t_write(Dir, N8, T8) ), Many),
    tre_t_analysis(Dir, Many, [], J8), tre_t_get(J8, [completeness, cocolog_files_parsed], N9),
    check('three hundred files with a cut are all read', N9, 300).

tre_s_analysis_rest(Root) :-
    section('the analyser goes on after a file that it cannot read, and finds the files that are imported'),
    tre_t_path([Root, '/intel-2'], Dir),
    atom_codes('a(1). % a note', N1), append(N1, [0|" goes on\nb(1).\n"], Nul),
    forall(member(F-T, ['right.pl'-'r(1).\n', 'nul.pl'-Nul, 'script.pl'-'#!/usr/bin/env cocolog\none(1).\n',
                        'lib/tools.pl'-'t(1).\n', 'src/near.pl'-'n(1).\n',
                        'src/uses.pl'-':- use_module(near).\n:- ensure_loaded(''../lib/tools.pl'').\n:- use_module(''lib/tools'').\n:- use_module(library(lists)).\n:- use_module(nowhere).\nu(1).\n']),
           tre_t_write(Dir, F, T)),
    format(atom(Ln), 'ln -s nowhere.pl ''~w/gone.pl''', [Dir]), shell(Ln, _, 0),
    tre_t_analysis(Dir, ['gone.pl', 'not_there.pl', 'right.pl'], [], J1),
    tre_t_definitions(J1, D1), tre_t_get(J1, [completeness, parse_errors], E1),
    findall(F1, ( is_list(E1), member(R1, E1), tre_t_get(R1, [file], F1) ), Fs1),
    check('a link that leads nowhere and a file that is not there are named, and the next one is read', D1-Fs1, [r/1-1-1]-['gone.pl', 'not_there.pl']),
    tre_t_analysis(Dir, ['nul.pl'], [], J2), tre_t_get(J2, [completeness, parse_errors], E2),
    ( E2 = [R2] -> tre_t_get(R2, [error], M2), tre_t_says(M2, ['NUL'], S2) ; S2 = E2 ),
    check('a file with a NUL byte is not one that was read to its end', S2, yes),
    tre_t_analysis(Dir, ['script.pl'], [], J3), tre_t_definitions(J3, D3), tre_t_get(J3, [completeness, parse_errors], E3),
    check('the first line of a script is none of its program', D3-E3, [one/1-2-2]-[]),
    tre_t_analysis(Dir, ['lib/tools.pl', 'src/near.pl', 'src/uses.pl'], [], J4), tre_t_get(J4, [imports], Is4),
    findall(Re4, ( is_list(Is4), member(I4, Is4), tre_t_get(I4, [resolved], Re4) ), Res4),
    check('an import beside the file, two from elsewhere, a library and one that is not there', Res4, ['src/near.pl', 'lib/tools.pl', 'lib/tools.pl', '', '']).

%% Name/Arity-Line-EndLine for each clause that an answer names.
tre_t_definitions(J, Ds) :-
    tre_t_get(J, [definitions], Rows),
    findall(S/A-L-E, ( is_list(Rows), member(R, Rows), tre_t_gets(R, [symbol, arity, line, end_line], [S, A, L, E]) ), Ds).

%% The steps of the engine and not the clock: a busy machine gives the same
%% number. Where each call is compared with each clause, four times the files
%% take more than ten times the steps.
tre_s_analysis_time(Root) :-
    section('four times the files take the analyser about four times the steps'),
    tre_t_path([Root, '/time'], Dir),
    findall(N, ( between(0, 31, I), I1 is (I + 1) mod 8, format(atom(N), 'm_~d.pl', [I]),
                 findall(C, ( between(1, 40, K), format(atom(C), 'p_~d_~d(X, Y) :- nth0(X, Y, Z), format(Z, Y), p_~d_~d(Z, Y).\n', [I, K, I1, K]) ), Cs),
                 atomic_list_concat(Cs, T), tre_t_write(Dir, N, T) ), All),
    length(Some, 8), append(Some, _, All),
    tre_t_steps(tre_t_analysis(Dir, Some, [p_1_5], J1), S1),
    tre_t_steps(tre_t_analysis(Dir, All, [p_1_5], J2), S2),
    tre_t_get(J1, [completeness, cocolog_files_parsed], N1), tre_t_get(J2, [completeness, cocolog_files_parsed], N2),
    ( S2 < 6 * S1 -> Grows = with_the_files ; Ratio is S2 / S1, Grows = times(Ratio) ),
    check('8 files and 32 files of 40 clauses', [N1, N2, Grows], [8, 32, with_the_files]).

tre_t_steps(G, N) :-
    statistics(inferences, A), ( call(G) -> true ; true ), statistics(inferences, B), N is B - A.

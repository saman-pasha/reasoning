%% coding/test.pl -- the coding helpers' own checks.
%%
%%     cocolog -s coding/test.pl        from this repository's root
%%
%% The obligations' word boundaries, the lines each benchmark task's
%% requirement implies, the controlled-English contract, the guided
%% prompt, the C compile checker and case runner, the command line, and
%% the standalone checker. No model call and no network.

:- use_module('test/prelude.pl').
:- use_module('coding/obligations.pl').
:- use_module('coding/contract.pl').
:- use_module('coding/bench/contract.pl').
:- use_module('coding/compile.pl').
:- use_module('coding/python/names.pl').

%% A red check is said once: no section is gone back into
main :-
    once(sections),
    checks_done.

sections :-
    clang_required,
    obligations,
    contract,
    shared,
    boundaries,
    prompt,
    checker,
    cleanup,
    runner,
    cases_file,
    cli,
    cflags,
    standard,
    analyze_gen,
    budget,
    keep,
    dry_run,
    auto_cases,
    check_tool,
    cocolog,
    entries,
    no_clang,
    effort_refused,
    no_answer,
    key_hidden,
    output_lost,
    python_tool,
    python_guarded,
    python_runs,
    python_checker,
    python_names,
    bench_references,
    bench_efforts,
    bench_bound.

clang_required :-
    (   catch(proc_run('command -v clang >/dev/null 2>&1', 10000, _, Exit), _, fail)
    ->  (   Exit == 0
        ->  true
        ;   skip('no clang on the path')
        )
    ;   skip('no clang on the path')
    ).

%% ---- the obligations a requirement implies -----------------------------

obligations :-
    section('obligations'),
    stable_sort,
    word_count,
    max_subarray,
    balanced,
    calculator,
    mvccs,
    mvccs_acid,
    strings,
    general.

general :-
    Spec = 'Read a text file of comma-separated values. Each line is a matrix row of floating point numbers with two decimal places and one string. Allocate a buffer with malloc, recursively parse it, and convert the result to uppercase.',
    has_line('a file is checked', Spec, 'Check every fopen'),
    has_line('a string is NUL-terminated', Spec, 'NUL-terminated'),
    has_line('floating point is double', Spec, 'Use double for floating point'),
    has_line('decimal places are exact', Spec, 'decimal places'),
    has_line('matrix bounds are checked', Spec, 'row and column index'),
    has_line('allocations are checked', Spec, 'Check every allocation'),
    has_line('recursion is bounded', Spec, 'Bound the recursion depth'),
    has_line('separators are exact', Spec, 'Separate the values'),
    has_line('uppercase is applied', Spec, 'Convert the text to uppercase'),
    no_line('dynamic programming is not memory',
            'Use dynamic programming.', 'Check every allocation'),
    no_line('a tablet is not a table',
            'Buy a tablet.', 'row and column index'),
    no_line('format is not float',
            'Format the output.', 'floating point'),
    no_line('uppercase without convert is no rule',
            'Print the uppercase word.', 'Convert the text to uppercase').

stable_sort :-
    Spec = 'Write a complete C17 program. It reads an integer n, then n lines "NAME SCORE", where NAME is one word of letters and SCORE is an integer. Print the records sorted by SCORE descending. Records with the same score must keep their original input order.',
    has_line('the stable sort reads lines', Spec, 'Read whole lines'),
    has_line('the stable sort reads a whole integer', Spec, 'whole integer'),
    has_line('the stable sort has words of letters', Spec, 'maximal run of ASCII letters'),
    has_line('the sort is descending', Spec, 'Sort in descending order.'),
    has_line('equal scores keep their order', Spec, 'the sort must be stable'),
    no_line('no subarray in a stable sort', Spec, 'subarray'),
    no_line('no expression in a stable sort', Spec, 'operator precedence'),
    one_of_each('the stable obligations are distinct', Spec).

word_count :-
    Spec = 'Write a complete C17 program. It reads words from standard input until EOF. A word is a maximal sequence of ASCII letters. Convert every word to lowercase. Print each distinct word and its count, one per line, in lexicographic order, separated by one space.',
    has_line('a word is ASCII letters', Spec, 'maximal run of ASCII letters'),
    has_line('every word is lowered', Spec, 'lowercase'),
    has_line('the words are sorted by bytes', Spec, 'lexicographic order'),
    has_line('each distinct word once', Spec, 'each distinct value once'),
    has_line('every occurrence is counted', Spec, 'Count every occurrence'),
    has_line('the input ends at EOF', Spec, 'end of file'),
    no_line('a printed line is no input line', Spec, 'Read whole lines').

max_subarray :-
    Spec = 'Write a complete C17 program. It reads an integer n (1 <= n <= 100000), then n integers. It prints the maximum sum of a non-empty contiguous subarray, on one line.',
    has_line('the subarray is contiguous', Spec, 'subarray is contiguous'),
    has_line('a maximum starts at the first value', Spec, 'maximum or minimum'),
    has_line('the sum has room', Spec, 'type wide enough for the sum'),
    no_line('a printed line is no input line', Spec, 'Read whole lines').

balanced :-
    Spec = 'Write a complete C17 program. It reads one line of up to 1000 characters containing only the characters ()[]{}. It prints yes if the brackets are correctly balanced and properly nested, otherwise no.',
    has_line('the input line is read whole', Spec, 'Read whole lines'),
    has_line('the bracket kind is tracked', Spec, 'bracket kind').

calculator :-
    Spec = 'Write a complete C17 program. It reads one line containing an arithmetic expression with non-negative integers, +, -, *, /, parentheses, and spaces. Evaluate it with integer arithmetic; division truncates toward zero. Print the result on one line.',
    has_line('the input line is read whole', Spec, 'Read whole lines'),
    has_line('precedence is respected', Spec, 'operator precedence'),
    has_line('division is integer', Spec, 'integer division').

mvccs :-
    bench_task(mvccs, Spec, _),
    has_line('the B-tree is named', Spec, '2-3-4 tree'),
    has_line('the versions are kept', Spec, 'newest version of a key'),
    has_line('a snapshot is fixed', Spec, 'snapshot is the current commit'),
    has_line('a commit is atomic', Spec, 'commit applies its staged operations'),
    has_line('one writer', Spec, 'There is one writer'),
    has_line('the recursion is bounded', Spec, 'Bound the recursion depth'),
    has_line('allocations are checked', Spec, 'Check every allocation'),
    no_line('an invoice is no version',
            'Send the invoice.', 'newest version of a key').

mvccs_acid :-
    bench_task(mvccs_acid, Spec, Cases),
    length(Cases, N),
    check('the ACID task has ten cases', N, 10),
    has_line('the ACID B-tree is named', Spec, '2-3-4 tree'),
    has_line('the ACID commit is atomic', Spec, 'staged operations atomically'),
    has_line('the ACID snapshot is fixed', Spec, 'snapshot is the current commit id'),
    has_line('the ACID recursion is bounded', Spec, 'Bound the recursion depth'),
    has_line('the ACID allocations are checked', Spec, 'Check every allocation'),
    no_line('an invoice is no snapshot',
            'Send the invoice.', 'snapshot is the current commit id').

strings :-
    Spec = "Read until end-of-file and print the sum of integers.",
    has_line('a string is a requirement too', Spec, 'end of file'),
    has_line('the sum is mentioned', Spec, 'wide enough for the sum').

%% ---- the controlled-English contract ----------------------------------

contract :-
    section('contract'),
    Stable = 'Every program has an input. Every program has an output. SortStable reads the line. SortStable prints the output. Every line has a name. Every line has a number. Every line has a score. Every line has an order.',
    contract_has('a contract reads lines', Stable, 'Read whole lines'),
    contract_has('the score is ordered highest first', Stable, 'Sort the records by score'),
    contract_has('equal scores keep their order', Stable, 'the sort is stable'),
    contract_has('a number is one integer', Stable, 'Parse a number as an integer'),
    contract_has('a name is one word', Stable, 'A name is one word of letters'),
    contract_has('the output is exact', Stable, 'Write exactly the required result'),
    contract_no('no subarray in the stable contract', Stable, 'subarray'),
    Calculator = 'Every program has an input. Every program has an output. Calculator reads the expression. Every expression has a number. Every expression has an operator. Every expression has a parenthesis.',
    contract_has('the operators are named', Calculator, 'Handle +, -, *, and /'),
    contract_has('parentheses group', Calculator, 'Parentheses group subexpressions'),
    contract_has('the expression is whole', Calculator, 'Parse the whole expression'),
    MvccBTree = 'Every program has an input. Every program has an output. MvccBTree reads the commands. MvccBTree prints the output. Every command has a verb. Every program has a tree. Every commit has a version. Every reader has a snapshot. Every writer has a transaction. Every program has a recursion. Every program has an allocation.',
    contract_has('a B-tree is a 2-3-4 tree', MvccBTree, '2-3-4 tree'),
    contract_has('a version is seen at its snapshot', MvccBTree, 'newest version of a key'),
    contract_has('a snapshot is fixed', MvccBTree, 'snapshot is the current commit'),
    contract_has('one writer', MvccBTree, 'There is one writer'),
    contract_has('the transaction is invisible', MvccBTree, 'staged operations are invisible'),
    contract_has('the recursion is bounded', MvccBTree, 'Bound the recursion depth'),
    contract_has('the MVCC allocation is checked', MvccBTree, 'Check every allocation'),
    General = 'Every program has a file. Every line has a character. Every number has a decimal. Every number has a precision. Every program has a matrix. Every program has an allocation. Every program has a recursion. Every line has a separator. Every word has an uppercase.',
    contract_has('a contract names a file', General, 'Check every fopen'),
    contract_has('a contract names a string', General, 'NUL-terminated'),
    contract_has('a contract names a float', General, 'Use double for floating point'),
    contract_has('a contract names precision', General, 'decimal places'),
    contract_has('a contract names a matrix', General, 'row and column index'),
    contract_has('a contract names an allocation', General, 'Check every allocation'),
    contract_has('a contract names recursion', General, 'Bound the recursion depth'),
    contract_has('a contract names a separator', General, 'Separate the values'),
    contract_has('a contract names uppercase', General, 'Convert the text to uppercase'),
    yes_no(( codegen_contract_obligations(['Every program has an input.', 'Every program has an output.'], Lines),
             member('Read from standard input to end of file; an empty input is valid.', Lines)
           ), Y1),
    check('a list of sentences is a contract', Y1, yes),
    yes_no(( codegen_contract_obligations('Every dog has a tail.', Lines2),
             Lines2 == []
           ), Y2),
    check('a shape with no rule adds no line', Y2, yes),
    yes_no(( codegen_contract_obligations('The quick brown fox jumps over the lazy dog.', Lines3),
             Lines3 == []
           ), Y3),
    check('a contract the reader refuses is empty', Y3, yes).

contract_has(Label, Text, Fragment) :-
    yes_no(contract_has_line(Text, Fragment), YN),
    check(Label, YN, yes).

contract_no(Label, Text, Fragment) :-
    yes_no(contract_has_line(Text, Fragment), YN),
    check(Label, YN, no).

contract_has_line(Text, Fragment) :-
    codegen_contract_obligations(Text, Obligations),
    atomic_list_concat(Obligations, '\n', All),
    sub_atom(All, _, _, _, Fragment).

%% ---- one vocabulary for the tool and the benchmark --------------------

shared :-
    section('shared contract'),
    findall(Task, bench_task(Task, _, _), Tasks),
    forall(member(Task, Tasks), shared_one(Task)),
    yes_no(( bench_reply_obligations('Every line has a bracket.\n', Parsed, Obs),
             Parsed \== [],
             member('Track bracket kind and nesting order, not only counts.', Obs)
           ), Y),
    check('the extractor reply uses the shared vocabulary', Y, yes),
    yes_no(( bench_task(stable_sort, Spec, _),
             bench_derive_obligations(stable_sort, Spec, Derived),
             member('Sort the records by score, highest first.', Derived),
             member('Records with equal scores keep their original input order; the sort is stable.', Derived)
           ), Y2),
    check('the derive mode uses the shared vocabulary', Y2, yes).

shared_one(Task) :-
    bench_requirement(Task, Sentences),
    codegen_contract_obligations(Sentences, Tool),
    bench_obligations(Task, Bench),
    (   Tool == Bench
    ->  Same = yes
    ;   Same = no
    ),
    format(atom(Label), 'the benchmark and the tool agree on ~w', [Task]),
    check(Label, Same, yes).

%% ---- whole words, not substrings --------------------------------------

boundaries :-
    section('boundaries'),
    Spec = 'Write an assortment for the deadline; a password is not a sort.',
    no_line('assortment is not a sort', Spec, 'Sort in'),
    no_line('deadline is not a line', Spec, 'Read whole lines'),
    no_line('password is not a word', Spec, 'maximal run of ASCII letters'),
    has_line('Write is still an output verb', Spec, 'do not print a prompt').

%% ---- the guided prompt -------------------------------------------------

prompt :-
    section('prompt'),
    Spec = 'Read lines. Print them sorted in descending order.',
    format(atom(Args),
           "query \"use_module('coding/c/codegen.pl'), codegen_obligations('~w', Os), codegen_guided_prompt('~w', Os, none, P), write(P)\"",
           [Spec, Spec]),
    cocolog_out(Args, Codes),
    atom_codes(Text, Codes),
    has('the prompt says the checks are mandatory', 'must satisfy every one', Text),
    has('the prompt carries the sort line', 'Sort in descending order.', Text),
    has('the prompt carries the requirement', 'Read lines.', Text).

%% ---- the compile checker ----------------------------------------------

checker :-
    section('compile'),
    Good = '#include <stdio.h>\nint main(void) { return 0; }\n',
    yes_no(c_compile_check(Good, ok), Y1),
    check('a valid program compiles', Y1, yes),
    Bad = 'int main(void) { return missing; }\n',
    yes_no(( c_compile_check(Bad, Verdict),
             Verdict = fail(Diag),
             sub_atom(Diag, _, _, _, 'missing')
           ), Y2),
    check('an invalid program fails and names the identifier', Y2, yes),
    Warn = 'int main(void) { int unused; return 0; }\n',
    yes_no(c_compile_check(Warn, ok), Y3),
    check('a warning is not a failure', Y3, yes).

%% ---- the case runner ---------------------------------------------------

runner :-
    section('runner'),
    Sum = '#include <stdio.h>\nint main(void) { long a, s = 0; while (scanf("%ld", &a) == 1) s += a; printf("%ld\\n", s); return 0; }\n',
    Cases = [case('1 2 3\n', '6'), case('4 5\n', '9')],
    yes_no(c_test_check(Sum, Cases, ok), Y1),
    check('a right program passes every case', Y1, yes),
    Wrong = '#include <stdio.h>\nint main(void) { printf("0\\n"); return 0; }\n',
    yes_no(( c_test_check(Wrong, Cases, fail(test, Diag)),
             sub_atom(Diag, _, _, _, 'CASE 1 WRONG')
           ), Y2),
    check('a wrong answer is a test failure', Y2, yes),
    Broken = 'int main(void) { return missing; }\n',
    yes_no(c_test_check(Broken, Cases, fail(compile, _)), Y3),
    check('a compile failure is not a test failure', Y3, yes),
    Overflow = '#include <stdio.h>\nint main(void) { volatile int x = 2147483647; x = x + 1; printf("%d\\n", x); return 0; }\n',
    yes_no(( c_test_check(Overflow, [case('', '')], fail(test, Diag1)),
             sub_atom(Diag1, _, _, _, 'runtime error')
           ), Y4),
    check('undefined behaviour fails a case', Y4, yes),
    Heap = '#include <stdio.h>\n#include <stdlib.h>\nint main(void) { int *a = malloc(sizeof(int)); a[0] = 7; volatile int i = 1; printf("%d\\n", a[i]); return 0; }\n',
    yes_no(( c_test_check(Heap, [case('', '')], fail(test, Diag2)),
             sub_atom(Diag2, _, _, _, 'AddressSanitizer')
           ), Y5),
    check('a heap overflow fails a case', Y5, yes),
    Leak = '#include <stdio.h>\n#include <stdlib.h>\nint main(void) { char *p = malloc(10); p[0] = 0; printf("ok\\n"); return 0; }\n',
    yes_no(c_test_check(Leak, [case('', 'ok')], ok), Y6),
    check('a leak is not a wrong answer', Y6, yes),
    Loop = 'int main(void) { for (;;) { } }\n',
    yes_no(( c_test_check(Loop, [case('', '', 124)], 200, fail(test, Diag4)),
             sub_atom(Diag4, _, _, _, 'TIMEOUT')
           ), Y7),
    check('a timeout is a failure even if expected', Y7, yes),
    Flood = '#include <stdio.h>\nint main(void) { for (int i = 0; i < 100000; i++) puts("sixty characters a line, a hundred thousand lines: six million"); return 0; }\n',
    yes_no(( c_test_check(Flood, [case('', 'x')], fail(test, Diag16)),
             sub_atom(Diag16, _, _, _, 'CASE 1 WROTE MORE THAN 4 MB')
           ), Y16),
    check('a program that writes more than 4 MB is stopped there, and the report says so', Y16, yes),
    Macro = '#include <stdio.h>\nint main(void) {\n#ifdef ANSWER_YES\n    printf("yes\\n");\n#else\n    printf("no\\n");\n#endif\n    return 0;\n}\n',
    yes_no(c_test_check(Macro, [case('', 'no')], 3000, '', ok), Y8),
    check('a program without the flag runs its branch', Y8, yes),
    yes_no(c_test_check(Macro, [case('', 'yes')], 3000, '-DANSWER_YES', ok), Y9),
    check('cflags reach the compiler', Y9, yes),
    yes_no(( c_test_check(Macro, [case('', 'yes')], 3000, '', fail(test, Diag5)),
             sub_atom(Diag5, _, _, _, 'CASE 1 WRONG')
           ), Y10),
    check('without the flag the expected branch is wrong', Y10, yes),
    BadExit = '#include <stdio.h>\nint main(void) { printf("bad\\n"); return 2; }\n',
    yes_no(c_test_check(BadExit, [case('', 'bad', 2)], ok), Y11),
    check('an expected exit status passes', Y11, yes),
    yes_no(( c_test_check(BadExit, [case('', 'bad')], fail(test, Diag6)),
             sub_atom(Diag6, _, _, _, 'EXIT 2 (expected 0)')
           ), Y12),
    check('an unexpected exit status fails', Y12, yes),
    yes_no(( c_test_check(BadExit, [case('', 'wrong', 2)], fail(test, Diag7)),
             sub_atom(Diag7, _, _, _, 'CASE 1 WRONG')
           ), Y13),
    check('a matching exit still checks the output', Y13, yes),
    Clean = '#include <stdio.h>\nint main(void) { printf("ok\\n"); return 0; }\n',
    yes_no(c_analyze_check(Clean, ok), Y14),
    check('the analyzer passes a clean program', Y14, yes),
    Null = '#include <stdio.h>\nint main(void) { int *p = 0; printf("%d\\n", *p); return 0; }\n',
    yes_no(( c_analyze_check(Null, fail(Diag8)),
             sub_atom(Diag8, _, _, _, 'Dereference of null pointer')
           ), Y15),
    check('the analyzer finds a null dereference', Y15, yes).

%% ---- the cases file ----------------------------------------------------

cases_file :-
    section('cases file'),
    scratch(Dir),
    atom_concat(Dir, '/good.pl', GoodFile),
    fixture(GoodFile, ['cases([case(''1 2\\n'', ''3''), case('''', ''0'')]).']),
    yes_no(( c_read_cases(GoodFile, Cases),
             Cases == [case('1 2\n', '3'), case('', '0')]
           ), Y1),
    check('a cases term is read, its escapes kept', Y1, yes),
    atom_concat(Dir, '/bad.pl', BadFile),
    fixture(BadFile, ['cases([case(''a''), case(''b'', ''c'')]).']),
    yes_no(( catch(( c_read_cases(BadFile, _), fail ),
                   error(codegen_error(cases_file, _), _),
                   true)
           ), Y2),
    check('a malformed case is refused', Y2, yes),
    atom_concat(Dir, '/notaterm.pl', NoFile),
    fixture(NoFile, ['this is not a term']),
    yes_no(( catch(( c_read_cases(NoFile, _), fail ),
                   error(codegen_error(cases_file, _), _),
                   true)
           ), Y3),
    check('a file that is not a term is refused', Y3, yes),
    atom_concat(Dir, '/text.pl', TextFile),
    fixture(TextFile,
            ['# input', '1 2 3', '# expected', '6',
             '# input', '4 5', '# expected', '9']),
    yes_no(( c_read_cases(TextFile, TextCases),
             TextCases == [case('1 2 3\n', '6'), case('4 5\n', '9')]
           ), Y4),
    check('a text file is read block by block', Y4, yes),
    atom_concat(Dir, '/empty_in.pl', EmptyInFile),
    fixture(EmptyInFile, ['# input', '# expected', '0']),
    yes_no(( c_read_cases(EmptyInFile, EmptyInCases),
             EmptyInCases == [case('', '0')]
           ), Y5),
    check('an empty input block is empty input', Y5, yes),
    atom_concat(Dir, '/empty_out.pl', EmptyOutFile),
    fixture(EmptyOutFile, ['# input', 'hello', '# expected']),
    yes_no(( c_read_cases(EmptyOutFile, EmptyOutCases),
             EmptyOutCases == [case('hello\n', '')]
           ), Y6),
    check('an empty expected block is empty output', Y6, yes),
    atom_concat(Dir, '/emptyline.pl', EmptyLineFile),
    fixture(EmptyLineFile, ['# input', '', '# expected', 'yes']),
    yes_no(( c_read_cases(EmptyLineFile, EmptyLineCases),
             EmptyLineCases == [case('\n', 'yes')]
           ), Y6b),
    check('a blank line is an empty line, not no input', Y6b, yes),
    atom_concat(Dir, '/hash.pl', HashFile),
    fixture(HashFile, ['# input', '#include <stdio.h>', '# expected', 'ok']),
    yes_no(( c_read_cases(HashFile, HashCases),
             HashCases == [case('#include <stdio.h>\n', 'ok')]
           ), Y7),
    check('a # that is not a marker is content', Y7, yes),
    atom_concat(Dir, '/before.pl', BeforeFile),
    fixture(BeforeFile, ['hello', '# input', 'x', '# expected', 'y']),
    yes_no(( catch(( c_read_cases(BeforeFile, _), fail ),
                   error(codegen_error(cases_file, Diag0), _),
                   sub_atom(Diag0, _, _, _, 'before the first')
           )), Y8),
    check('text before the first block names its line', Y8, yes),
    atom_concat(Dir, '/noclose.pl', NoCloseFile),
    fixture(NoCloseFile, ['# input', 'x', '# input', 'y', '# expected', 'z']),
    yes_no(( catch(( c_read_cases(NoCloseFile, _), fail ),
                   error(codegen_error(cases_file, _), _),
                   true)
           ), Y9),
    check('a second # input before # expected is refused', Y9, yes),
    atom_concat(Dir, '/eofin.pl', EofInFile),
    fixture(EofInFile, ['# input', 'x']),
    yes_no(( catch(( c_read_cases(EofInFile, _), fail ),
                   error(codegen_error(cases_file, Diag1), _),
                   sub_atom(Diag1, _, _, _, 'ends inside')
           )), Y10),
    check('a file that ends inside an input block is refused', Y10, yes),
    atom_concat(Dir, '/twice.pl', TwiceFile),
    fixture(TwiceFile,
            ['# input', 'x', '# expected', 'y', '# expected', 'z']),
    yes_no(( catch(( c_read_cases(TwiceFile, _), fail ),
                   error(codegen_error(cases_file, _), _),
                   true)
           ), Y11),
    check('a second # expected is refused', Y11, yes),
    atom_concat(Dir, '/multi.pl', MultiFile),
    fixture(MultiFile,
            ['# input', 'a', 'b', '# expected', 'out']),
    yes_no(( c_read_cases(MultiFile, MultiCases),
             MultiCases == [case('a\nb\n', 'out')]
           ), Y12),
    check('a multi-line input keeps its newlines', Y12, yes),
    atom_concat(Dir, '/crlf.pl', CrlfFile),
    atom_codes('# input\r\nx\r\n# expected\r\ny\r\n', Crlf),
    write_file_from_codes(CrlfFile, Crlf),
    yes_no(( c_read_cases(CrlfFile, CrlfCases),
             CrlfCases == [case('x\n', 'y')]
           ), Y13),
    check('a CRLF file is read line by line', Y13, yes),
    atom_concat(Dir, '/exitterm.pl', ExitTermFile),
    fixture(ExitTermFile, ['cases([case(''a\\n'', ''b'', 3)]).']),
    yes_no(( c_read_cases(ExitTermFile, ExitTermCases),
             ExitTermCases == [case('a\n', 'b', 3)]
           ), Y14),
    check('a term carries an exit status', Y14, yes),
    atom_concat(Dir, '/exittext.pl', ExitTextFile),
    fixture(ExitTextFile,
            ['# input', 'bad', '# expected', 'error', '# exit 2',
             '# input', 'good', '# expected', 'ok']),
    yes_no(( c_read_cases(ExitTextFile, ExitTextCases),
             ExitTextCases == [case('bad\n', 'error', 2), case('good\n', 'ok')]
           ), Y15),
    check('a text block carries an exit status', Y15, yes),
    atom_concat(Dir, '/afterexit.pl', AfterExitFile),
    fixture(AfterExitFile,
            ['# input', 'x', '# expected', 'y', '# exit 2', 'stray']),
    yes_no(( catch(( c_read_cases(AfterExitFile, _), fail ),
                   error(codegen_error(cases_file, Diag2), _),
                   sub_atom(Diag2, _, _, _, 'after # exit'))
           ), Y16),
    check('content after # exit is refused', Y16, yes),
    atom_concat(Dir, '/badexit.pl', BadExitFile),
    fixture(BadExitFile,
            ['# input', 'x', '# expected', 'y', '# exit -1']),
    yes_no(( catch(( c_read_cases(BadExitFile, _), fail ),
                   error(codegen_error(cases_file, Diag3), _),
                   sub_atom(Diag3, _, _, _, 'non-negative'))
           ), Y17),
    check('a bad exit number is refused', Y17, yes).

%% ---- the command line --------------------------------------------------

cli :-
    section('cli'),
    cli_query("codegen_args(['s','o'], A), write(A)",
              ['args(s,none,none,o,no,no,[],[]']),
    cli_query("codegen_args(['s','--tests','c','o'], A), write(A)",
              ['args(s,c,none,o,no,no,[],[]']),
    cli_query("codegen_args(['s','--contract','k.txt','o'], A), write(A)",
              ['args(s,none,k.txt,o,no,no,[],[]']),
    cli_query("codegen_args(['s','--keep','k','o'], A), write(A)",
              ['args(s,none,none,o,no,no,[keep(dir(k))],[]']),
    cli_query("codegen_args(['s','--attempts','2','--timeout','500','o'], A), write(A)",
              ['attempts(2)', 'case_timeout(500)']),
    cli_query("codegen_args(['s','--cflags','-DANSWER_YES','o'], A), write(A)",
              ['cflags(-DANSWER_YES)']),
    cli_query("codegen_args(['s','--budget','15','o'], A), write(A)",
              ['budget(15)']),
    cli_query("codegen_args(['s','--analyze','o'], A), write(A)",
              ['analyze(yes)']),
    cli_query("codegen_args(['s','--key-env','MY_KEY','--temperature','0.2','--max-tokens','100','o'], A), write(A)",
              ['key_env(MY_KEY)', 'temperature(0.2)', 'max_tokens(100)']),
    cli_query("codegen_args(['--provider','openai','--model','deepseek-flash','--base-url','https://x','--effort','none','s','o'], A), write(A)",
              ['provider(openai)', 'model(deepseek-flash)',
               'base_url(https://x)', 'effort(none)']),
    cli_query("codegen_args(['s','--report','o'], A), write(A)",
              [',yes,no,']),
    cli_query("codegen_args(['s','--dry-run','o'], A), write(A)",
              [',no,yes,']),
    cli_query("( codegen_args(['s','--provider'], _) -> write(yes) ; write(no) )",
              ['no']),
    cli_query("( codegen_args(['s','--keep'], _) -> write(yes) ; write(no) )",
              ['no']),
    cli_query("( codegen_args(['s','--attempts','x'], _) -> write(yes) ; write(no) )",
              ['no']),
    cli_query("( codegen_args(['s','--timeout','x'], _) -> write(yes) ; write(no) )",
              ['no']),
    cli_query("( codegen_args(['s','--cflags'], _) -> write(yes) ; write(no) )",
              ['no']),
    cli_query("( codegen_args(['s','--key-env'], _) -> write(yes) ; write(no) )",
              ['no']),
    cli_query("( codegen_args(['s','--temperature','x'], _) -> write(yes) ; write(no) )",
              ['no']),
    cli_query("( codegen_args(['s','--temperature','-0.5'], _) -> write(yes) ; write(no) )",
              ['no']),
    cli_query("( codegen_args(['s','--max-tokens','0'], _) -> write(yes) ; write(no) )",
              ['no']),
    cli_query("( codegen_args(['s','--budget','0'], _) -> write(yes) ; write(no) )",
              ['no']),
    cli_query("( codegen_args(['s','--budget','x'], _) -> write(yes) ; write(no) )",
              ['no']),
    cli_query("( codegen_args(['s','--budget'], _) -> write(yes) ; write(no) )",
              ['no']),
    cli_query("( codegen_args(['s','o','x'], _) -> write(yes) ; write(no) )",
              ['no']),
    cli_query("codegen_report_reset, codegen_report(R), write(R)",
              ['report(0,0,0,0,0,0,0.0)']),
    cli_query("codegen_report(R), write(R)",
              ['report(0,0,0,0,0,0,0.0)']),
    cli_query("codegen_report_reset, codegen_report_print(yes)",
              ['0 call(s)', '0 cached']),
    cli_query("codegen_report_reset, codegen_report_calls(C), write(C)",
              ['[]']),
    cli_query("asserta((llm_chat(_M,_O,'int main(void) { return 0; }') :- nb_setval(llm_usage, json([prompt_tokens-10, completion_tokens-5, total_tokens-15, prompt_cache_hit_tokens-3, completion_tokens_details-json([reasoning_tokens-2])])), !)), codegen_c_compiled('a spec', _), codegen_report(report(1,10,5,2,3,15,S)), float(S), codegen_report_calls([call(_,10,5,2,3,15)]), write('USAGE-'), write(731)",
              ['USAGE-731']),
    cli_query("asserta((llm_chat(_M,_O,'int main(void) { return 0; }') :- nb_setval(llm_usage, json([input_tokens-10, output_tokens-5, cache_read_input_tokens-3, reasoning_tokens-2])), !)), codegen_c_compiled('a spec', _), codegen_report(report(1,10,5,2,3,15,S)), float(S), write('ANTHROPIC-USAGE-'), write(731)",
              ['ANTHROPIC-USAGE-731']),
    cli_query("asserta((llm_chat(_M,_O,'int main(void) { return 0; }') :- nb_setval(llm_usage, json([prompt_tokens-10, completion_tokens-5, total_tokens-15])), !)), codegen_c_compiled('a spec', _), codegen_report_print(yes), write('PRINT-'), write(731)",
              ['codegen call 1:', 'PRINT-731']),
    cli_query("( catch(codegen_obligations_for(s, '/no/such/contract', _), error(codegen_error(contract_file, _), _), true) -> write(yes) ; write(no) )",
              ['yes']).

%% ---- cflags in the generator ------------------------------------------

cflags :-
    section('cflags'),
    cflags_child_success,
    cflags_child_failure.

cflags_child_success :-
    format(atom(Args),
           "query \"use_module('coding/c/codegen.pl'), asserta((codegen_call(_P,_O,'int main(void) { return FOO; }') :- !)), codegen_c_from('a spec', [], [], [], [cflags('-DFOO=0')], _), write('CFLAGS-OK-'), write(731)\"",
           []),
    cocolog_out(Args, Codes),
    atom_codes(Text, Codes),
    has('the generated program builds with its flag', 'CFLAGS-OK-731', Text).

cflags_child_failure :-
    format(atom(Args),
           "query \"use_module('coding/c/codegen.pl'), asserta((codegen_call(_P,_O,'int main(void) { return FOO; }') :- !)), ( catch(codegen_c_from('a spec', [], [], [], [], _), error(codegen_error(compile_failed,_),_), true) -> write('CFLAGS-FAIL-'), write(731) ; write('CFLAGS-OTHER-'), write(731) )\"",
           []),
    cocolog_out(Args, Codes),
    atom_codes(Text, Codes),
    has('without its flag the generated program fails', 'CFLAGS-FAIL-731', Text).

%% ---- the C standard ---------------------------------------------------
%%
%% Each check compiles a program whose ANSWER is __STDC_VERSION__, and asks
%% for the number the edition must print: 199901 for c99, 202311 for c23,
%% 201710 for the default and for c18's alias. The number is not a pin on
%% clang's version -- it is what the STANDARD says the macro is -- so the
%% check moves only when cocolog's plumbing or the standard moves, never
%% when clang is upgraded. restrict is a hard error in C89 and valid in
%% C99, which is the one place the two editions cannot be confused.
%%
%% The generator's own path is checked through a child, as cflags is: a
%% child asserts its code reply, runs codegen_c_from with std(Edition), and
%% writes a word naming the verdict -- so what is proved is that std(_)
%% reaches c_compile_check, not only that the library can take an edition.

standard :-
    section('standard'),
    scratch(Dir),
    atom_concat(Dir, '/version.c', Version),
    fixture(Version, ['#include <stdio.h>',
                      'int main(void) {',
                      '#ifdef __STDC_VERSION__',
                      '    printf("%ld\\n", (long)__STDC_VERSION__);',
                      '#else',
                      '    puts("none");',
                      '#endif',
                      '    return 0;',
                      '}']),
    standard_case(Dir, Version, c99, '199901'),
    standard_case(Dir, Version, c11, '201112'),
    standard_case(Dir, Version, c17, '201710'),
    standard_case(Dir, Version, c23, '202311'),
    %% an alias compiles as the edition it names, and SAYS that edition:
    %% c18 is c17 and c2x is c23, so the report and the prompt agree.
    standard_case(Dir, Version, c18, '201710', c17),
    standard_case(Dir, Version, c2x, '202311', c23),
    standard_case(Dir, Version, c89, 'none'),
    standard_default(Dir, Version),
    standard_restrict(Dir),
    standard_refused(Dir, Version),
    standard_generator(Dir, c99, 'STD-OK-c99'),
    standard_generator(Dir, c23, 'STD-OK-c23'),
    standard_generator_default(Dir),
    standard_generator_refused(Dir).

standard_case(Dir, Version, Std, Want) :-
    standard_case(Dir, Version, Std, Want, Std).

standard_case(Dir, Version, Std, Want, Says) :-
    format(atom(Cases), '~w/~w.cases.txt', [Dir, Std]),
    fixture(Cases, ['# input', '# expected', Want]),
    standard_check(Version, Cases, Std, Text, Exit),
    format(atom(Label), '~w prints ~w', [Std, Want]),
    check(Label, Exit, 0),
    format(atom(SaysAtom), 'compiles as ~w', [Says]),
    has(SaysAtom, SaysAtom, Text).

standard_default(Dir, Version) :-
    atom_concat(Dir, '/default.cases.txt', Cases),
    fixture(Cases, ['# input', '# expected', '201710']),
    check_with_cases(Version, Cases, Text, Exit),
    check('with no --std the default is C17', Exit, 0),
    has('and the default says so', 'compiles as c17', Text).

standard_restrict(Dir) :-
    atom_concat(Dir, '/restrict.c', Restrict),
    fixture(Restrict, ['int main(void) {',
                       '    const char *restrict p = "x";',
                       '    return p[0] == 120 ? 0 : 1;',
                       '}']),
    standard_check(Restrict, none, c89, Text89, Exit89),
    check('restrict is a compile failure in C89', Exit89, 1),
    has('and the failure is named', 'COMPILE FAILED', Text89),
    standard_check(Restrict, none, c99, _Text99, Exit99),
    check('and compiles in C99', Exit99, 0).

standard_refused(_Dir, Version) :-
    standard_check(Version, none, c19, Text, Exit),
    check('an edition clang does not know exits 1', Exit, 1),
    has('and names the editions it takes',
        'c89, c99, c11, c17 or c23', Text).

standard_generator(_Dir, Std, Want) :-
    format(atom(Args),
           "query \"use_module('coding/c/codegen.pl'), asserta((codegen_call(_,_,'#include <stdio.h>\\nint main(void) {\\n#ifdef __STDC_VERSION__\\n  printf(\\\"%ld\\\\n\\\", (long)__STDC_VERSION__);\\n#else\\n  puts(\\\"none\\\");\\n#endif\\n  return 0;\\n}\\n') :- !)), codegen_c_from('a spec', [], [case('', '~w')], [], [std(~w)], _), write('~w')\"",
           [standard_value(Std), Std, Want]),
    cocolog_out(Args, Codes),
    atom_codes(Text, Codes),
    format(atom(Label), 'the generator compiles its reply as ~w, and it runs', [Std]),
    has(Label, Want, Text).

standard_value(c99, '199901').
standard_value(c23, '202311').

standard_generator_default(Dir) :-
    _ = Dir,
    format(atom(Args),
           "query \"use_module('coding/c/codegen.pl'), asserta((codegen_call(_,_,'#include <stdio.h>\\nint main(void) {\\n#ifdef __STDC_VERSION__\\n  printf(\\\"%ld\\\\n\\\", (long)__STDC_VERSION__);\\n#else\\n  puts(\\\"none\\\");\\n#endif\\n  return 0;\\n}\\n') :- !)), codegen_c_from('a spec', [], [case('', '201710')], [], [], _), write('STD-DEFAULT-OK')\"",
           []),
    cocolog_out(Args, Codes),
    atom_codes(Text, Codes),
    has('with no std(_) the generator compiles as C17', 'STD-DEFAULT-OK', Text).

standard_generator_refused(Dir) :-
    _ = Dir,
    format(atom(Args),
           "query \"use_module('coding/c/codegen.pl'), ( catch(codegen_c_from('a spec', [], [], [], [std(c19)], _), error(codegen_error(std,_),_), true) -> write('STD-REFUSED-OK') ; write('STD-REFUSED-NO') )\"",
           []),
    cocolog_out(Args, Codes),
    atom_codes(Text, Codes),
    has('the generator refuses an unknown edition before any call', 'STD-REFUSED-OK', Text).

standard_check(File, Cases, Std, Text, Exit) :-
    (   Cases == none
    ->  format(atom(Args), "-s coding/c/check.pl -- ~w --std ~w", [File, Std])
    ;   format(atom(Args),
               "-s coding/c/check.pl -- ~w --tests ~w --std ~w",
               [File, Cases, Std])
    ),
    cocolog_run(Args, Text, Exit).

%% ---- analysis in the generator ----------------------------------------

analyze_gen :-
    section('analyze'),
    analyze_child_stop,
    analyze_child_pass.

analyze_child_stop :-
    format(atom(Args),
           "query \"use_module('coding/c/codegen.pl'), asserta((codegen_call(_,_,'int main(void) { int *p = 0; return *p; }') :- !)), ( catch(codegen_c_from('a spec', [], [], [], [analyze(yes), attempts(1)], _), error(codegen_error(analyze_failed,_),_), true) -> write('ANALYZE-STOP-'), write(731) ; write('ANALYZE-OTHER-'), write(731) )\"",
           []),
    cocolog_out(Args, Codes),
    atom_codes(Text, Codes),
    has('the analyzer stops a generated program', 'ANALYZE-STOP-731', Text).

analyze_child_pass :-
    format(atom(Args),
           "query \"use_module('coding/c/codegen.pl'), asserta((codegen_call(_,_,'int main(void) { int *p = 0; return *p; }') :- !)), codegen_c_from('a spec', [], [], [], [attempts(1)], _), write('ANALYZE-PASS-'), write(731)\"",
           []),
    cocolog_out(Args, Codes),
    atom_codes(Text, Codes),
    has('without the flag the program is accepted', 'ANALYZE-PASS-731', Text).

%% ---- the token budget ------------------------------------------------

budget :-
    section('budget'),
    budget_child_stop,
    budget_child_pass.

budget_child_stop :-
    format(atom(Args),
           "query \"use_module('coding/c/codegen.pl'), asserta((llm_chat(_,_,'int main(void) { return missing; }') :- nb_setval(llm_usage, json([prompt_tokens-10, completion_tokens-5, total_tokens-15])), !)), ( catch(codegen_c_from('a spec', [], [], [], [budget(15), attempts(3)], _), error(codegen_error(budget_exceeded,_),_), true) -> write('BUDGET-STOP-'), write(731) ; write('BUDGET-OTHER-'), write(731) ), codegen_report(report(C,_,_,_,_,_,_)), write('BUDGET-CALLS-'), write(C), nl\"",
           []),
    cocolog_out(Args, Codes),
    atom_codes(Text, Codes),
    has('the budget stops before a repair', 'BUDGET-STOP-731', Text),
    has('the budget stops after one call', 'BUDGET-CALLS-1', Text).

budget_child_pass :-
    format(atom(Args),
           "query \"use_module('coding/c/codegen.pl'), asserta((llm_chat(_,_,'int main(void) { return 0; }') :- nb_setval(llm_usage, json([prompt_tokens-10, completion_tokens-5, total_tokens-15])), !)), codegen_c_from('a spec', [], [], [], [budget(1)], _), write('BUDGET-PASS-'), write(731)\"",
           []),
    cocolog_out(Args, Codes),
    atom_codes(Text, Codes),
    has('a passing first call ignores the budget', 'BUDGET-PASS-731', Text).

%% ---- keeping the attempts ---------------------------------------------

keep :-
    section('keep'),
    scratch(Dir),
    atom_concat(Dir, '/logs', KeepDir),
    keep_child_success(KeepDir),
    keep_has(KeepDir, 'attempt-1.prompt.txt', 'a spec'),
    keep_has(KeepDir, 'attempt-1.c', 'missing'),
    keep_has(KeepDir, 'attempt-1.diag.txt', 'COMPILE FAILED'),
    keep_has(KeepDir, 'attempt-2.c', 'return 0'),
    keep_absent(KeepDir, 'attempt-2.diag.txt'),
    scratch(Dir2),
    atom_concat(Dir2, '/logs', KeepDir2),
    keep_child_failure(KeepDir2),
    keep_has(KeepDir2, 'attempt-3.diag.txt', 'COMPILE FAILED'),
    keep_absent(KeepDir2, 'attempt-4.prompt.txt'),
    keep_child_attempts(2).

keep_child_success(Dir) :-
    format(atom(Args),
           "query \"use_module('coding/c/codegen.pl'), nb_setval(keep_calls,0), asserta((codegen_call(_P,_O,C) :- nb_getval(keep_calls,N0), N1 is N0+1, nb_setval(keep_calls,N1), (N1 =:= 1 -> C = 'int main(void) { return missing; }' ; C = 'int main(void) { return 0; }'), !)), codegen_c_from('a spec', [], [], [], [keep(dir('~w'))], _), write('KEEP-SUCCESS-'), write(731)\"",
           [Dir]),
    cocolog_out(Args, Codes),
    atom_codes(Text, Codes),
    has('the keeping run succeeds', 'KEEP-SUCCESS-731', Text).

keep_child_failure(Dir) :-
    format(atom(Args),
           "query \"use_module('coding/c/codegen.pl'), asserta((codegen_call(_P,_O,'int main(void) { return missing; }') :- !)), ( catch(codegen_c_from('a spec', [], [], [], [keep(dir('~w'))], _), error(codegen_error(compile_failed,_),_), true) -> write('KEEP-FAILED-'), write(731) ; write('KEEP-OTHER-'), write(731) )\"",
           [Dir]),
    cocolog_out(Args, Codes),
    atom_codes(Text, Codes),
    has('the keeping run refuses', 'KEEP-FAILED-731', Text).

keep_child_attempts(Count) :-
    format(atom(Args),
           "query \"use_module('coding/c/codegen.pl'), nb_setval(keep_calls,0), asserta((codegen_call(_P,_O,'int main(void) { return missing; }') :- nb_getval(keep_calls,N0), N1 is N0+1, nb_setval(keep_calls,N1), !)), catch(codegen_c_from('a spec', [], [], [], [attempts(2)], _), error(codegen_error(compile_failed,_),_), true), nb_getval(keep_calls,C), write('CALLS-731-'), write(C), nl\"",
           []),
    cocolog_out(Args, Codes),
    atom_codes(Text, Codes),
    format(atom(Needle), 'CALLS-731-~w', [Count]),
    has('the attempts option stops at its count', Needle, Text).

keep_has(Dir, Name, Fragment) :-
    atom_concat(Dir, '/', Prefix),
    atom_concat(Prefix, Name, File),
    (   catch(read_file_to_codes(File, Codes), _, fail)
    ->  atom_codes(Text, Codes),
        (   sub_atom(Text, _, _, _, Fragment)
        ->  Result = yes
        ;   Result = no
        )
    ;   Result = missing
    ),
    format(atom(Label), '~w holds ~s', [Name, Fragment]),
    check(Label, Result, yes).

keep_absent(Dir, Name) :-
    atom_concat(Dir, '/', Prefix),
    atom_concat(Prefix, Name, File),
    (   catch(read_file_to_codes(File, _), _, fail)
    ->  Result = present
    ;   Result = absent
    ),
    format(atom(Label), '~w is not written', [Name]),
    check(Label, Result, absent).

%% ---- the dry run -------------------------------------------------------

dry_run :-
    section('dry run'),
    scratch(Dir),
    atom_concat(Dir, '/sum.txt', SpecFile),
    fixture(SpecFile,
            ['Write a complete C17 program. It reads integers. It prints the sum of all even integers.']),
    atom_concat(Dir, '/contract.txt', ContractFile),
    fixture(ContractFile,
            ['Every program has an input.',
             'Every program has an output.',
             'Balanced reads the line.',
             'Every line has a bracket.']),
    atom_concat(Dir, '/bad_contract.txt', BadContract),
    fixture(BadContract,
            ['The quick brown fox jumps over the lazy dog.']),
    atom_concat(Dir, '/never.c', OutFile),
    format(atom(Args1), "-s coding/c/run.pl -- ~w --dry-run ~w",
           [SpecFile, OutFile]),
    cocolog_run(Args1, Text1, Exit1),
    check('a dry run exits 0', Exit1, 0),
    has('the dry run carries the requirement', 'sum of all even integers', Text1),
    has('the dry run carries the keyword obligation',
        'Only even integers contribute', Text1),
    (   catch(read_file_to_codes(OutFile, _), _, fail)
    ->  Wrote = yes
    ;   Wrote = no
    ),
    check('a dry run writes no program', Wrote, no),
    format(atom(Args2), "-s coding/c/run.pl -- ~w --contract ~w --dry-run",
           [SpecFile, ContractFile]),
    cocolog_run(Args2, Text2, Exit2),
    check('a contract dry run exits 0', Exit2, 0),
    has('the contract dry run carries its obligation',
        'Track bracket kind', Text2),
    format(atom(Args3), "-s coding/c/run.pl -- ~w --contract ~w --dry-run",
           [SpecFile, BadContract]),
    cocolog_run(Args3, _Text3, Exit3),
    check('a bad contract fails before a prompt', Exit3, 1),
    format(atom(Args4), "-s coding/c/run.pl -- ~w --tests ~w --dry-run",
           [SpecFile, '/no/such/cases']),
    cocolog_run(Args4, Text4, Exit4),
    check('a dry run ignores the tests file', Exit4, 0),
    has('the dry run still prints a prompt',
        'Write a complete C17 program', Text4),
    format(atom(Args5), "-s coding/c/run.pl -- ~w --auto-tests --dry-run",
           [SpecFile]),
    cocolog_run(Args5, Text5, Exit5),
    check('an auto-tests dry run exits 0', Exit5, 0),
    has('the auto-tests dry run asks for cases', 'black-box test cases', Text5).

%% ---- cases from the model ---------------------------------------------

auto_cases :-
    section('auto cases'),
    auto_cases_child,
    auto_cases_provider,
    auto_cases_reject,
    auto_cases_refused,
    cli_query("codegen_args(['s','--auto-tests','--cases-effort','none','o'], A), write(A)",
              ['args(s,auto,none,o,no,no,[cases_effort(none)],[])']),
    cli_query("codegen_args(['s','--auto-tests','--verify-model','m','o'], A), write(A)",
              ['args(s,auto,none,o,no,no,[verify_model(m)],[])']),
    cli_query("codegen_args(['s','--auto-tests','o'], A), write(A)",
              ['args(s,auto,none,o,no,no,[],[])']),
    cli_query("codegen_args(['s','--auto-tests','--verify-provider','anthropic','--verify-base-url','u','--verify-key-env','K','o'], args(_,_,_,_,_,_,Run,_)), memberchk(verify_provider(anthropic), Run), memberchk(verify_base_url(u), Run), memberchk(verify_key_env(K), Run), write('VERIFY-ARGS-'), write(731)",
              ['VERIFY-ARGS-731']),
    cli_query("codegen_verify_settings([], high, verify(auto,auto,none,none), Ref, P, M), write('SET-'), write(P), write('-'), write(M), ( memberchk(model('claude-opus-5-5'), Ref) -> write('-ok') ; write('-no') )",
              ['SET-anthropic-claude-opus-5-5-ok']),
    cli_query("codegen_verify_settings([provider(openai), model('deepseek-flash'), base_url('x')], high, verify(auto,auto,none,none), Ref, P, M), write('DEEP-'), write(P), write('-'), write(M), ( memberchk(base_url(x), Ref) -> write('-ok') ; write('-no') )",
              ['DEEP-openai-deepseek-reasoner-ok']),
    cli_query("codegen_verify_settings([provider(openai), model('deepseek-flash'), base_url('main')], high, verify(anthropic,'deepseek-reasoner','ref','ANTHROPIC_AUTH_TOKEN'), Ref, P, M), write('PROV-'), write(P), write('-'), write(M), memberchk(provider(anthropic), Ref), memberchk(base_url(ref), Ref), memberchk(key_env('ANTHROPIC_AUTH_TOKEN'), Ref), write('-ok')",
              ['PROV-anthropic-deepseek-reasoner-ok']),
    cli_query("codegen_verify_settings([], high, verify(auto,custom,none,none), _, _, M), write(M)",
              ['custom']),
    cli_query("asserta((llm_chat(_, Options, '# input\\n1\\n# expected\\n1\\n') :- member(effort(low), Options), !)), codegen_cases('a spec', _), write('CASE-EFFORT-'), write(731)",
              ['CASE-EFFORT-731']),
    cli_query("asserta((llm_chat(_, Options, '# input\\n1\\n# expected\\n1\\n') :- member(effort(none), Options), !)), codegen_cases('a spec', [effort(high)], none, _), write('CASE-EFFORT-NONE-'), write(731)",
              ['CASE-EFFORT-NONE-731']).

auto_cases_child :-
    Goal = "asserta((llm_chat(Messages, Options, '#include <stdio.h>\\nint main(void){int c;while((c=getchar())!=EOF)putchar(c);return 0;}\\n') :- memberchk(model('claude-sonnet-4-5'), Options), member(msg(system, S), Messages), sub_atom(S, _, _, _, 'C17 programmer'), \\+ sub_atom(S, _, _, _, 'reference implementation'), !)), asserta((llm_chat(Messages, Options, '#include <stdio.h>\\nint main(void){int c;while((c=getchar())!=EOF)putchar(c);return 0;}\\n') :- memberchk(model('claude-opus-5-5'), Options), member(msg(system, S), Messages), sub_atom(S, _, _, _, 'reference implementation'), !)), asserta((llm_chat(Messages, _, '# input\\nabc\\n# expected\\nabc\\n# input\\n# expected\\n') :- member(msg(system, S), Messages), sub_atom(S, _, _, _, 'black-box test cases'), !)), codegen_c_tested('Copy standard input to standard output.', auto, _), codegen_report(report(Calls, _, _, _, _, _, _)), write('AUTO-CALLS-'), write(Calls), nl",
    cli_query(Goal, ['AUTO-CALLS-3']).

auto_cases_provider :-
    Goal = "asserta((llm_chat(Messages, Options, '#include <stdio.h>\\nint main(void){int c;while((c=getchar())!=EOF)putchar(c);return 0;}\\n') :- memberchk(provider(openai), Options), memberchk(model('deepseek-flash'), Options), member(msg(system, S), Messages), sub_atom(S, _, _, _, 'C17 programmer'), \\+ sub_atom(S, _, _, _, 'reference implementation'), !)), asserta((llm_chat(Messages, Options, '#include <stdio.h>\\nint main(void){int c;while((c=getchar())!=EOF)putchar(c);return 0;}\\n') :- memberchk(provider(anthropic), Options), memberchk(model('deepseek-reasoner'), Options), member(msg(system, S), Messages), sub_atom(S, _, _, _, 'reference implementation'), !)), asserta((llm_chat(Messages, _, '# input\\nabc\\n# expected\\nabc\\n# input\\n# expected\\n') :- member(msg(system, S), Messages), sub_atom(S, _, _, _, 'black-box test cases'), !)), codegen_c_from('Copy standard input to standard output.', [], auto, [provider(openai), model('deepseek-flash'), base_url('https://main'), temperature(0)], [verify_provider(anthropic), verify_model('deepseek-reasoner'), verify_base_url('https://ref'), verify_key_env('ANTHROPIC_AUTH_TOKEN')], _), codegen_report(report(Calls, _, _, _, _, _, _)), write('AUTO-PROVIDER-'), write(Calls), nl",
    cli_query(Goal, ['AUTO-PROVIDER-3']).

auto_cases_reject :-
    Goal = "asserta((llm_chat(_, _, '#include <stdio.h>\\nint main(void){putchar(51);putchar(10);return 0;}\\n') :- !)), asserta((llm_chat(Messages, _, '#include <stdio.h>\\nint main(void){putchar(51);putchar(10);return 0;}\\n') :- member(msg(system, S), Messages), sub_atom(S, _, _, _, 'reference implementation'), !)), asserta((llm_chat(Messages, _, '# input\\n1 2\\n# expected\\n4\\n') :- member(msg(system, S), Messages), sub_atom(S, _, _, _, 'black-box test cases'), !)), ( catch(codegen_c_tested('Read two integers. Print their sum.', auto, _), error(codegen_error(cases_auto, _), _), true) -> write('AUTO-REJECT-'), write(731) ; write('AUTO-OTHER-'), write(731) )",
    cli_query(Goal, ['AUTO-REJECT-731']).

auto_cases_refused :-
    cli_query("asserta((llm_chat(_,_, 'no cases here') :- !)), ( catch(codegen_cases('a spec', _), error(codegen_error(Kind, _), _), true) -> write(Kind) ; write(none) )",
              ['cases_auto']).

%% ---- the cocolog generator --------------------------------------------

cocolog :-
    section('cocolog'),
    cocolog_cli_query('the guide names the one namespace',
                      "cocolog_skill_text(T), ( sub_atom(T, _, _, _, 'one namespace') -> write('COCO-SKILL-'), write(731) ; write('COCO-SKILL-NO-'), write(731) )",
                      ['COCO-SKILL-731']),
    cocolog_cli_query('a program that prints 55 is accepted',
                      "asserta((llm_chat(_,_, 'main :- writeln(55).') :- !)), codegen_cocolog_checked('Print 55.', _), write('COCO-CHECK-'), write(731)",
                      ['COCO-CHECK-731']),
    cocolog_cli_query('a failed run is repaired',
                      "nb_setval(coco_calls,0), asserta((llm_chat(_,_,C) :- nb_getval(coco_calls,N), ( N =:= 0 -> C = 'main :- missing.' ; C = 'main :- writeln(ok).' ), N1 is N+1, nb_setval(coco_calls,N1), !)), codegen_cocolog_checked('Print ok.', _), codegen_report(report(C,_,_,_,_,_,_)), write('COCO-REPAIR-'), write(C), write(731)",
                      ['COCO-REPAIR-2']),
    cocolog_cli_query('the argument parser reads the flags',
                      "cocolog_args(['s','--goal','main','--attempts','2','--timeout','1000','o'], args(s,main,o,_,_,Run,_)), memberchk(attempts(2), Run), memberchk(timeout(1000), Run), write('COCO-ARGS-'), write(731)",
                      ['COCO-ARGS-731']),
    cocolog_cli_query('no-skill uses the generic prompt',
                      "cocolog_args(['s','--no-skill','o'], args(s,_,_,_,_,Run,_)), memberchk(skill(no), Run), cocolog_no_skill_prompt(P), sub_atom(P, _, _, _, 'cocolog programmer'), write('COCO-NOSKILL-'), write(731)",
                      ['COCO-NOSKILL-731']),
    cocolog_cli_query('a matching expect is accepted',
                      "tmp_file(coco_expect, F), atom_codes('ok\\n', Cs), write_file_from_codes(F, Cs), asserta((llm_chat(_,_, 'main :- writeln(ok).') :- !)), codegen_cocolog_from('Print ok.', main, [], [expect(F)], _), delete_file(F), write('COCO-EXPECT-'), write(731)",
                      ['COCO-EXPECT-731']),
    cocolog_cli_query('a missing guide is refused',
                      "( catch(cocolog_skill_text('/no/such/guide', _), error(codegen_error(skill_file,_),_), true) -> write('COCO-NOGUIDE-'), write(731) ; write('COCO-NOGUIDE-NO-'), write(731) )",
                      ['COCO-NOGUIDE-731']),
    cocolog_check_query('a missing spec is diagnosed',
                        "( catch(cocolog_main('/no/such/spec.txt', main, none, no, no, [], []), error(codegen_error(spec_file,_),_), true) -> write('COCO-SPEC-'), write(731) ; write('COCO-SPEC-NO-'), write(731) )",
                        'COCO-SPEC-731'),
    cocolog_check_query('an unreadable expect is refused before a call',
                        "nb_setval(coco_calls,0), asserta((llm_chat(_,_,_) :- nb_getval(coco_calls,N), N1 is N+1, nb_setval(coco_calls,N1), fail)), ( catch(codegen_cocolog_from('Print ok.', main, [], [expect('/no/such/expected.txt')], _), error(codegen_error(expect_file,_),_), true) -> nb_getval(coco_calls,C), write('COCO-EXPECT-PRE-'), write(C), write(731) ; write('COCO-EXPECT-PRE-NO-'), write(731) )",
                        'COCO-EXPECT-PRE-0'),
    cocolog_check_query('an unwritable output is diagnosed',
                        "( catch(cocolog_write_output('/no/such/dir/out.pl', 'main :- true.'), error(codegen_error(output_file,_),_), true) -> write('COCO-OUT-'), write(731) ; write('COCO-OUT-NO-'), write(731) )",
                        'COCO-OUT-731'),
    cocolog_goal,
    cocolog_keep,
    cocolog_budget,
    cocolog_mismatch,
    cocolog_warning,
    cocolog_stdout_warning,
    cocolog_flood,
    cocolog_usage,
    cocolog_missing_key.

cocolog_check_query(Label, Goal, Needle) :-
    format(atom(Args),
           "query \"use_module('coding/cocolog/codegen.pl'), ~s\"",
           [Goal]),
    cocolog_out(Args, Codes),
    atom_codes(Text, Codes),
    has(Label, Needle, Text).

cocolog_missing_key :-
    cocolog(C),
    format(atom(Cmd),
           'env -u CODING_ENDPOINT_KEY_ENV "~s" -s coding/cocolog/run.pl -- coding/cocolog/examples/html_template/spec.txt --no-skill /tmp/coco_key.pl 2>&1',
           [C]),
    shell(Cmd, Text, Exit),
    check('a missing key exits one', Exit, 1),
    has('a missing key is a codegen error', 'codegen: llm_error(no_key', Text).

cocolog_goal :-
    cocolog_check_query('a named goal reaches the prompt and the run',
        "asserta((llm_chat(Messages, _, 'go :- writeln(go).') :- member(msg(user, P), Messages), sub_atom(P, _, _, _, 'prove go'), !)), codegen_cocolog_from('Print go.', go, [], [attempts(1)], _), write('COCO-GOAL-'), write(731)",
        'COCO-GOAL-731').

cocolog_keep :-
    scratch(Dir0),
    format(atom(Goal),
        "Dir = '~w/keep', asserta((llm_chat(_,_, 'main :- writeln(kept).') :- !)), codegen_cocolog_from('Print kept.', main, [], [keep(dir(Dir)), attempts(1)], _), atom_concat(Dir, '/attempt-1.pl', F), ( exists_file(F) -> read_file_to_codes(F, Cs), atom_codes(T, Cs), sub_atom(T, _, _, _, 'writeln(kept)'), write('COCO-KEEP-'), write(731) ; write('COCO-KEEP-NO') )",
        [Dir0]),
    cocolog_check_query('--keep writes the attempt it kept', Goal, 'COCO-KEEP-731').

cocolog_budget :-
    cocolog_check_query('the budget stops before a repair',
        "nb_setval(coco_calls,0), asserta((llm_chat(_,_, 'main :- missing.') :- nb_getval(coco_calls,N), N1 is N+1, nb_setval(coco_calls,N1), nb_setval(llm_usage, json([prompt_tokens-10, completion_tokens-5, total_tokens-15])), !)), ( catch(codegen_cocolog_from('Fail.', main, [], [budget(1), attempts(3)], _), error(codegen_error(budget_exceeded,_),_), true) -> nb_getval(coco_calls,C), write('COCO-BUDGET-'), write(C), write(731) ; write('COCO-BUDGET-NO') )",
        'COCO-BUDGET-1').

cocolog_mismatch :-
    cocolog_check_query('an output mismatch is repaired',
        "tmp_file(coco_expect, F), atom_codes('ok\\n', Cs), write_file_from_codes(F, Cs), nb_setval(coco_calls,0), asserta((llm_chat(_,_,C) :- nb_getval(coco_calls,N), ( N =:= 0 -> C = 'main :- writeln(no).' ; C = 'main :- writeln(ok).' ), N1 is N+1, nb_setval(coco_calls,N1), !)), codegen_cocolog_from('Print ok.', main, [], [expect(F)], _), delete_file(F), nb_getval(coco_calls,C), write('COCO-MISMATCH-'), write(C), write(731)",
        'COCO-MISMATCH-2').

cocolog_flood :-
    cocolog_check_query('a program that floods its standard error is stopped at 4 MB (3.1.0: each byte of it was read)',
        "cocolog_check('main :- numlist(1, 900000, L), write(user_error, L).', main, 20000, none, 'CODING_ENDPOINT_KEY_ENV', V), ( V = fail(D), sub_atom(D, _, _, _, 'wrote more than 4 MB') -> write('COCO-FLOOD-'), write(731) ; write('COCO-FLOOD-NO') )",
        'COCO-FLOOD-731').

cocolog_warning :-
    cocolog_check_query('a load warning is refused',
        "atom_codes('main :- writeln(ok).\\np(X) :- true.\\n', Cs), atom_codes(Code, Cs), cocolog_check(Code, main, 3000, none, 'CODING_ENDPOINT_KEY_ENV', V), ( V = fail(D), sub_atom(D, _, _, _, 'printed a load diagnostic') -> write('COCO-WARN-'), write(731) ; write('COCO-WARN-NO') )",
        'COCO-WARN-731').

cocolog_stdout_warning :-
    cocolog_check_query('a Warning: line on standard output is accepted',
        "atom_codes('main :- atom_codes(A, [87,97,114,110,105,110,103,58,32,100,97,116,97]), write(A), nl.\\n', Cs), atom_codes(Code, Cs), cocolog_check(Code, main, 3000, none, 'CODING_ENDPOINT_KEY_ENV', ok), write('COCO-STDOUT-WARN-'), write(731)",
        'COCO-STDOUT-WARN-731').

cocolog_usage :-
    cocolog_run('-s coding/cocolog/run.pl', Text, Exit),
    check('the cocolog generator usage is an error', Exit, 1),
    has('the cocolog generator usage is printed', 'usage:', Text).

%% ---- the temporary directory ------------------------------------------

cleanup :-
    section('cleanup'),
    scratch(Dir),
    atom_concat(Dir, '/target', Target),
    make_directory(Target),
    atom_concat(Target, '/keep.txt', Keep),
    fixture(Keep, ['keep']),
    atom_concat(Dir, '/work', Work),
    make_directory(Work),
    atom_concat(Work, '/link', Link),
    atom_concat('ln -s ', Target, Ln0),
    atom_concat(Ln0, ' ', Ln1),
    atom_concat(Ln1, Link, Ln),
    shell(Ln, _, 0),
    c_clean_dir(Work),
    (   exists_file(Keep)
    ->  Kept = true
    ;   Kept = false
    ),
    check('a symlink in a temporary directory does not delete its target',
          Kept, true),
    catch(delete_file(Keep), _, true),
    catch(delete_directory(Target), _, true).

%% ---- the generator entries -------------------------------------------

entries :-
    section('generator entries'),
    entry_module(c, 'coding/c/codegen.pl'),
    entry_module(cocolog, 'coding/cocolog/codegen.pl'),
    entry_module(python, 'coding/python/codegen.pl'),
    entry_program(c, 'coding/c/run.pl'),
    entry_program(cocolog, 'coding/cocolog/run.pl'),
    entry_program(python, 'coding/python/run.pl').

entry_module(Name, File) :-
    format(atom(Args),
           "query \"use_module('~w'), ( current_predicate(main/0) -> write('MAIN-YES') ; write('MAIN-NO') )\"",
           [File]),
    cocolog_out(Args, Codes),
    atom_codes(Text, Codes),
    format(atom(Label), 'the ~w generator module keeps no main/0', [Name]),
    has(Label, 'MAIN-NO', Text).

entry_program(Name, File) :-
    format(atom(Args),
           "query \"use_module('~w'), findall(B, clause(main, B), Bs), length(Bs, N), write('MAIN-'), write(N)\"",
           [File]),
    cocolog_out(Args, Codes),
    atom_codes(Text, Codes),
    format(atom(Label), 'the ~w entry owns exactly one main/0', [Name]),
    has(Label, 'MAIN-1', Text).

%% ---- the Python tool --------------------------------------------------

python_tool :-
    section('python tool'),
    scratch(Dir),
    atom_concat(Dir, '/spec.txt', Spec),
    fixture(Spec, ['print(1)']),
    cocolog(C),
    format(atom(Cmd1),
           'env -u CODING_ENDPOINT_KEY_ENV "~s" -s coding/python/run.pl -- ~w /tmp/coco_py.py 2>&1',
           [C, Spec]),
    shell(Cmd1, Text1, Exit1),
    check('a missing Python key exits one', Exit1, 1),
    has('a missing Python key is a codegen error',
        'codegen: llm_error(no_key', Text1),
    format(atom(Cmd2),
           'env -u CODING_ENDPOINT_KEY_ENV "~s" -s coding/python/run.pl -- ~w --expect /no/such/expected /tmp/coco_py.py 2>&1',
           [C, Spec]),
    shell(Cmd2, Text2, Exit2),
    check('an unreadable Python expect exits one', Exit2, 1),
    has('an unreadable Python expect is refused before a call',
        'codegen: expect_file', Text2).

%% The mode `guarded', for a request that names tests: a reply that shows a
%% test and runs none is refused, and one that runs its tests, in any of the
%% ways a Python file does, is taken (3.1.0: no request was read as one that
%% names tests, so each reply was taken). `tested' leaves the tests to the
%% caller's command. The model is a stub that gives the reply.
python_guarded :-
    section('python guarded mode'),
    (   shell('command -v python3', _, 0)
    ->  py_guarded
    ;   format("     (skipped: no python3 on the path)~n", [])
    ).

py_guarded :-
    Tests = 'Write is_even(n) in Python and add tests.',
    findall(Name-[Tests, guarded, none, Text]-Want, ( py_reply(Name, Want, Lines), py_source(0, Lines, Text) ), Guarded),
    py_reply('a unittest class that nobody runs', _, Class),
    py_source(0, Class, Right), py_source(1, Class, Wrong),
    Command = 'python3 -m unittest -q program',
    Own = 'python3 -c "import program; program.T(\'test_two\').debug()"',
    append(Guarded, ['the class nobody runs, for a request that names no tests'-['Write is_even(n) in Python.', guarded, none, Right]-ok,
                     'the class nobody runs, run by the --tests command'-[Tests, tested, Command, Right]-ok,
                     'and a function that its tests find wrong'-[Tests, tested, Command, Wrong]-run,
                     'run by a command that is no test runner (3.1.0: refused, as not run)'-[Tests, tested, Own, Right]-ok,
                     'and the function found wrong by it'-[Tests, tested, Own, Wrong]-run,
                     'a --tests command in the mode plain (3.1.0: it was not run)'-[Tests, plain, Own, Wrong]-run,
                     'and one in the mode guarded'-[Tests, guarded, Own, Wrong]-run,
                     'the right function there'-[Tests, plain, Own, Right]-ok], Asked),
    findall(L, ( member(_-Ask0-_, Asked), format(atom(L), 'reply(~q).', [Ask0]) ), Facts),
    append([':- use_module(\'coding/python/codegen.pl\').',
            ':- dynamic now/1.',
            'main :- asserta((llm_chat(_, _, Code) :- now(Code), !)),',
            '    forall(reply([Spec, M, T, Code]),',
            '           ( retractall(now(_)), assertz(now(Code)),',
            '             (   catch(codegen_python_from(Spec, [], [goal(is_even), attempts(1), verified(M), tests(T)], _), error(codegen_error(K, _), _), true)',
            '             ->  ( var(K) -> V = ok ; V = K ) ; V = failed ),',
            '             writeq(verdict(V)), nl )),',
            '    forall(member(S, [\'Write is_even(n) and add tests.\', \'tests\', \'Write a pytest test.\', \'Write a contest ranking with the latest entry.\']),',
            '           ( ( codegen_request_tests_cue(S) -> C = yes ; C = no ), writeq(cue(C)), nl )).'], Facts, Program),
    scratch(Dir),
    atom_concat(Dir, '/ask.pl', Ask),
    fixture(Ask, Program),
    atom_concat(Dir, '/tmp', Tmp), make_directory(Tmp),
    format(atom(Args), '-s ~w 2>&1', [Ask]),
    ( getenv('TMPDIR', Old) -> true ; Old = '' ),
    setenv('TMPDIR', Tmp),
    cocolog_run(Args, Said, _),
    ( Old == '' -> unsetenv('TMPDIR') ; setenv('TMPDIR', Old) ),
    atomic_list_concat(SaidLines, '\n', Said),
    findall(T, ( member(SL, SaidLines), catch(term_to_atom(T, SL), _, fail), compound(T) ), Terms),
    findall(C, member(cue(C), Terms), Cues),
    check('a request that names tests is read so, and a contest is no test', Cues, [yes, yes, yes, no]),
    findall(V, member(verdict(V), Terms), Vs),
    forall(nth1(I, Asked, Name-_-Want),
           ( ( nth1(I, Vs, Got) -> true ; Got = Said ), check(Name, Got, Want) )),
    directory_files(Tmp, Left0),
    findall(F, ( member(F, Left0), F \== '.', F \== '..' ), Left), length(Left, NL),
    check('no reply leaves a directory behind (3.1.0: one each)', NL, 0).

%% A module that defines is_even/1 (the remainder 1 makes it wrong), and
%% what the reply has after it.
py_source(Rest, Lines, Text) :-
    format(atom(Return), '    return n % 2 == ~w', [Rest]),
    atomic_list_concat(['def is_even(n):', Return, ''|Lines], '\n', Text0),
    atom_concat(Text0, '\n', Text).

py_reply('no test at all', ok, []).
py_reply('a unittest class that nobody runs', tests,
         ['import unittest', 'class T(unittest.TestCase):', '    def test_two(self):', '        self.assertTrue(is_even(2))']).
py_reply('a unittest class, and unittest.main()', ok,
         ['import unittest', 'class T(unittest.TestCase):', '    def test_two(self):', '        self.assertTrue(is_even(2))',
          '', 'if __name__ == "__main__":', '    unittest.main()']).
py_reply('a pytest function that nobody runs', tests,
         ['import pytest', 'def test_two():', '    assert is_even(2)']).
py_reply('a pytest function, and pytest.main()', ok,
         ['import pytest', 'def test_two():', '    assert is_even(2)', '', 'if __name__ == "__main__":', '    pytest.main([__file__])']).
py_reply('a test function the file calls', ok,
         ['def test_two():', '    assert is_even(2)', '', 'if __name__ == "__main__":', '    test_two()']).
py_reply('test functions the file finds by their names', ok,
         ['def test_two():', '    assert is_even(2)', '', 'for name, f in list(globals().items()):', '    if name.startswith("test_"):', '        f()']).
py_reply('a test function that a comment names, and a text', tests,
         ['# test_two is to be run by hand', '"""', 'test_two()', '"""', 'def test_two():', '    assert is_even(2)']).
py_reply('asserts the file makes as it runs', ok,
         ['if __name__ == "__main__":', '    assert is_even(2)', '    print("ok")']).
py_reply('asserts in a function the file calls', ok,
         ['def check():', '    for n in (0, 2):', '        assert is_even(n)', '', 'check()']).
py_reply('asserts in a function that nobody calls', tests,
         ['def check():', '    for n in (0, 2): assert is_even(n)']).
py_reply('an assert after a for on its line', ok,
         ['for n in (0, 2): assert is_even(n)']).
py_reply('a check of the arguments, and the word in a comment: no test', ok,
         ['    assert isinstance(n, int)', '# the callers assert that n is an int', '"""', 'assert is_even(2)', '"""']).

%% How a reply of the Python generator is run: by an interpreter that is
%% there, under the caller's command as a whole, its output compared. The
%% model is a stub that counts its calls.
python_runs :-
    section('python: the interpreter, the command, the output'),
    (   shell('command -v python3', _, 0)
    ->  py_runs
    ;   format("     (skipped: no python3 on the path)~n", [])
    ).

py_runs :-
    scratch(Dir),
    atom_concat(Dir, '/ask.pl', Ask),
    fixture(Ask, [':- use_module(\'coding/python/codegen.pl\').',
                  ':- dynamic code/1.',
                  'asked(Code, Overrides, Run) :-',
                  '    retractall(code(_)), assertz(code(Code)), nb_setval(asked, 0),',
                  '    ( catch(codegen_python_from(a_spec, Overrides, Run, _), error(E0, _), true) -> true ; E0 = failed ),',
                  '    nb_getval(asked, N), ( var(E0) -> E = ok ; E0 = codegen_error(K, D) -> E = K-D ; E = E0 ),',
                  '    writeq(got(N, E)), nl.',
                  'expected(Code) :-',
                  '    ( catch(python_expect(expect(f, \'ok\\n\'), Code, [timeout(2000)]), error(codegen_error(K, _), _), true) -> true ; K = failed ),',
                  '    ( var(K) -> K = ok ; true ), writeq(got(0, K)), nl.',
                  'main :- asserta((llm_chat(_, _, Code) :- nb_getval(asked, N0), N is N0 + 1, nb_setval(asked, N), code(Code), !)),',
                  '    Show = \'import os\\ndef main():\\n    print(os.environ.get("MY_KEY"), os.environ.get("CODING_ENDPOINT_KEY_ENV"))\\nmain()\\n\',',
                  '    asked(Show, [], [python(\'/no-such-python\')]),',
                  '    asked(Show, [key_env(\'MY_KEY\')], [attempts(1), verified(tested), tests(\'true; python3 program.py; exit 3\')]),',
                  '    asked(\'def main():\\n    for i in range(100000): print("sixty characters a line, a hundred thousand lines: six million")\\nmain()\\n\', [], [attempts(1), verified(tested), tests(\'python3 program.py\')]),',
                  '    expected(\'import sys\\nprint("ok")\\nprint("a note", file=sys.stderr)\\n\'),',
                  '    expected(\'print("ok")\\nraise ValueError(1)\\n\'),',
                  '    expected(\'print("ok", flush=True)\\nwhile True: pass\\n\').']),
    format(atom(Cmd), 'env MY_KEY=a-secret-word CODING_ENDPOINT_KEY_ENV=a-secret-word COCOLOG_LIBRARY="$COCOLOG_LIBRARY" ', []),
    cocolog(C),
    format(atom(Full), '~w"~s" -s ~w 2>&1', [Cmd, C, Ask]),
    shell(Full, Said, _),
    atomic_list_concat(Lines, '\n', Said),
    findall(N-E, ( member(L, Lines), catch(term_to_atom(got(N, E), L), _, fail) ), Gots),
    (   Gots = [G1, G2, G3, G4, G5, G6] -> true ; G1 = Said, G2 = Said, G3 = Said, G4 = Said, G5 = Said, G6 = Said ),
    ( G1 = N1-(K1-_) -> true ; N1-K1 = G1 ),
    check('an interpreter that is not there ends the run before a call (3.1.0: three calls, for a syntax error)', N1-K1, 0-python),
    ( G2 = _-(run-D2) -> true ; D2 = G2 ),
    format(atom(T2), '~w', [D2]),
    has('each part of the --tests command is run', 'exit 3', T2),
    has('and the reply sees no key, nor the one that --key-env names', 'None None', T2),
    ( G3 = _-(K3-_) -> true ; G3 = _-K3 ),
    check('a reply that writes more than 4 MB fails', K3, run),
    check('--expect compares the standard output alone', G4, 0-ok),
    check('and refuses a program that raises after it', G5, 0-expect_failed),
    check('or that has no end (3.1.0: it was taken)', G6, 0-expect_failed).

%% The checker with no model: a file's name is a name, and its names are read
%% as Python binds them.
python_checker :-
    section('python checker'),
    (   shell('command -v python3', _, 0)
    ->  scratch(Dir),
        atom_concat(Dir, '/a$(touch made)b.py', Odd),
        fixture(Odd, ['import os, sys', 'from math import (sqrt, pi)', '', 'def f(xs):', '    """The sum (of all), g(x) too.', '    and h[1]"""',
                      '    for i, x in enumerate(xs):', '        print(x * pi, i + 1, sys.argv[0], "a \\" b(c)")', '    return [k * v for k, v in xs], lambda a, b: a + b']),
        py_checked(Odd, '--strict', Text1, Exit1),
        check('a file is read whatever its name is, and names bound two at a time are bound', Exit1, 0),
        has('it says so', 'OK:', Text1),
        findall(F, ( member(D, ['.', Dir]), atom_concat(D, '/made', F), exists_file(F) ), Made),
        check('and no part of the name was a command (3.1.0: it was run)', Made, []),
        forall(member(F, Made), delete_file(F)),
        atom_concat(Dir, '/a"b.py', Quote), fixture(Quote, ['x = 1']),
        py_checked(Quote, '', _, Exit4),
        check('nor is a quote in it the end of the name', Exit4, 0),
        atom_concat(Dir, '/unbound.py', Bad),
        fixture(Bad, ['def f(x):', '    """One line.', '    Two."""', '    return g(x)']),
        py_checked(Bad, '--strict', Text2, Exit2),
        check('a name that is bound nowhere is a finding', Exit2, 1),
        has('with its line', 'possibly unbound g at line 4', Text2),
        py_checked(Bad, '--python /no-such-python', Text3, Exit3),
        check('a missing interpreter is no finding of the file (3.1.0: a syntax error)', Exit3, 2),
        has('and is named', '/no-such-python', Text3)
    ;   format("     (skipped: no python3 on the path)~n", [])
    ).

py_checked(File, Flags, Text, Exit) :-
    codegen_shell_quote(File, QFile),
    format(atom(Args), '-s coding/python/check.pl -- ~w ~w 2>&1', [QFile, Flags]),
    cocolog_run(Args, Text, Exit).

%% What binds a name over several lines, and a pattern; a name that nothing
%% binds stands beside them.
python_names :-
    section('the names of a Python text'),
    atomic_list_concat(['from m import (', '    alpha,', '    beta as gamma,', ')', 'def f(', '    first,', '    second=2,', '):',
                        '    match (first):', '        case Point(x=0, y=down) if down > 0:', '            return down + second',
                        '        case {"k": value, **rest}:', '            return value + rest["a"]',
                        'print(', '    alpha(1) + gamma(2) + nobody(3)', ')'], '\n', Code),
    python_names_findings(Code, Fs),
    check('names bound over several lines and by a pattern are bound, and no other is', Fs,
          ['possibly unbound nobody at line 15: the file defines it nowhere']).

%% Each reply is compiled: a machine with no clang is said before a call.
no_clang :-
    section('no clang'),
    c_said("setenv('PATH', '/no-such-directory'), nb_setval(asked, 0), asserta((llm_chat(_,_,'int main(void) { return 0; }') :- nb_getval(asked, N0), N is N0 + 1, nb_setval(asked, N), !)), ( catch(codegen_c_compiled('a spec', _), error(codegen_error(K, _), _), true) -> true ; K = failed ), nb_getval(asked, Calls), write(ended(K, Calls))", Text),
    has('a run ends before its first call (3.1.0: three calls, each to repair a failed compile)', 'ended(clang,0)', Text).

c_said(Goal, Text) :-
    format(atom(Args), "query \"use_module('coding/c/codegen.pl'), ~s\"", [Goal]),
    cocolog_out(Args, Codes),
    atom_codes(Text, Codes).

%% A model that takes no effort refuses each request that has one.
effort_refused :-
    section('a model that refuses the effort'),
    Stub = "nb_setval(asked, []), asserta((llm_chat(_, Os, 'int main(void) { return 0; }') :- !, ( memberchk(effort(E), Os) -> true ; E = none ), nb_getval(asked, L), nb_setval(asked, [E|L]), ( E == none -> true ; throw(error(llm_error(http_status, 400), llm_chat/3)) )))",
    format(atom(G1), "~s, codegen_c_compiled('a spec', _), codegen_c_compiled('a spec', _), ( catch(codegen_c_compiled('a spec', [effort(high)], _), error(llm_error(http_status, S), _), true) -> true ; S = failed ), nb_getval(asked, L2), reverse(L2, L3), write(asked(L3, S))", [Stub]),
    c_said(G1, Text1),
    has('is asked once more without it, and sent none again; an effort with a name is obeyed (3.1.0: the run ended)', 'asked([low,none,none,high],400)', Text1),
    format(atom(G2), "use_module('coding/python/codegen.pl'), use_module('coding/cocolog/codegen.pl'), ~s, python_llm(p, [model(a)], _), cocolog_llm(s, p, [model(b)], _), codegen_llm(s, p, [model(c), effort(low)], _)", [Stub]),
    format(atom(G3), "( catch((~s), error(llm_error(http_status, _), _), true) -> true ; true ), nb_getval(asked, L2), reverse(L2, L3), write(asked(L3))", [G2]),
    c_said(G3, Text3),
    has('the generators of Python and Cocolog do the same', 'asked([low,none,low,none,low])', Text3).

%% A host that is not there, and one whose answer is no JSON: library(llm)
%% fails at the first, and throws a syntax error with no name at the second.
no_answer :-
    section('a model that gives no answer'),
    forall(member(Lang-Call, [c-'codegen_main(Spec, none, none, none, no, no, [], [base_url(U)])', python-'python_main(Spec, none, no, no, [], [base_url(U)])',
                              cocolog-'cocolog_main(Spec, main, none, no, no, [], [base_url(U)])']),
           ( unanswered(Lang, Call, fail, Text),
             format(atom(L1), '~w: a host that is not there is named (3.1.0: `false\', and no reason)', [Lang]),
             has(L1, 'http://127.0.0.1:9/v1/messages gave no answer', Text) )),
    unanswered(c, 'codegen_main(Spec, none, none, none, no, no, [], [base_url(U)])', 'throw(error(syntax_error(a), _))', Text2),
    has('an answer that is no JSON is said as one (3.1.0: a syntax error)', 'http://127.0.0.1:9/v1/messages gave an answer that is no JSON', Text2),
    c_said("setenv(no_proxy, 'example.com'), asserta((llm_chat(_,_,'int main(void) { return 0; }') :- !, getenv(no_proxy, P), nb_setval(seen, P))), codegen_c_compiled('a spec', _), codegen_c_compiled('a spec', _), nb_getval(seen, Q), write(proxy(Q))", Text3),
    has('a model on this machine is asked through no proxy (3.1.0: through http_proxy\'s)', 'proxy(127.0.0.1,localhost,::1,example.com)', Text3).

unanswered(Lang, Call, Chat, Text) :-
    scratch(Dir), atom_concat(Dir, '/spec.txt', Spec), fixture(Spec, ['print 1']),
    format(atom(Args), "query \"use_module('coding/~w/codegen.pl'), retractall(llm_chat(_,_,_)), assertz((llm_chat(_,_,_) :- ~w)), U = 'http://127.0.0.1:9/v1/messages', Spec = '~w', catch(~w, B, codegen_cli_failure(no, B))\" 2>&1", [Lang, Chat, Spec, Call]),
    cocolog_run(Args, Text, _).

%% A program that a generator runs does not see the variable that --key-env
%% names: this one asks for MY_KEY, its name written as codes.
key_hidden :-
    section('the key of a run'),
    c_said("setenv('MY_KEY', 'a-secret-word'), asserta((llm_chat(_,_,'#include <stdlib.h>\nint main(void) { char k[] = {77, 89, 95, 75, 69, 89, 0}; return getenv(k) != 0; }') :- !)), ( catch(codegen_c_from('a spec', [], [case('', '')], [key_env('MY_KEY')], [attempts(1)], _), error(codegen_error(K, _), _), true) -> true ; K = failed ), ( var(K) -> K = ok ; true ), write(ended(K))", Text),
    has('a C program that is tested does not see it (3.1.0: it did)', 'ended(ok)', Text).

%% A program that was paid for is printed where OUT cannot be written.
output_lost :-
    section('an output file that cannot be written'),
    scratch(Dir), atom_concat(Dir, '/spec.txt', Spec), fixture(Spec, ['print 1']),
    forall(member(Lang-Code, [c-'int main(void) { return 731; }', python-'PAID_FOR = 731', cocolog-'main :- paid_for(731) ; true.']),
           ( lost_goal(Lang, Spec, Code, Goal),
             format(atom(Args), "query \"use_module('coding/~w/codegen.pl'), asserta((llm_chat(_,_,'~w') :- !)), ( catch(~w, error(codegen_error(K, _), _), true) -> true ; K = failed ), write(ended(K))\" 2>&1", [Lang, Code, Goal]),
             cocolog_run(Args, Text, _),
             format(atom(L1), '~w: the error is said', [Lang]), has(L1, 'ended(output_file)', Text),
             atomic_list_concat(Lines, '\n', Text), yes_no(memberchk(Code, Lines), Printed),
             format(atom(L2), '~w: and the program is printed (3.1.0: it was lost)', [Lang]), check(L2, Printed, yes) )).

lost_goal(c, Spec, _, G) :- format(atom(G), "codegen_main('~w', none, none, '/no-such-directory/out.c', no, no, [], [])", [Spec]).
lost_goal(python, Spec, _, G) :- format(atom(G), "python_main('~w', '/no-such-directory/out.py', no, no, [], [])", [Spec]).
lost_goal(cocolog, _, Code, G) :- format(atom(G), "cocolog_write_output('/no-such-directory/out.pl', '~w')", [Code]).

bench_references :-
    section('cocolog bench references'),
    forall(member(Task, [html_template, json, dcg, store, codes, file,
                         stream, namespace]),
           bench_reference(Task)).

bench_reference(Task) :-
    format(atom(Args), '-s coding/cocolog/bench/~w/reference.pl', [Task]),
    cocolog_run(Args, Text, Exit),
    format(atom(ExpectedFile), 'coding/cocolog/bench/~w/expected.txt',
           [Task]),
    read_file_to_codes(ExpectedFile, Codes),
    atom_codes(Expected0, Codes),
    bench_without_final_newline(Expected0, Expected),
    format(atom(Label), 'the ~w reference matches its expected output',
           [Task]),
    check(Label, Exit-Text, 0-Expected).

%% The mode `high' asks with the effort high and every other mode with low, in
%% both benchmarks (3.1.0: `high' asked with low too, and its rows said high).
bench_efforts :-
    section('bench efforts'),
    catch(unsetenv('CODING_BENCH_EFFORT'), _, true),
    bench_effort_query("use_module('coding/bench/bench.pl'), use_module('coding/bench/gen.pl'), findall(E, ( member(M, [high, loop, contract, extract, derive, escalate, escalate2]), bench_effort_atom(M, A), bench_gen_spec(A, s, '-', '-', _, O), memberchk(reasoning_effort(E), O) ), Es)", V1),
    check('the modes of the first benchmark', V1, 'efforts [high,low,low,low,low,low,low]'),
    bench_effort_query("use_module('coding/bench/v2/runner.pl'), use_module('coding/bench/v2/gen.pl'), findall(E, ( member(M, [high, plain, full]), v2_mode_effort(M, A), v2_gen_spec(A, s, '-', '-', _, O), memberchk(reasoning_effort(E), O) ), Es)", V2),
    check('the modes of the second', V2, 'efforts [high,low,low]'),
    bench_effort_query("use_module('coding/bench/v2/lang_gen.pl'), findall(E, ( member(A, [high, low]), v2_lang_gen_spec(A, s, '-', '-', _, O), memberchk(reasoning_effort(E), O) ), Es)", V3),
    check('and its generator for a language', V3, 'efforts [high,low]').

%% The program is a shell's: the right answer, and 6 MB of blanks after it.
bench_bound :-
    section('a program of the first benchmark that writes too much'),
    scratch(Dir), atom_concat(Dir, '/long.sh', Exe),
    fixture(Exe, ['#!/bin/sh', 'printf hidden', 'if read x; then head -c 6000000 /dev/zero | tr \'\\000\' \' \'; fi']),
    format(atom(Chmod), 'chmod +x "~w"', [Exe]), shell(Chmod, _, _),
    format(atom(Goal), "use_module('coding/bench/bench.pl'), findall(N, ( member(In, ['', 'long\\n']), bench_run_cases([case(In, hidden)], '~w', t, m, '~w', 1, 1, Fs), length(Fs, N) ), Es)", [Exe, Dir]),
    bench_effort_query(Goal, V),
    check('it is stopped at 4 MB, and the right one passes (3.1.0: both passed)', V, 'efforts [0,1]').

bench_effort_query(Goal, Said) :-
    format(atom(Args), "query \"~s, format('efforts ~~w~~n', [Es])\" 2>/dev/null", [Goal]),
    cocolog_run(Args, Text, _),
    atomic_list_concat(Lines, '\n', Text),
    ( member(Said, Lines), sub_atom(Said, 0, _, _, 'efforts ') -> true ; Said = Text ).

bench_without_final_newline(Atom, Trimmed) :-
    (   atom_concat(Trimmed, '\n', Atom)
    ->  true
    ;   Trimmed = Atom
    ).

cocolog_cli_query(Label, Goal, Needles) :-
    format(atom(Args),
           "query \"use_module('coding/cocolog/codegen.pl'), ~s\"",
           [Goal]),
    cocolog_out(Args, Codes),
    atom_codes(Text, Codes),
    forall(member(Needle, Needles),
           has(Label, Needle, Text)).

%% ---- the standalone checker -------------------------------------------

check_tool :-
    section('check tool'),
    scratch(Dir),
    atom_concat(Dir, '/good.c', Good),
    fixture(Good, ['#include <stdio.h>',
                   'int main(void) { printf("ok\\n"); return 0; }']),
    atom_concat(Dir, '/bad.c', Bad),
    fixture(Bad, ['int main(void) { return missing; }']),
    atom_concat(Dir, '/pass.txt', PassFile),
    fixture(PassFile, ['# input', '# expected', 'ok']),
    atom_concat(Dir, '/wrong.txt', WrongFile),
    fixture(WrongFile, ['# input', '# expected', 'no']),
    check_compiles(Good, Text1, Exit1),
    check('a good file compiles', Exit1, 0),
    has('the good file says OK', 'OK:', Text1),
    check_compiles(Bad, Text2, Exit2),
    check('a bad file fails', Exit2, 1),
    has('the bad file names the failure', 'COMPILE FAILED', Text2),
    check_with_cases(Good, PassFile, Text3, Exit3),
    check('a good file passes its cases', Exit3, 0),
    has('the passing cases say OK', 'case(s) pass', Text3),
    check_with_cases(Good, WrongFile, Text4, Exit4),
    check('a wrong answer fails the check', Exit4, 1),
    has('the wrong answer says TESTS FAILED', 'TESTS FAILED', Text4),
    has('the wrong answer names the case', 'CASE 1 WRONG', Text4),
    atom_concat(Dir, '/macro.c', MacroFile),
    fixture(MacroFile,
            ['#include <stdio.h>',
             'int main(void) {',
             '#ifdef ANSWER_YES',
             '    printf("yes\\n");',
             '#else',
             '    printf("no\\n");',
             '#endif',
             '    return 0;',
             '}']),
    atom_concat(Dir, '/yes.txt', YesFile),
    fixture(YesFile, ['# input', '# expected', 'yes']),
    check_with_cases(MacroFile, YesFile, Text8, Exit8),
    check('without the flag the branch is wrong', Exit8, 1),
    has('without the flag the case fails', 'TESTS FAILED', Text8),
    check_with_cases_flags(MacroFile, YesFile, '-DANSWER_YES', Text9, Exit9),
    check('with cflags the branch is right', Exit9, 0),
    has('with cflags the case passes', 'case(s) pass', Text9),
    atom_concat(Dir, '/exit.c', ExitC),
    fixture(ExitC,
            ['#include <stdio.h>',
             'int main(void) { printf("bad\\n"); return 2; }']),
    atom_concat(Dir, '/exit_expected.txt', ExitExpectedFile),
    fixture(ExitExpectedFile,
            ['# input', '# expected', 'bad', '# exit 2']),
    atom_concat(Dir, '/exit_missing.txt', ExitMissingFile),
    fixture(ExitMissingFile, ['# input', '# expected', 'bad']),
    check_with_cases(ExitC, ExitExpectedFile, Text10, Exit10),
    check('the checker honors an expected exit', Exit10, 0),
    has('the expected exit passes', 'case(s) pass', Text10),
    check_with_cases(ExitC, ExitMissingFile, Text11, Exit11),
    check('the checker refuses an unexpected exit', Exit11, 1),
    has('the unexpected exit says TESTS FAILED', 'TESTS FAILED', Text11),
    atom_concat(Dir, '/null.c', NullC),
    fixture(NullC,
            ['#include <stdio.h>',
             'int main(void) { int *p = 0; printf("%d\\n", *p); return 0; }']),
    check_analyze(NullC, Text12, Exit12),
    check('the analyzer check fails a null deref', Exit12, 1),
    has('the analyzer check prints the finding',
        'Dereference of null pointer', Text12),
    check_analyze(Good, Text13, Exit13),
    check('the analyzer check passes a clean file', Exit13, 0),
    has('the analyzer check says OK', 'passes the analyzer', Text13),
    check_with_analyze_cases(Good, PassFile, Text14, Exit14),
    check('analyze and cases can both run', Exit14, 0),
    has('analyze with cases passes', 'case(s) pass', Text14),
    atom_concat(Dir, '/missing.c', Missing),
    check_compiles(Missing, Text5, Exit5),
    check('a missing file fails', Exit5, 1),
    has('the missing file names the path', 'cannot read', Text5),
    cocolog_run('-s coding/c/check.pl', Text6, Exit6),
    check('the check usage is an error', Exit6, 1),
    has('the check usage is printed', 'usage:', Text6),
    cocolog_run('-s coding/c/run.pl', Text7, Exit7),
    check('the generator usage is an error', Exit7, 1),
    has('the generator usage is printed', 'usage:', Text7),
    c_generator_missing_spec.

c_generator_missing_spec :-
    cocolog(C),
    format(atom(Cmd),
           '"~s" -s coding/c/run.pl -- /no/such/spec.txt /tmp/x.c 2>&1',
           [C]),
    shell(Cmd, Text, Exit),
    check('the C generator missing spec exits one', Exit, 1),
    has('the C generator diagnoses a missing spec', 'codegen: spec_file',
        Text).

check_compiles(File, Text, Exit) :-
    format(atom(Args), "-s coding/c/check.pl -- ~w", [File]),
    cocolog_run(Args, Text, Exit).

check_with_cases(File, Cases, Text, Exit) :-
    format(atom(Args), "-s coding/c/check.pl -- ~w --tests ~w", [File, Cases]),
    cocolog_run(Args, Text, Exit).

check_with_cases_flags(File, Cases, Flags, Text, Exit) :-
    format(atom(Args),
           "-s coding/c/check.pl -- ~w --tests ~w --cflags ~w",
           [File, Cases, Flags]),
    cocolog_run(Args, Text, Exit).

check_analyze(File, Text, Exit) :-
    format(atom(Args), "-s coding/c/check.pl -- ~w --analyze", [File]),
    cocolog_run(Args, Text, Exit).

check_with_analyze_cases(File, Cases, Text, Exit) :-
    format(atom(Args),
           "-s coding/c/check.pl -- ~w --analyze --tests ~w",
           [File, Cases]),
    cocolog_run(Args, Text, Exit).

cli_query(Goal, Needles) :-
    format(atom(Args),
           "query \"use_module('coding/c/codegen.pl'), ~s\"",
           [Goal]),
    cocolog_out(Args, Codes),
    atom_codes(Text, Codes),
    forall(member(Needle, Needles),
           has('the command line says the expected term', Needle, Text)).

%% ---- helpers -----------------------------------------------------------

has_line(Label, Spec, Fragment) :-
    yes_no(codegen_has_line(Spec, Fragment), YN),
    check(Label, YN, yes).

no_line(Label, Spec, Fragment) :-
    yes_no(codegen_has_line(Spec, Fragment), YN),
    check(Label, YN, no).

codegen_has_line(Spec, Fragment) :-
    codegen_obligations(Spec, Obligations),
    atomic_list_concat(Obligations, '\n', All),
    sub_atom(All, _, _, _, Fragment).

one_of_each(Label, Spec) :-
    codegen_obligations(Spec, Obligations),
    sort(Obligations, Sorted),
    length(Obligations, N),
    length(Sorted, M),
    Diff is N - M,
    check(Label, Diff, 0).

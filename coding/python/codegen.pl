%% coding/python/codegen.pl -- Python 3 source from a written requirement.
%%
%%     cocolog -s coding/python/run.pl -- SPEC.txt [flags] [OUT.py]
%%
%% A requirement goes to a language model as a CONTRACT: one complete
%% program or module, no Markdown fences, no prose. The reply is read
%% back with `python3 -m py_compile' and REPAIRED with the interpreter's
%% own diagnostic until it parses. What passes is not yet believed: see
%% `guarded' below, which is what makes a reply that shows tests run
%% them.
%%
%% The effort defaults are `coding/options.pl''s -- both `low'. The
%% keyword reading is `coding/python/obligations.pl''s; the general
%% checks are `coding/languages.pl''s.
%%
%%     COCOLOG_LIBRARY="$(dirname "$PWD"):$PWD/../cocolog/library" \
%%         ../cocolog/cocolog -s coding/python/run.pl -- SPEC.txt out.py
%%
%%     --goal G         the unit a reply is expected to define: main
%%                      (default) for a program, or the function or class
%%                      name the task asks for
%%     --python PATH    the interpreter (default PYTHON3, else python3);
%%                      one that is not there is an error before a call
%%     --modes          print the modes, one a line, and exit
%%     --tests CMD      run CMD in the reply's directory before accepting,
%%                      in each mode
%%     --verified M     plain (default): the check is the parse; guarded:
%%                      also the reply defines the goal and, when the
%%                      request names tests and the reply shows one, it
%%                      runs them; tested: the reply defines the goal and
%%                      the command of --tests, which it needs, passes
%%     --keep DIR       write every attempt's prompt, .py and diagnostic
%%     --attempts N     try at most N times (default 3)
%%     --timeout MS     let one run take MS milliseconds (default 10000)
%%     --budget N       stop before a repair once N tokens are spent
%%     --expect FILE    compare the program's standard output with FILE
%%     --dry-run        print the first prompt and exit, no model call
%%     --key-env, --temperature, --max-tokens, --provider, --model,
%%     --base-url, --effort, --report as in the C generator
%%
%%     codegen_python(+Spec, -Code)
%%     codegen_python(+Spec, +Overrides, -Code)
%%         one model call, not read by Python.
%%
%%     codegen_python_checked(+Spec, -Code)
%%     codegen_python_checked(+Spec, +Overrides, -Code)
%%         the call and the parse, with repair.
%%
%%     codegen_python_from(+Spec, +Overrides, +RunOptions, -Code)
%%         the loop with the run options named.
%%
%%     python_verdict(+Code, +Guard, +Goal, +check(Python, Timeout), -Verdict)
%%         ok, or fail(Kind, Diagnostic) for a file Python refuses to
%%         parse (Kind `syntax'), for one whose `--tests' command fails
%%         (`run'), and under the guard of the mode (python_guard/4) for a
%%         reply with no `--goal' definition (`goal') or one that shows a
%%         test and runs none where the request names tests and no
%%         command is given (`tests', under `guarded').
%%
%% WHY THERE ARE MODES. `python3 -m py_compile' proves a file parses and
%% nothing else, so `plain' is exactly the C tool's `it compiled': cheap,
%% and silent about a name that is never defined. `guarded' adds what a
%% parse cannot see and a person reads a Python answer for: the name the
%% task asked for is there, and a reply that shows a test has run one.
%% `tested' runs the caller's own command in that question's place: the
%% caller knows what the command runs. The tool defaults to `plain', as the
%% C tool does, and a run names the other.

:- use_module(library(llm)).
:- use_module(library(process)).
:- use_module(library(os)).
:- use_module('coding/options.pl').
:- use_module('coding/languages.pl').
:- use_module('coding/python/obligations.pl').
:- use_module('coding/report.pl').
:- use_module('coding/shell.pl').
:- use_module('coding/compile.pl').

%% ---- the reading -------------------------------------------------------

%% The keyword reading, the general checks, and the two sanity checks the
%% Python tool always adds: the checks a reply is refused for, whether or
%% not its words named them.
codegen_python_reading(Spec, Obligations) :-
    codegen_python_obligations(Spec, Keyword),
    codegen_python_sanity_checks(Sanity),
    append(Keyword, Sanity, All),
    codegen_unique_texts(All, Obligations).

codegen_unique_texts([], []).
codegen_unique_texts([Text|Rest], [Text|Texts]) :-
    exclude(codegen_same_atom(Text), Rest, Rest1),
    codegen_unique_texts(Rest1, Texts).

codegen_same_atom(Text, Other) :-
    Text == Other.

%% ---- the prompt --------------------------------------------------------

codegen_python_prompt(Spec, Obligations, Prev, Prompt) :-
    (   Obligations == []
    ->  format(atom(Base),
               'Write a complete Python 3 program for this requirement. Output only the source, with no Markdown fences and no explanation.~n~nRequirement:~n~s',
               [Spec])
    ;   atomic_list_concat(Obligations, '\n', Checklist),
        format(atom(Base),
               'Write a complete Python 3 program. Output only the source, with no Markdown fences and no explanation.~n~nThe requirement implies these checks. The program must satisfy every one:~n~s~n~nRequirement:~n~s',
               [Checklist, Spec])
    ),
    (   Prev == none
    ->  Prompt = Base
    ;   Prev = prev(Previous, Diag),
        format(atom(Prompt),
               '~s~n~nYour previous program was refused. The report said:~n~s~nThe previous program was:~n~s~nWrite a corrected complete Python 3 program. Output only the source.',
               [Base, Diag, Previous])
    ).

%% ---- one call and the loop ---------------------------------------------

codegen_python(Spec, Code) :-
    codegen_python(Spec, [], Code).

codegen_python(Spec, Overrides, Code) :-
    codegen_python_reading(Spec, Obligations),
    codegen_python_prompt(Spec, Obligations, none, Prompt),
    codegen_report_reset,
    get_time(Start),
    catch(( python_llm(Prompt, Overrides, Reply),
            codegen_python_strip_fence(Reply, Code)
          ), Ball,
          ( codegen_report_finish(Start), throw(Ball) )),
    codegen_report_finish(Start).

codegen_python_checked(Spec, Code) :-
    codegen_python_checked(Spec, [], Code).

codegen_python_checked(Spec, Overrides, Code) :-
    codegen_python_from(Spec, Overrides, [], Code).

codegen_python_from(Spec, Overrides, RunOptions, Code) :-
    python_reading_and_guard(Spec, RunOptions, Reading),
    python_run_loop(Spec, Reading, Overrides, RunOptions, Code).

%% The reading and the guard a run of RunOptions gets: built together so
%% that a `tested' run with no --tests, or one with no interpreter, refuses
%% before the first call, and a caller of the loop sees the same refusal
%% the tool does.
python_reading_and_guard(Spec, RunOptions, reading(Obligations, Guard)) :-
    python_run_prepare(RunOptions, _, _, _, Python, _, Verified, TestsCommand, _),
    python_interpreter(Python, _),
    codegen_python_reading(Spec, Obligations),
    python_guard(Spec, Verified, TestsCommand, Guard).

python_run_loop(Spec, reading(Obligations, Guard), Overrides, RunOptions, Code) :-
    python_run_prepare(RunOptions, Max, Timeout, Keep, Python, Goal, _, _, Budget),
    codegen_report_reset,
    get_time(Start),
    catch(python_attempt(1, Max, Spec, Obligations, Guard, Goal, Overrides,
                         Keep, check(Python, Timeout, Budget), none, Code),
          Ball,
          ( codegen_report_finish(Start), throw(Ball) )),
    codegen_report_finish(Start).

python_run_prepare(RunOptions, Max, Timeout, Keep, Python, Goal, Verified,
                   TestsCommand, Budget) :-
    python_run_option(RunOptions, attempts, 3, Max0),
    python_positive(attempts, Max0),
    Max = Max0,
    python_run_option(RunOptions, timeout, 10000, Timeout0),
    python_positive(timeout, Timeout0),
    Timeout = Timeout0,
    python_run_option(RunOptions, budget, none, Budget0),
    (   Budget0 == none
    ->  Budget = none
    ;   python_positive(budget, Budget0),
        Budget = Budget0
    ),
    python_run_option(RunOptions, keep, none, Keep),
    python_run_option(RunOptions, python, none, Python),
    python_run_option(RunOptions, goal, main, Goal),
    python_run_option(RunOptions, verified, plain, Verified0),
    python_verified(Verified0, Verified),
    python_run_option(RunOptions, tests, none, TestsCommand).

python_verified(plain, plain).
python_verified(guarded, guarded).
python_verified(tested, tested).
python_verified(Value, _) :-
    \+(memberchk(Value, [plain, guarded, tested])),
    format(atom(Msg), 'verified is plain, guarded or tested, not ~w', [Value]),
    throw(error(codegen_error(run_option, Msg), python_run_prepare/9)).

python_positive(Key, Value) :-
    (   integer(Value),
        Value > 0
    ->  true
    ;   format(atom(Msg), '~w must be a positive integer, not ~w', [Key, Value]),
        throw(error(codegen_error(run_option, Msg), python_run_prepare/9))
    ).

python_run_option(Options, Key, Default, Value) :-
    (   member(Option, Options),
        functor(Option, Key, 1),
        arg(1, Option, Found)
    ->  Value = Found
    ;   Value = Default
    ).

%% The guard is on where the mode is `guarded' or `tested'; `plain' has
%% none, and a `tested' run without --tests is an error before a model
%% call rather than a mode that silently checks less. The command of --tests
%% is run in each mode (3.1.0: `plain' and `guarded' dropped it and said
%% nothing).
python_guard(_Spec, plain, TestsCommand, guard(none, none, Command)) :-
    !,
    python_guard_command(TestsCommand, Command).
python_guard(Spec, guarded, TestsCommand, guard(tests(Tests), sanity(Sanity), Command)) :-
    !,
    codegen_python_sanity_checks(Sanity),
    codegen_request_tests_cue(Spec, Tests),
    python_guard_command(TestsCommand, Command).
python_guard(Spec, tested, CommandText0, guard(tests(Tests), sanity(Sanity), command(CommandText))) :-
    codegen_python_sanity_checks(Sanity),
    codegen_request_tests_cue(Spec, Tests),
    (   CommandText0 == none
    ->  throw(error(codegen_error(run_option,
                                  'verified tested needs --tests CMD'),
                    python_guard/4))
    ;   CommandText = CommandText0
    ).

python_guard_command(none, none) :- !.
python_guard_command(CommandText, command(CommandText)).

codegen_request_tests_cue(Spec, yes) :-
    codegen_spec_atom(Spec, Atom),
    codegen_request_tests_cue(Atom),
    !.
codegen_request_tests_cue(_, no).

python_attempt(Attempt, Max, Spec, Obligations, Guard, Goal, Overrides, Keep,
               check(Python, Timeout, Budget), Prev, Code) :-
    codegen_python_prompt(Spec, Obligations, Prev, Prompt),
    python_keep_attempt(Keep, Attempt, 'prompt.txt', Prompt),
    python_llm(Prompt, Overrides, Reply),
    codegen_python_strip_fence(Reply, Code0),
    python_keep_attempt(Keep, Attempt, 'py', Code0),
    python_verdict(Code0, Guard, Goal, check(Python, Timeout), Verdict),
    (   Verdict == ok
    ->  Code = Code0
    ;   Verdict = fail(Kind, Diag),
        python_keep_attempt(Keep, Attempt, 'diag.txt', Diag),
        (   Attempt >= Max
        ->  throw(error(codegen_error(Kind, Diag), codegen_python_from/4))
        ;   python_budget_exhausted(Budget)
        ->  python_budget_error(Budget)
        ;   Next is Attempt + 1,
            python_attempt(Next, Max, Spec, Obligations, Guard, Goal, Overrides,
                           Keep, check(Python, Timeout, Budget),
                           prev(Code0, Diag), Code)
        )
    ).

%% ---- the checks --------------------------------------------------------

%% The one verdict a reply gets: it parses or it does not; then the guard
%% names its own failure. The reply's directory is removed with it.
python_verdict(Code, Guard, Goal, Check, Verdict) :-
    python_write(Code, Dir, File),
    call_cleanup(once(python_judged(Code, Guard, Goal, Check, Dir, File, Verdict)),
                 c_clean_dir(Dir)).

python_judged(Code, Guard, Goal, check(Python, Timeout), Dir, File, Verdict) :-
    python_parse(Python, File, Verdict0),
    (   Verdict0 == ok
    ->  python_guard_verdict(Guard, Goal, Code, check(Python, Timeout), Dir,
                             Verdict)
    ;   Verdict = Verdict0
    ).

%% The parse: the file Python reads, refused with its own message.
python_parse(Python, File, Verdict) :-
    python_interpreter(Python, Exe),
    codegen_shell_quote(Exe, QExe),
    codegen_shell_quote(File, QFile),
    format(atom(Command), '~w -m py_compile ~w 2>&1', [QExe, QFile]),
    python_proc_run(Command, 60000, OutCodes, Exit),
    (   Exit == 0
    ->  Verdict = ok
    ;   atom_codes(Out, OutCodes),
        python_limit(4000, Out, Diag),
        Verdict = fail(syntax, Diag)
    ).

python_guard_verdict(guard(none, _, none), _, _, _, _, ok) :-
    !.
python_guard_verdict(guard(none, _, command(CommandText)), _, _, Check, Dir, Verdict) :-
    !,
    python_command_check(CommandText, Dir, Check, Verdict).
python_guard_verdict(guard(Tests, Sanity, Command), Goal, Code,
                     check(Python, Timeout), Dir, Verdict) :-
    (   python_goal_missing(Goal, Code)
    ->  format(atom(Diag),
               'the reply does not define ~w, which the task named~n~w',
               [Goal, Sanity]),
        Verdict = fail(goal, Diag)
    ;   Command == none, Tests == tests(yes),
        python_test_unrun(Goal, Code)
    ->  format(atom(Diag1),
               'the reply shows a test and never runs one: a test that was not run is not a test that passed~n~w',
               [Sanity]),
        Verdict = fail(tests, Diag1)
    ;   Command == none
    ->  Verdict = ok
    ;   Command = command(CommandText),
        python_command_check(CommandText, Dir, check(Python, Timeout), Verdict)
    ).

python_command_check(CommandText, Dir, check(_Python, Timeout), Verdict) :-
    codegen_shell_quote(CommandText, QText),
    format(atom(Command), 'sh -c ~w', [QText]),
    python_run_in(Dir, Command, '2>&1', Timeout, Out, Exit),
    (   Exit == 0
    ->  Verdict = ok
    ;   python_limit(4000, Out, Diag),
        (   Exit == 124
        ->  format(atom(Report), 'the command timed out: ~s~n~s',
                   [CommandText, Diag])
        ;   format(atom(Report), 'the command failed with exit ~w: ~s~n~s',
                   [Exit, CommandText, Diag])
        ),
        Verdict = fail(run, Report)
    ).

%% One command in the reply's directory, no key in its environment. Its
%% standard output goes into a file beside the directory, its standard error
%% where Errors says. `ulimit -f' stops each file at 4 MB (8192 blocks of
%% 512 bytes): a reply that prints with no end fails on the write, and does
%% not fill this process's memory.
python_run_in(Dir, Command, Errors, Timeout, Out, Exit) :-
    codegen_shell_quote(Dir, QDir),
    atom_concat(Dir, '.out', OutFile),
    codegen_shell_quote(OutFile, QOut),
    codegen_env_prefix('CODING_ENDPOINT_KEY_ENV', EnvPrefix),
    format(atom(Full), 'ulimit -f 8192; cd ~w && ~s~w >~w ~w',
           [QDir, EnvPrefix, Command, QOut, Errors]),
    call_cleanup(once(( python_proc_run(Full, Timeout, _, Exit),
                        python_read_text(OutFile, Out) )),
                 catch(delete_file(OutFile), _, true)).

python_read_text(File, Text) :-
    (   catch(read_file_to_codes(File, Codes), _, fail)
    ->  atom_codes(Text, Codes)
    ;   Text = ''
    ).

%% A name the task asked for is a `def NAME' or `class NAME', at any
%% indentation. `main' is on every program's list already: a reply that
%% is a module and defines no main is refused here, which is what
%% `guarded' means by a program.
python_goal_missing(main, Code) :-
    !,
    \+ sub_atom(Code, _, _, _, 'def main('),
    \+ sub_atom(Code, _, _, _, 'if __name__').
python_goal_missing(Goal, Code) :-
    atom(Goal),
    atom_concat('def ', Goal, DefHead),
    atom_concat(DefHead, '(', Def),
    \+ sub_atom(Code, _, _, _, Def),
    atom_concat('class ', Goal, Cls),
    \+ sub_atom(Code, _, _, _, Cls).

%% A REPLY THAT SHOWS A TEST AND RUNS NONE. It shows one by a sign of
%% coding/languages.pl, or by a function that holds a test: a `def test_',
%% or the def around an assert (in the task's own function an assert is a
%% check of its arguments, and no test). What runs it is a runner the reply
%% calls; the name of such a function where the reply uses it; or an assert
%% outside every def. A comment and a text between three quotes are no code.
python_test_unrun(Goal, Code) :-
    python_code_lines(Code, Lines),
    findall(H, ( python_test_holder(Lines, [], H), H \== Goal ), Hs0),
    sort(Hs0, Hs),
    ( Hs \== [] -> true ; python_sign(shown, Lines) ),
    \+ python_sign(run, Lines),
    \+ memberchk(none, Hs),
    findall(W, python_used_word(Lines, W), Ws0),
    sort(Ws0, Ws),
    \+ ord_intersection(Hs, Ws, [_|_]).

python_sign(Sign, Lines) :-
    codegen_language_check_key(python, Sign, Key),
    member(_-Text, Lines),
    sub_atom(Text, _, _, _, Key),
    !.

%% On backtracking the name of each def that holds a test, `none' for an
%% assert outside every def. Defs is the defs around the line, each
%% def(Indent, Name), the innermost first.
python_test_holder([Indent-Text|Lines], Defs0, Holder) :-
    append(_, Around, Defs0),
    \+ ( Around = [def(I, _)|_], I >= Indent ),
    !,
    (   python_def(Text, Name, Rest)
    ->  Defs = [def(Indent, Name)|Around],
        (   ( sub_atom(Name, 0, _, _, test_) ; python_asserts(Rest) )
        ->  Holders = [Name]
        ;   Holders = []
        )
    ;   Defs = Around,
        (   \+ python_asserts(Text) -> Holders = []
        ;   Around = [def(_, Name1)|_] -> Holders = [Name1]
        ;   Holders = [none]
        )
    ),
    (   member(Holder, Holders)
    ;   python_test_holder(Lines, Defs, Holder)
    ).

%% An assert at the line's start, or after a `:' or a `;' in it.
python_asserts(Text) :-
    member(Assert, ['assert ', 'assert(']),
    (   sub_atom(Text, 0, _, _, Assert)
    ;   member(Before, [': ', ':', '; ', ';']),
        atom_concat(Before, Assert, Key),
        sub_atom(Text, _, _, _, Key)
    ),
    !.

%% On backtracking each word the code uses; a def's own name there is none.
python_used_word(Lines, Word) :-
    member(_-Text, Lines),
    ( python_def(Text, _, Used) -> true ; Used = Text ),
    split_string(Used, " \t()[]{}.,:;=+-*/%<>!&|^~@\"'\\", "", Words),
    member(W, Words),
    atom_string(Word, W).

%% `def NAME(REST' or `async def NAME(REST'
python_def(Text, Name, Rest) :-
    member(Def, ['def ', 'async def ']),
    atom_concat(Def, Head, Text),
    sub_atom(Head, N, 1, After, '('),
    !,
    sub_atom(Head, 0, N, _, Name),
    sub_atom(Head, _, After, 0, Rest).

%% The lines of the code, each Indent-Text: no empty line, no comment, and
%% nothing of a text between three quotes.
python_code_lines(Code0, Lines) :-
    python_outside_texts('"""', Code0, Code1),
    python_outside_texts('\'\'\'', Code1, Code2),
    atomic_list_concat(Ls, '\n', Code2),
    findall(Indent-Text,
            ( member(L, Ls), python_line(L, Indent, Text),
              Text \== '', \+ sub_atom(Text, 0, _, _, '#') ),
            Lines).

python_outside_texts(Quotes, Code0, Code) :-
    atomic_list_concat(Parts, Quotes, Code0),
    python_every_other(Parts, Outside),
    atomic_list_concat(Outside, '""', Code).

python_every_other([], []).
python_every_other([P], [P]) :- !.
python_every_other([P, _|Ps], [P|Qs]) :- python_every_other(Ps, Qs).

python_line(Line, Indent, Text) :-
    atom_codes(Line, Codes),
    append(Blanks, Rest, Codes),
    \+ ( Rest = [C|_], memberchk(C, [32, 9]) ),
    !,
    length(Blanks, Indent),
    atom_codes(Text, Rest).

%% ---- the interpreter ---------------------------------------------------

%% ` --python PATH' wins, then $PYTHON3, then python3, each a path or a
%% name on the PATH. A missing interpreter is an error naming the three,
%% never a syntax error of the reply's, which the model is asked to repair.
%% Exe is the whole path: a run stands in the reply's own directory.
python_interpreter(Python, Exe) :-
    (   Python \== none
    ->  Named = Python
    ;   getenv('PYTHON3', Found),
        Found \== ''
    ->  Named = Found
    ;   Named = python3
    ),
    (   os_which(Named, Path),
        \+ exists_directory(Path)
    ->  absolute_file_name(Path, Exe)
    ;   format(atom(Msg), 'cannot run ~w: --python PATH names the interpreter, else PYTHON3, else it is python3',
               [Named]),
        throw(error(codegen_error(python, Msg), python_interpreter/2))
    ).

%% A run writes a directory of its own: the reply, and whatever test
%% command the guard runs finds nothing but the reply beside it.
python_write(Code, Dir, File) :-
    tmp_file(codegen_python, Dir),
    (   catch(exists_directory(Dir), _, fail)
    ->  true
    ;   catch(make_directory(Dir), _, fail)
    ->  true
    ;   format(atom(Msg), 'cannot make ~s', [Dir]),
        throw(error(codegen_error(keep_dir, Msg), python_write/3))
    ),
    atom_concat(Dir, '/program.py', File),
    atom_codes(Code, Codes),
    (   catch(write_file_from_codes(File, Codes), _, fail)
    ->  true
    ;   format(atom(Msg2), 'cannot write ~s', [File]),
        throw(error(codegen_error(write, Msg2), python_write/3))
    ).

python_proc_run(Command, Timeout, Codes, Exit) :-
    catch(proc_run(Command, Timeout, Codes, Exit), Ball,
          throw(error(codegen_error(process, Ball), python_proc_run/4))).

python_limit(Max, Text, Limited) :-
    (   atom_length(Text, Length),
        Length > Max
    ->  sub_atom(Text, 0, Max, _, Limited)
    ;   Limited = Text
    ).

%% ---- the model call ----------------------------------------------------

python_llm(Prompt, Overrides, Reply) :-
    codegen_options(Overrides, Options),
    codegen_key_env(Overrides, KeyVar),
    llm_opt(Options, provider, Provider),
    codegen_base_url(Overrides, Provider, BaseUrl),
    format(atom(System),
           'You are a Python 3 programmer. Output only Python source, no Markdown fences, no explanation.',
           []),
    python_use_endpoint(Provider, BaseUrl, KeyVar),
    get_time(Start),
    codegen_chat([msg(system, System), msg(user, Prompt)], Overrides, Options, Reply),
    get_time(End),
    Seconds is End - Start,
    codegen_report_add(Seconds).

python_use_endpoint(Provider, BaseUrl, KeyVar) :-
    codegen_env_key_used(KeyVar),
    (   memberchk(Provider, [anthropic, openai])
    ->  retractall(llm_provider(Provider, _, _)),
        assertz(llm_provider(Provider, BaseUrl, KeyVar))
    ;   throw(error(llm_error(unknown_provider, Provider), python_llm/3))
    ).

codegen_python_strip_fence(Text, Code) :-
    (   sub_atom(Text, _, _, _, '```')
    ->  split_string(Text, "\n", "", Lines0),
        exclude(codegen_python_fence_line, Lines0, Lines),
        findall(A, ( member(L, Lines), atom_string(A, L) ), Atoms),
        atomic_list_concat(Atoms, '\n', Code)
    ;   Code = Text
    ).

codegen_python_fence_line(Line) :-
    sub_string(Line, 0, 3, _, '```').

%% ---- keep and budget ---------------------------------------------------

python_keep_attempt(none, _, _, _) :-
    !.
python_keep_attempt(dir(Dir), Attempt, Kind, Text) :-
    crypto_keep_file(Dir, Attempt, Kind, Text).

crypto_keep_file(Dir, Attempt, Kind, Text) :-
    python_keep_prepare(Dir),
    format(atom(Name), 'attempt-~w.~w', [Attempt, Kind]),
    atom_concat(Dir, '/', Prefix),
    atom_concat(Prefix, Name, File),
    atom_concat(Text, '\n', Terminated),
    atom_codes(Terminated, Codes),
    (   catch(write_file_from_codes(File, Codes), _, fail)
    ->  true
    ;   format(atom(Msg), 'cannot write ~s', [File]),
        throw(error(codegen_error(keep_dir, Msg), python_keep_attempt/4))
    ).

python_keep_prepare(Dir) :-
    (   catch(exists_directory(Dir), _, fail)
    ->  true
    ;   catch(make_directory(Dir), _, fail)
    ->  true
    ;   format(atom(Msg), 'cannot make the keep directory ~s', [Dir]),
        throw(error(codegen_error(keep_dir, Msg), python_keep_attempt/4))
    ).

python_budget_exhausted(none) :-
    !,
    fail.
python_budget_exhausted(Budget) :-
    codegen_report(report(_, _, _, _, _, Total, _)),
    Total >= Budget.

python_budget_error(Budget) :-
    codegen_report(report(_, _, _, _, _, Total, _)),
    format(atom(Msg), 'the run reached ~w tokens, its budget of ~w',
           [Total, Budget]),
    throw(error(codegen_error(budget_exceeded, Msg), codegen_python_from/4)).

%% ---- the command line --------------------------------------------------

python_cli :-
    current_prolog_flag(argv, [_|Args]),
    (   python_args(Args, args(_, _, _, _, Modes, _, _)),
        Modes == yes
    ->  python_modes_printed
    ;   python_args(Args, args(SpecFile, OutFile, Report, DryRun, _,
                               RunOptions, Overrides))
    ->  catch(python_main(SpecFile, OutFile, Report, DryRun, RunOptions,
                         Overrides),
              Ball,
              codegen_cli_failure(Report, Ball))
    ;   format("usage: cocolog -s coding/python/run.pl -- SPEC.txt [--goal G] [--python PATH] [--verified plain|guarded|tested] [--tests CMD] [--keep DIR] [--attempts N] [--timeout MS] [--budget N] [--expect FILE] [--dry-run] [--modes] [--provider P] [--model M] [--base-url U] [--effort E] [--report] [OUT.py]~n", []),
        halt(1)
    ).

%% --expect belongs to a program run: a reply the loop above accepted is
%% written alone in a directory of its own and run as `python3
%% program.py', and its standard output must match the file byte for
%% byte. A program that raises, or that has no end within --timeout, is
%% refused whatever it printed; what else it says on standard error is
%% not compared. The expected file is read before the first model call, so a typo
%% costs no generation; the comparison is after acceptance, so a mismatch
%% refuses the run with no repair: what was run is what the output came
%% from.
python_main(SpecFile, OutFile, Report, DryRun, RunOptions, Overrides) :-
    (   catch(read_file_to_codes(SpecFile, Codes), _, fail)
    ->  atom_codes(Spec, Codes)
    ;   format(atom(Msg), 'cannot read the requirement ~s', [SpecFile]),
        throw(error(codegen_error(spec_file, Msg), python_main/6))
    ),
    (   DryRun == yes
    ->  codegen_python_reading(Spec, Obligations),
        codegen_python_prompt(Spec, Obligations, none, Prompt),
        format("~s~n", [Prompt]),
        codegen_report_reset,
        codegen_report_print(Report)
    ;   python_run_option(RunOptions, expect, none, Expect0),
        python_expect_prepare(Expect0, Expect),
        codegen_python_from(Spec, Overrides, RunOptions, Code),
        (   Expect == none
        ->  true
        ;   python_expect(Expect, Code, RunOptions)
        ),
        python_write_output(OutFile, Code),
        codegen_report_print(Report)
    ).

python_expect_prepare(none, none) :-
    !.
python_expect_prepare(File, expect(File, Expected)) :-
    (   catch(read_file_to_codes(File, Codes), _, fail)
    ->  atom_codes(Expected, Codes)
    ;   format(atom(Msg), 'cannot read the expected output ~s', [File]),
        throw(error(codegen_error(expect_file, Msg),
                    python_expect_prepare/2))
    ).

python_expect(expect(File, Expected), Code, RunOptions) :-
    python_run_option(RunOptions, python, none, Python),
    python_run_option(RunOptions, timeout, 10000, Timeout),
    python_interpreter(Python, Exe),
    python_write(Code, Dir, _File),
    codegen_shell_quote(Exe, QExe),
    format(atom(Command), '~w program.py', [QExe]),
    atom_concat(Dir, '/stderr.txt', ErrFile),
    call_cleanup(once(( python_run_in(Dir, Command, '2>stderr.txt', Timeout, Got, Exit),
                        python_read_text(ErrFile, Err) )),
                 c_clean_dir(Dir)),
    (   Exit == 124
    ->  format(atom(End), ' (it did not end within ~w ms)', [Timeout])
    ;   sub_atom(Err, _, _, _, 'Traceback (most recent call last)')
    ->  End = ' (it raised)'
    ;   Got == Expected
    ->  End = none
    ;   End = ''
    ),
    (   End == none
    ->  true
    ;   python_limit(4000, Got, Shown),
        format(atom(Diag),
               'the output does not match ~s~w~nexpected:~n~s~nactual:~n~s~s',
               [File, End, Expected, Shown, Err]),
        throw(error(codegen_error(expect_failed, Diag), python_expect/3))
    ).

python_write_output(none, Code) :-
    !,
    format("~s~n", [Code]).
python_write_output(OutFile, Code) :-
    atom_concat(Code, '\n', Text),
    atom_codes(Text, TextCodes),
    (   catch(write_file_from_codes(OutFile, TextCodes), _, fail)
    ->  true
    ;   format("~s~n", [Code]),                 % paid for: it is not lost
        format(atom(Msg), 'cannot write ~s', [OutFile]),
        throw(error(codegen_error(output_file, Msg),
                    python_write_output/2))
    ).

python_modes_printed :-
    forall(member(Mode, [plain, guarded, tested]),
           format("~w~n", [Mode])).

%% args(Spec, Out, Report, DryRun, Modes, RunOptions, Overrides)
python_args(Args, Term) :-
    python_args(Args, args(none, none, no, no, no, [], []), Term).

python_args([], State, State) :-
    State = args(_, _, _, _, yes, _, _),
    !.
python_args([], State, State) :-
    State = args(Spec, _, _, _, _, _, _),
    Spec \== none,
    !.
python_args(['--goal', Goal|Rest], args(S, O, R, D, M, Run, Os), A) :-
    python_run_set(goal(Goal), Run, Run1),
    python_args(Rest, args(S, O, R, D, M, Run1, Os), A).
python_args(['--python', P|Rest], args(S, O, R, D, M, Run, Os), A) :-
    python_run_set(python(P), Run, Run1),
    python_args(Rest, args(S, O, R, D, M, Run1, Os), A).
python_args(['--verified', V|Rest], args(S, O, R, D, M, Run, Os), A) :-
    python_run_set(verified(V), Run, Run1),
    python_args(Rest, args(S, O, R, D, M, Run1, Os), A).
python_args(['--tests', C|Rest], args(S, O, R, D, M, Run, Os), A) :-
    python_run_set(tests(C), Run, Run1),
    python_args(Rest, args(S, O, R, D, M, Run1, Os), A).
python_args(['--keep', Dir|Rest], args(S, O, R, D, M, Run, Os), A) :-
    python_run_set(keep(dir(Dir)), Run, Run1),
    python_args(Rest, args(S, O, R, D, M, Run1, Os), A).
python_args(['--attempts', N|Rest], args(S, O, R, D, M, Run, Os), A) :-
    atom_number(N, V), integer(V), V > 0, !,
    python_run_set(attempts(V), Run, Run1),
    python_args(Rest, args(S, O, R, D, M, Run1, Os), A).
python_args(['--timeout', N|Rest], args(S, O, R, D, M, Run, Os), A) :-
    atom_number(N, V), integer(V), V > 0, !,
    python_run_set(timeout(V), Run, Run1),
    python_args(Rest, args(S, O, R, D, M, Run1, Os), A).
python_args(['--budget', N|Rest], args(S, O, R, D, M, Run, Os), A) :-
    atom_number(N, V), integer(V), V > 0, !,
    python_run_set(budget(V), Run, Run1),
    python_args(Rest, args(S, O, R, D, M, Run1, Os), A).
python_args(['--expect', File|Rest], args(S, O, R, D, M, Run, Os), A) :-
    python_run_set(expect(File), Run, Run1),
    python_args(Rest, args(S, O, R, D, M, Run1, Os), A).
python_args(['--dry-run'|Rest], args(S, O, R, _, M, Run, Os), A) :-
    python_args(Rest, args(S, O, R, yes, M, Run, Os), A).
python_args(['--modes'|Rest], args(S, O, R, D, _, Run, Os), A) :-
    python_args(Rest, args(S, O, R, D, yes, Run, Os), A).
python_args(['--report'|Rest], args(S, O, _, D, M, Run, Os), A) :-
    python_args(Rest, args(S, O, yes, D, M, Run, Os), A).
python_args(['--provider', P|Rest], args(S, O, R, D, M, Run, Os), A) :-
    python_args(Rest, args(S, O, R, D, M, Run, [provider(P)|Os]), A).
python_args(['--model', M|Rest], args(S, O, R, D, Modes, Run, Os), A) :-
    python_args(Rest, args(S, O, R, D, Modes, Run, [model(M)|Os]), A).
python_args(['--base-url', U|Rest], args(S, O, R, D, M, Run, Os), A) :-
    python_args(Rest, args(S, O, R, D, M, Run, [base_url(U)|Os]), A).
python_args(['--effort', E|Rest], args(S, O, R, D, M, Run, Os), A) :-
    python_args(Rest, args(S, O, R, D, M, Run, [effort(E)|Os]), A).
python_args(['--key-env', K|Rest], args(S, O, R, D, M, Run, Os), A) :-
    python_args(Rest, args(S, O, R, D, M, Run, [key_env(K)|Os]), A).
python_args(['--temperature', T|Rest], args(S, O, R, D, M, Run, Os), A) :-
    atom_number(T, V), number(V), V >= 0, !,
    python_args(Rest, args(S, O, R, D, M, Run, [temperature(V)|Os]), A).
python_args(['--max-tokens', N|Rest], args(S, O, R, D, M, Run, Os), A) :-
    atom_number(N, V), integer(V), V > 0, !,
    python_args(Rest, args(S, O, R, D, M, Run, [max_tokens(V)|Os]), A).
python_args([Arg|Rest], args(none, O, R, D, M, Run, Os), A) :-
    \+ python_flag(Arg),
    python_args(Rest, args(Arg, O, R, D, M, Run, Os), A).
python_args([Arg|Rest], args(S, none, R, D, M, Run, Os), A) :-
    S \== none,
    \+ python_flag(Arg),
    python_args(Rest, args(S, Arg, R, D, M, Run, Os), A).

python_run_set(Option, Options, [Option|Rest]) :-
    functor(Option, Key, _),
    exclude(python_run_key(Key), Options, Rest).

python_run_key(Key, Option) :-
    functor(Option, Key, _).

python_flag(Arg) :-
    atom(Arg),
    sub_atom(Arg, 0, 2, _, '--').

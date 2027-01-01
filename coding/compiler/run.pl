%% coding/compiler/run.pl -- a written program run on calls, as a process.
%%
%%     program_run(+Target, +Program, +Calls, -Result)
%%     program_run(+Target, +Program, +Calls, +Options, -Result)
%%     program_source(+Target, +Program, -Text)
%%
%% program_run/4 writes Program in Target (cocolog, python, c, cicilang)
%% into a fresh temporary directory, with a driver that makes each call of Calls --
%% Id-call(Function, Args) -- and runs the driver as a process of its own,
%% as a user of the program would. Result is outcomes(Pairs), each
%% Id-Outcome in the order of Calls, Outcome what the program gave:
%% value(V), raised(Kind), failed, error(Ball) or missing (no line came for
%% the call, or the program has no such function of so many arguments); or
%% failed(Stage, Text) where the program could not be
%% written or run. Options: keep(Dir), write into Dir and keep it;
%% timeout(Ms), the run's limit (120 000).
%%
%% An outcome is compared with program_call/4's (coding/ir/program.pl):
%% the two are the same term where the writer kept the IR's meaning.

:- use_module('coding/ir/program.pl').
:- use_module('coding/compiler/cocolog.pl').
:- use_module('coding/compiler/python.pl').
:- use_module('coding/compiler/c.pl').
:- use_module('coding/compiler/cicilang.pl').
:- use_module('coding/compile.pl').
:- use_module('coding/shell.pl').
:- use_module(library(process)).

program_run(Target, Program, Calls, Result) :-
    program_run(Target, Program, Calls, [], Result).

program_run(Target, Program, Calls, Options, Result) :-
    catch(pgr_run(Target, Program, Calls, Options, Result),
          error(invalid_program(Errors), _),
          Result = failed(check, Errors)).

program_source(cocolog, Program, Text) :-
    program_cocolog(Program, Text).
program_source(python, Program, Text) :-
    program_python(Program, Text).
program_source(c, Program, Text) :-
    program_c(Program, Text).
program_source(cicilang, Program, Text) :-
    program_cicilang(Program, Text).

pgr_run(Target, Program, Calls, Options, Result) :-
    program_source(Target, Program, Source),
    (   memberchk(keep(Dir), Options)
    ->  ( exists_directory(Dir) -> true ; make_directory(Dir) ),
        pgr_run_in(Dir, Target, Program, Source, Calls, Options, Result)
    ;   c_temp_dir(program_run, Dir),
        call_cleanup(once(pgr_run_in(Dir, Target, Program, Source, Calls, Options, Result)),
                     c_clean_dir(Dir))
    ).

pgr_run_in(Dir, Target, Program, Source, Calls, Options, Result) :-
    %% two minutes; ten for cicilang, whose compiler takes more than two for
    %% a driver of some thousand calls (3.1.0)
    (   memberchk(timeout(Ms), Options) -> true ; Target == cicilang -> Ms = 600000 ; Ms = 120000 ),
    Program = program(Name, _),
    pgr_files(Target, Program, Name, Dir, Source, Calls, Options, Cmd),
    atom_concat(Dir, '/stderr.txt', ErrFile),
    codegen_shell_quote(ErrFile, QErr),
    format(atom(Full), '{ ~w ; } 2>~w', [Cmd, QErr]),
    catch(proc_run(Full, Ms, OutCodes, Exit), Ball, ( OutCodes = [], Exit = error(Ball) )),
    (   catch(read_file_to_codes(ErrFile, ErrCodes), _, fail) -> true ; ErrCodes = [] ),
    atom_codes(Err, ErrCodes),
    pgr_outcomes(OutCodes, Calls, Pairs),
    (   Exit == 0
    ->  Result = outcomes(Pairs)
    ;   Result = failed(run(Exit), Err)
    ).

%% The files of one target, and the command that runs the driver.
pgr_files(cocolog, Program, Name, Dir, Source, Calls, _, Cmd) :-
    format(atom(File), '~w.pl', [Name]),
    format(atom(Driver), '~w_cases.pl', [Name]),
    atomic_list_concat([Dir, '/', File], Path),
    atomic_list_concat([Dir, '/', Driver], DriverPath),
    atom_codes(Source, SC),
    c_write_file(Path, SC, program_run/4),
    program_cocolog_driver(Program, File, Calls, DriverText),
    atom_codes(DriverText, DC),
    c_write_file(DriverPath, DC, program_run/4),
    current_prolog_flag(executable, Exe),
    codegen_shell_quote(Dir, QDir),
    codegen_shell_quote(Exe, QExe),
    format(atom(Cmd), 'cd ~w && ~w -s ~w', [QDir, QExe, Driver]).

pgr_files(python, Program, Name, Dir, Source, Calls, _, Cmd) :-
    format(atom(File), '~w.py', [Name]),
    format(atom(Driver), '~w_cases.py', [Name]),
    atomic_list_concat([Dir, '/', File], Path),
    atomic_list_concat([Dir, '/', Driver], DriverPath),
    atom_codes(Source, SC),
    c_write_file(Path, SC, program_run/4),
    program_python_driver(Program, File, Calls, DriverText),
    atom_codes(DriverText, DC),
    c_write_file(DriverPath, DC, program_run/4),
    codegen_shell_quote(Dir, QDir),
    format(atom(Cmd), 'cd ~w && python3 -I -B ~w', [QDir, Driver]).

%% C: the driver includes the program's file; clang builds the two as
%% one C17 program, as coding/compile.pl's checks build C, and runs it.
%% Each operation on doubles rounds by itself, as the IR's does: where a
%% machine has one, clang makes `x * x - y' a fused operation of its own.
pgr_files(c, Program, Name, Dir, Source, Calls, _, Cmd) :-
    format(atom(File), '~w.c', [Name]),
    format(atom(Driver), '~w_cases.c', [Name]),
    format(atom(Exe), '~w_cases', [Name]),
    atomic_list_concat([Dir, '/', File], Path),
    atomic_list_concat([Dir, '/', Driver], DriverPath),
    atom_codes(Source, SC),
    c_write_file(Path, SC, program_run/4),
    program_c_driver(Program, File, Calls, DriverText),
    atom_codes(DriverText, DC),
    c_write_file(DriverPath, DC, program_run/4),
    codegen_shell_quote(Dir, QDir),
    format(atom(Cmd), 'cd ~w && clang -std=c17 -O2 -ffp-contract=off -Wall -Wextra -o ~w ~w -lm && ./~w',
           [QDir, Exe, Driver, Exe]).

%% Cicilang's C mode: the C writer's Cicilang-safe output, built by
%% bin/cicilang (its checkout's library/ carries ccllib, its standard
%% library; an explicit -I ccllib path is passed where the checkout is
%% known) and run as its binary.
pgr_files(cicilang, Program, Name, Dir, Source, Calls, Options, Cmd) :-
    format(atom(File), '~w.c', [Name]),
    format(atom(Driver), '~w_cases.c', [Name]),
    format(atom(Exe), '~w_cases', [Name]),
    atomic_list_concat([Dir, '/', File], Path),
    atomic_list_concat([Dir, '/', Driver], DriverPath),
    atom_codes(Source, SC),
    c_write_file(Path, SC, program_run/4),
    program_cicilang_driver(Program, File, Calls, DriverText),
    atom_codes(DriverText, DC),
    c_write_file(DriverPath, DC, program_run/4),
    codegen_shell_quote(Dir, QDir),
    codegen_shell_quote(Exe, QExe),
    codegen_shell_quote(Driver, QDriver),
    cicilang_binary(Options, Bin),
    codegen_shell_quote(Bin, QBin),
    cicilang_ccllib_flags(Options, CcllibFlags),
    cicilang_cocolog_prefix(CocologPrefix),
    format(atom(Cmd),
           'cd ~w && ~w~w -std=c17 -O2 -Wall -Wextra ~w-o ~w ~w -lm 1>&2 && ./~w',
           [QDir, CocologPrefix, QBin, CcllibFlags, QExe, QDriver, QExe]).

%% Compatibility: files and command with no options.
pgr_files(Target, Program, Name, Dir, Source, Calls, Cmd) :-
    pgr_files(Target, Program, Name, Dir, Source, Calls, [], Cmd).

%% Each line case(Id, Outcome), read back as a term, a "..." a string (a
%% string value, since 2.6.0); a call no line names is missing. What a file
%% printed as it was loaded, with no newline at its end, stands before the
%% first one.
pgr_outcomes(Codes, Calls, Pairs) :-
    pgr_lines(Codes, Lines),
    current_prolog_flag(double_quotes, DQ),
    setup_call_cleanup(
        set_prolog_flag(double_quotes, string),
        findall(Id-O, ( member(L, Lines),
                        once(( sub_atom(L, B, _, _, 'case('), sub_atom(L, B, _, 0, L1),
                               catch(read_term_from_atom(L1, case(Id, O), []), _, fail) )) ),
                Got),
        set_prolog_flag(double_quotes, DQ)),
    findall(Id-O, ( member(Id-_, Calls), ( memberchk(Id-O0, Got) -> O = O0 ; O = missing ) ), Pairs).

pgr_lines(Codes, Lines) :-
    atom_codes(Text, Codes),
    atomic_list_concat(Parts, '\n', Text),
    exclude(==(''), Parts, Lines).

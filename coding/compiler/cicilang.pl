%% coding/compiler/cicilang.pl -- the program IR written as C for Cicilang.
%%
%%     program_cicilang(+Program, -Text)
%%     program_cicilang_driver(+Program, +ProgramFile, +Calls, -Text)
%%     program_cicilang_name(+Program, +Function, -Name)
%%
%% For now Cicilang is supported in its C mode only: the program is written
%% by coding/compiler/c.pl's C17 writer with the adaptations Cicilang's safe
%% part needs (its memory-list and PG_str/PG_list pointers live in uintptr_t
%% slots and are cast at use), and run by Cicilang's bin/cicilang. Cicilang's
%% C standard library is ccllib: its checkout ships library/ccllib, found on
%% the include path by the compiler wrapper and passed explicitly by the
%% target command when the checkout is known. When Bugyguard gains a C++
%% writer, cicilang++ will be added beside this target.
%%
%% The checkout is found as for coding/repo/c_facts.pl: option
%% cicilang_home(Dir) or cicilang_dir(Dir), else $CICILANG_HOME, else the
%% first of $HOME/saman-pasha/cicilang, $HOME/cicilang,
%% /home/user/saman-pasha/cicilang and /home/user/cicilang whose
%% bin/cicilang and library modules are present. $CICILANG_BIN names the
%% command directly. $COCOLOG, when present, is Cicilang's Cocolog checkout
%% directory; otherwise the directory of this process's cocolog executable is
%% used where it holds cocolog.

:- use_module('coding/ir/program.pl').
:- use_module('coding/compiler/c.pl').
:- use_module('coding/shell.pl').

program_cicilang(Program, Text) :-
    program_check(Program, Errors),
    (   Errors == []
    ->  true
    ;   throw(error(invalid_program(Errors), program_cicilang/2))
    ),
    program_systems(Program, Sys),
    (   Sys == []
    ->  true
    ;   throw(error(invalid_program([systems_code(cicilang, Sys)]), program_cicilang/2))
    ),
    program_c_dialect(Program, cicilang, Text).

program_cicilang_driver(Program, File, Calls, Text) :-
    program_c_driver_dialect(Program, File, Calls, cicilang, Text).

program_cicilang_name(Program, F, Name) :-
    program_c_name(Program, F, Name).

%% ---- the Cicilang checkout and its ccllib standard library ----------------------

cicilang_home(Options, Home) :-
    (   memberchk(cicilang_home(H0), Options) -> Home = H0
    ;   memberchk(cicilang_dir(H1), Options) -> Home = H1
    ;   getenv('CICILANG_HOME', H2), H2 \== '' -> Home = H2
    ;   getenv('HOME', Base),
        findall(C, ( member(R, ['/saman-pasha/cicilang', '/cicilang']),
                    atom_concat(Base, R, C) ), Cs0),
        append(Cs0, ['/home/user/saman-pasha/cicilang', '/home/user/cicilang'], Cs),
        member(Home, Cs),
        cicilang_checkout_ready(Home)
    ).

cicilang_checkout_ready(Dir) :-
    atom_concat(Dir, '/bin/cicilang', Bin), exists_file(Bin),
    atom_concat(Dir, '/library/cicilang.so', Lib), exists_file(Lib),
    atom_concat(Dir, '/library/ccl_llvm.so', Llvm), exists_file(Llvm).

cicilang_binary(Options, Bin) :-
    (   getenv('CICILANG_BIN', B0), B0 \== '' -> Bin = B0
    ;   cicilang_home(Options, Home) -> atom_concat(Home, '/bin/cicilang', Bin)
    ;   Bin = cicilang
    ).

cicilang_available(Options) :-
    cicilang_binary(Options, Bin),
    Bin \== cicilang,
    exists_file(Bin).

%% The explicit ccllib include path: C code generated for Cicilang may use
%% the ccllib macros by their .pl name (e.g. #include <vector.pl>); the
%% compiler wrapper also adds the checkout's library/ itself.
cicilang_ccllib_flags(Options, Flags) :-
    (   cicilang_home(Options, Home),
        atom_concat(Home, '/library/ccllib', Dir),
        exists_directory(Dir)
    ->  codegen_shell_quote(Dir, QDir),
        format(atom(Flags), '-I ~w ', [QDir])
    ;   Flags = ''
    ).

%% Cicilang's bin/cicilang uses COCOLOG to find the cocolog binary.
cicilang_cocolog_dir(C) :-
    (   getenv('COCOLOG', C0), C0 \== '' ->
        (   exists_file(C0),
            file_directory_name(C0, CD),
            atom_concat(CD, '/cocolog', Sib),
            exists_file(Sib)
        ->  C = CD
        ;   C = C0
        )
    ;   current_prolog_flag(executable, Exe),
        file_directory_name(Exe, C),
        atom_concat(C, '/cocolog', Sib), exists_file(Sib)
    ),
    !.

cicilang_cocolog_prefix(Prefix) :-
    (   cicilang_cocolog_dir(C) -> true ; fail
    ),
    codegen_shell_quote(C, QC),
    format(atom(Prefix), 'COCOLOG=~w ', [QC]).
cicilang_cocolog_prefix('').

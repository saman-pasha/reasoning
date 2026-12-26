%% library(reasoning/coding/repo/c_facts) -- C and C++ files read by
%% cicilang, made facts (2.37.0; REPOSITORY-PLAN.md, stage 5's general
%% path).
%%
%% cicilang (github.com/saman-pasha/cicilang, a C and C++ compiler written
%% on cocolog) reads a file whole -- its preprocessor, its #includes, C17,
%% C23 and C++ to C++26 -- into an AST of terms (cicilang_ast/2). This
%% module runs that reader in a child process, takes its AST back as a term,
%% and makes it facts the reasoning asks: what a file defines, declares and
%% calls, the fields a function reads, the types, the tables of rows. Each
%% fact says where it stands, at(File, Line).
%%
%%     c_facts_available(+Options)                    cicilang is there, built,
%%                                                    and c_facts_store/0 holds
%%     c_facts_store                                  this Cocolog has the embedded
%%                                                    store in which the child
%%                                                    keeps its reads
%%     c_facts_ast(+File, +Options, -Unit)
%%     c_facts_read(+File, +Options, -Facts)
%%     c_facts_of_unit(+Unit, +File, -Facts)
%%     c_facts_function(+Unit, +Name, -Function)
%%     c_facts_type_text(+Type, -Text)
%%     c_facts_save(+Facts, +File)
%%
%% Options: defines(Ds) (each 'NAME' or 'NAME=VALUE', as -D gives them),
%% includes(Dirs) (as -I gives them), cicilang(Dir) (the checkout, its
%% library/cicilang.so built; else $CICILANG_HOME, else the first of
%% $HOME/saman-pasha/cicilang, $HOME/cicilang, /home/user/saman-pasha/cicilang
%% and /home/user/cicilang that has it built), kb(Dir) (the store cicilang keeps the
%% headers it read in, read once: else $TMPDIR/reasoning-cicilang-kb),
%% timeout(Ms) (600000), typedefs(Names) and auto_types(false)
%% (c_facts_ast/3).
%%
%% THE FACTS (c_facts_of_unit/3), each with at(File, Line):
%%   c_function(Name, Storage, Type, Params, at(F, L))  a definition
%%   c_param(Function, I, Name, Type)                   from 1
%%   c_prototype(Name, Type, at(F, L))                  a declaration of a function
%%   c_call(Function, Callee, at(F, L))                 each call by name
%%   c_local(Function, Name, Type, at(F, L))            a local's declaration
%%   c_field(Function, Path, at(F, L))                  a field read or set,
%%                                                      `Type->field' where the
%%                                                      base's type is known
%%   c_global(Name, Storage, Type, at(F, L))            a variable at file scope
%%   c_typedef(Name, Type, at(F, L))
%%   c_struct(Tag, Kind, at(F, L)) and c_member(Tag, Field, Type)
%%   c_define(Name, Text, at(F, L))                     a #define, whole
%%   c_include(File, Included)
%%   c_row(Global, Values, at(F, L))                    a row of a table of
%%                                                      rows: its strings,
%%                                                      integers and names
%% and in C++: a name in a namespace or a class is qualified (`geo::twice',
%% `Box::area'); a class is c_struct(Name, class | struct, At), its methods
%% and constructors c_function(Class::Name, method | ctor, Type, Params,
%% At), c_base(Class, Base); a call of a method is the receiver's type's
%% (`Box::area') where the receiver's type is known, method(Name) where it
%% is not.
%% Types are texts, as C and C++ write them (`PL_thread_info_t *',
%% `const char *', `const Point &', `geo::Point').
%%
%% c_facts_function/3 gives a definition as coding/repo/c_reader.pl's tree,
%% function(Name, Params, Body), so swipl_ir.pl translates what cicilang
%% read as it translates c_reader's.

:- module(c_facts,
          [ c_facts_available/1,
            c_facts_store/0,
            c_facts_ast/3,
            c_facts_read/3,
            c_facts_of_unit/3,
            c_facts_function/3,
            c_facts_type_text/2,
            c_facts_save/2
          ]).

:- use_module(library(process)).
:- use_module(library(os)).

%% ---- the reading, in a child process --------------------------------------------

c_facts_read(File, Options, Facts) :-
    c_facts_ast(File, Options, Unit),
    absolute_file_name(File, AF),
    c_facts_of_unit(Unit, AF, Facts).

%% the unit of File. Where a first read finds a statement `T * v;' whose
%% value nothing uses and T names no variable of the file, T is a type of
%% a header the read did not see: the file is read again through a
%% wrapper that declares each such name an opaque type, and the file's own
%% unit is the answer (auto_types(false) reads once). typedefs(Names)
%% declares names so from the first read.
c_facts_ast(File, Options, Unit) :-
    absolute_file_name(File, AF),
    (   memberchk(typedefs(Ts0), Options) -> true ; Ts0 = [] ),
    cf_read(AF, Options, Ts0, U0),
    (   \+ memberchk(auto_types(false), Options),
        cf_unknown_types(U0, New), subtract(New, Ts0, New1), New1 \== []
    ->  append(Ts0, New1, Ts1),
        cf_read(AF, Options, Ts1, Unit)
    ;   Unit = U0
    ).

%% the names a statement `T * v;' takes for a value with no variable of
%% the name: types of an unseen header
cf_unknown_types(Unit, Ts) :-
    findall(V, ( cf_sub(Unit, var(V, _, _)) ; cf_sub(Unit, param(_, V)) ), Vs),
    findall(T, ( cf_sub(Unit, expr(_, bin(*, id(T), id(_)))), \+ memberchk(T, Vs) ), Ts0),
    sort(Ts0, Ts).

cf_read(AF, Options, Types, Unit) :-
    cf_cicilang_dir(Options, CD),
    atom_concat(CD, '/library/cicilang.so', SO),
    (   exists_file(SO) -> true ; throw(error(existence_error(cicilang, SO), c_facts_ast/3)) ),
    (   memberchk(defines(Ds0), Options) -> true ; Ds0 = [] ),
    (   memberchk(includes(Is0), Options) -> true ; Is0 = [] ),
    findall(define(D), member(D, Ds0), Ds),
    maplist([I, A]>>absolute_file_name(I, A), Is0, Is),
    cf_kb_dir(Options, KB),
    (   memberchk(timeout(TO), Options) -> true ; TO = 600000 ),
    cf_tmp_base(Base),
    atom_concat(Base, '.pl', Prog),
    atom_concat(Base, '.ast', Out),
    %% THE FILE ITSELF, or a copy that declares the opaque types: since
    %% cicilang 1.6.161 its store keys a read by the macros it begins
    %% with, so the file read under other -D's is read again, and served
    %% from the store where it was read under the same ones (2.44.0;
    %% through 2.43.0 every read was a fresh copy, as the store kept a read
    %% by its path and time alone). A copy carries the opaque types on its
    %% first line, and the lines of its own items and statements are taken
    %% one back to the file's (cicilang's tree keeps the lines of the text
    %% it reads: a #line moves its diagnostics' places, not the tree's).
    %% The file's directory is the first of the include path, where its
    %% quoted #include lines look
    (   Types == []
    ->  Read = AF, Copy = no
    ;   file_name_extension(_, Ext, AF), file_name_extension(Base, Ext, Read),
        findall(L, ( nth1(K, Types, T), format(atom(L), 'typedef struct cf_opaque_~w ~w;', [K, T]) ), Ls),
        atomic_list_concat(Ls, ' ', TL),
        read_file_to_codes(AF, FCs), atom_codes(FT, FCs),
        format(atom(WT), '~w~n~w', [TL, FT]),
        cf_write(Read, WT), Copy = yes
    ),
    file_directory_name(AF, FDir),
    Is1 = [FDir|Is],
    format(atom(PT),
':- use_module(library(cicilang)).~nc_facts_child :- ccl_kb_ready, ccl_set_lang(~q), ccl_pp_cmdline(~q), retractall(ccl_include_dir(_)), forall(member(I, ~q), assertz(ccl_include_dir(I))), catch(( cicilang_ast(~q, U), R = ok(U) ), E, R = error(E)), open(~q, write, S), write_canonical(S, R), write(S, \'.\'), nl(S), close(S).~n',
           [Read, Ds, Is1, Read, Out]),
    cf_write(Prog, PT),
    current_prolog_flag(executable, Exe),
    (   getenv('COCOLOG_LIBRARY', L0) -> true ; L0 = '' ),
    format(atom(Cmd), 'COCOLOG_LIBRARY=''~w/library:~w'' ''~w'' --embed ''~w'' query "ensure_loaded(''~w''), c_facts_child" < /dev/null',
           [CD, L0, Exe, KB, Prog]),
    proc_run(Cmd, TO, OutCs, Status),
    (   exists_file(Out), catch(cf_read_term(Out, R), _, fail)
    ->  true
    ;   atom_codes(OA, OutCs), R = error(child(Status, OA))
    ),
    catch(delete_file(Prog), _, true), catch(delete_file(Out), _, true),
    (   Copy == yes -> catch(delete_file(Read), _, true) ; true ),
    (   R = ok(unit(Items0)) -> true
    ;   R = error(E0), Copy == yes -> cf_error_place(E0, Read, AF, E), throw(error(cicilang(E), c_facts_ast/3))
    ;   R = error(E) -> throw(error(cicilang(E), c_facts_ast/3))
    ),
    exclude(cf_wrapper_item, Items0, Items1),
    (   Copy == yes -> cf_shift(Items1, Items) ; Items = Items1 ),
    Unit = unit(Items).

%% an error names the file and its line, not the copy's
cf_error_place(X, Read, AF, Y) :- X == Read, !, Y = AF.
cf_error_place(line(N), _, _, line(N1)) :- integer(N), !, N1 is max(1, N - 1).
cf_error_place(X, Read, AF, Y) :-
    compound(X), !, X =.. [F|As], maplist([A, B]>>cf_error_place(A, Read, AF, B), As, Bs), Y =.. [F|Bs].
cf_error_place(X, _, _, X).

%% what the copy adds: the opaque types
cf_wrapper_item(typedef(_, [var(_, base(_, [struct(N, _)]), _)])) :- atom(N), sub_atom(N, 0, _, _, cf_opaque_).

%% the copy's lines one back, an included file's left as they are
cf_shift(X, X) :- \+ compound(X), !.
cf_shift(include(L, S, R), include(L1, S, R)) :- !, L1 is L - 1.
cf_shift(X, Y) :- is_list(X), !, maplist(cf_shift, X, Y).
cf_shift(X, Y) :-
    X =.. [F|As], maplist(cf_shift, As, Bs),
    (   Bs = [L|Rest], integer(L), cf_lined(F)
    ->  L1 is L - 1, Y =.. [F, L1|Rest]
    ;   Y =.. [F|Bs]
    ).

cf_lined(F) :-
    memberchk(F, [directive, static_assert, function, declaration, typedef, declare, if, while, do, for,
                  return, break, continue, goto, switch, case, default, label, expr, defer,
                  namespace, method, ctor, dtor, template, using, friend, try, enum, asm, co_return]).


c_facts_available(Options) :-
    cf_cicilang_dir(Options, CD),
    atom_concat(CD, '/library/cicilang.so', SO), exists_file(SO),
    c_facts_store.

%% asked once a process, of a store opened and thrown away: a Cocolog built
%% with `make EMBED=0' has none (2.107.1; the child then ended with exit 1
%% and no word)
c_facts_store :-
    (   catch(nb_getval('$cf_store', S0), _, fail)
    ->  S0 == yes
    ;   current_prolog_flag(executable, Exe), cf_tmp_base(Dir),
        format(atom(Cmd), '\'~w\' --embed \'~w\' query true < /dev/null > /dev/null 2>&1; S=$?; rm -rf \'~w\'; exit $S', [Exe, Dir, Dir]),
        (   proc_run(Cmd, 60000, _, 0) -> S = yes ; S = no ),
        nb_setval('$cf_store', S), S == yes
    ).

cf_cicilang_dir(Options, D) :-
    (   memberchk(cicilang(D), Options) -> true
    ;   getenv('CICILANG_HOME', D), D \== '' -> true
    ;   ( getenv('HOME', H) -> true ; H = '' ),
        findall(C, ( member(R, ['/saman-pasha/cicilang', '/cicilang']), atom_concat(H, R, C) ), Cs0),
        append(Cs0, ['/home/user/saman-pasha/cicilang', '/home/user/cicilang'], Cs),
        (   member(D, Cs), atom_concat(D, '/library/cicilang.so', SO), exists_file(SO) -> true
        ;   Cs = [D|_]
        )
    ).

cf_kb_dir(Options, D) :-
    (   memberchk(kb(D), Options) -> true
    ;   ( getenv('TMPDIR', T), T \== '' -> true ; T = '/tmp' ),
        atom_concat(T, '/reasoning-cicilang-kb', D)
    ).

cf_tmp_base(B) :-
    ( getenv('TMPDIR', T), T \== '' -> true ; T = '/tmp' ),
    os_pid(P), get_time(Now), N is round(Now * 1000) mod 100000000,
    format(atom(B), '~w/c_facts_~w_~w', [T, P, N]).

cf_write(File, Text) :-
    atom_codes(Text, Cs), write_file_from_codes(File, Cs).

cf_read_term(File, T) :-
    read_file_to_codes(File, Cs), atom_codes(A, Cs),
    sub_atom(A, B, _, 0, '.\n'), !,
    sub_atom(A, 0, B, _, TA),
    term_to_atom(T, TA).

%% ---- the facts --------------------------------------------------------------------

c_facts_of_unit(unit(Items), File, Facts) :-
    findall(F, ( member(I, Items), cf_item_fact(I, File, F) ), Facts0),
    list_to_set(Facts0, Facts).

%% a name qualified by its scope
cf_qualify(S, N, Q) :- atomic_list_concat([S, '::', N], Q).

%% a fact of a scope's item, its own names qualified
cf_scoped_fact(S, F0, F) :-
    (   F0 =.. [K, N|Rest], memberchk(K, [c_function, c_prototype, c_global, c_typedef, c_struct, c_param, c_call,
                                         c_local, c_field, c_row, c_method, c_base]), atom(N)
    ->  cf_qualify(S, N, QN), F1 =.. [K, QN|Rest]
    ;   F1 = F0
    ),
    (   F1 = c_member(T, M, Ty), atom(T) -> cf_qualify(S, T, QT), F = c_member(QT, M, Ty) ; F = F1 ).

c_facts_save(Facts, File) :-
    findall(L, ( member(F, Facts), format(atom(L), '~q.', [F]) ), Ls),
    atomic_list_concat(Ls, '\n', T0), atom_concat(T0, '\n', T),
    cf_write(File, T).

cf_item_fact(namespace(_, N, Items), File, F) :- !,
    member(I, Items), cf_item_fact(I, File, F0),
    ( atom(N) -> cf_scoped_fact(N, F0, F) ; F = F0 ).
cf_item_fact(include(_, _, file(Inc, _, unit(Items))), File, F) :- !,
    (   F = c_include(File, Inc)
    ;   member(I, Items), cf_item_fact(I, Inc, F)
    ).
cf_item_fact(directive(L, Text), File, c_define(N, Text, at(File, L))) :-
    atom_concat('#define ', R, Text), !,
    cf_define_name(R, N).
cf_item_fact(function(L, St, Ret, Name, Ps, Var, Body), File, F) :- !,
    c_facts_type_text(fn(Ret, Ps, Var), T),
    (   F = c_function(Name, St, T, PTs, at(File, L)),
        findall(PN-PT, ( member(param(Ty, PN), Ps), c_facts_type_text(Ty, PT) ), PTs)
    ;   nth1(I, Ps, param(Ty, PN)), c_facts_type_text(Ty, PT), F = c_param(Name, I, PN, PT)
    ;   cf_body_fact(Body, Name, Ps, File, L, F)
    ).
cf_item_fact(declaration(L, St, _, Vars), File, F) :- !,
    member(var(N, Ty, Init), Vars),
    c_facts_type_text(Ty, T),
    (   Ty = fn(_, _, _) -> F = c_prototype(N, T, at(File, L))
    ;   (   F = c_global(N, St, T, at(File, L))
        ;   Init = init(Rows), member(item(_, init(Cells)), Rows), cf_row_values(Cells, Vs),
            F = c_row(N, Vs, at(File, L))
        )
    ).
cf_item_fact(typedef(L, Vars), File, F) :- !,
    member(var(N, Ty, _), Vars),
    (   c_facts_type_text(Ty, T), F = c_typedef(N, T, at(File, L))
    ;   cf_struct_fact(Ty, File, L, F)
    ).
cf_item_fact(declare(L, Ty), File, F) :- !, cf_struct_fact(Ty, File, L, F).

%% the struct a type defines, and its members; a C++ class, its methods,
%% constructors and bases
cf_struct_fact(base(_, Specs), File, L, F) :-
    member(S, Specs), S =.. [K, Tag, Ms], memberchk(K, [struct, union]), is_list(Ms), atom(Tag),
    (   F = c_struct(Tag, K, at(File, L))
    ;   member(member(MT, MN, _), Ms), c_facts_type_text(MT, T), F = c_member(Tag, MN, T)
    ).
cf_struct_fact(base(_, Specs), File, L, F) :-
    member(class(Key, Name, Bases, Ms), Specs), atom(Name), is_list(Ms),
    (   F = c_struct(Name, Key, at(File, L))
    ;   member(B, Bases), cf_base_name(B, BN), F = c_base(Name, BN)
    ;   member(member(MT, MN, _), Ms), c_facts_type_text(MT, T), F = c_member(Name, MN, T)
    ;   member(method(ML, _, Ret, MN, Ps, Var, Body), Ms),
        cf_item_fact(function(ML, method, Ret, MN, Ps, Var, Body), File, F0), cf_scoped_fact(Name, F0, F)
    ;   member(ctor(ML, _, Ps, _, Body), Ms),
        cf_item_fact(function(ML, ctor, base([], [void]), Name, Ps, false, Body), File, F0), cf_scoped_fact(Name, F0, F)
    ).

cf_base_name(B, N) :- cf_sub(B, typedef(T)), !, cf_name_text(T, N).
cf_base_name(B, N) :- cf_sub(B, N), atom(N), \+ memberchk(N, [(public), (private), (protected), (virtual)]), !.

%% a name as written: `geo::Point'
cf_name_text(scoped(Ns, N), T) :- !, append(Ns, [N], All), maplist([X, Y]>>( atom(X) -> Y = X ; format(atom(Y), '~w', [X]) ), All, Ws), atomic_list_concat(Ws, '::', T).
cf_name_text(N, N) :- atom(N), !.
cf_name_text(X, T) :- format(atom(T), '~q', [X]).

cf_define_name(R, N) :-
    atom_codes(R, Cs),
    cf_ident(Cs, NCs), NCs \== [], atom_codes(N, NCs).

cf_ident([C|Cs], [C|Ns]) :- ( code_type(C, csym) ), !, cf_ident(Cs, Ns).
cf_ident(_, []).

%% a row of a table: its cells, each a string, an integer or a name
cf_row_values(Cells, Vs) :-
    maplist([item(_, X), V]>>cf_cell(X, V), Cells, Vs).

cf_cell(str(Cs), S) :- !, atom_codes(A, Cs), atom_string(A, S).
cf_cell(int(N), N) :- !.
cf_cell(id(N), N) :- !.
cf_cell(cast(_, X), V) :- !, cf_cell(X, V).
cf_cell(X, other(X)).

%% what a function's body says: its calls, its locals, the fields it reads
cf_body_fact(Body, Fn, Ps, File, _, F) :-
    findall(PN-PT, ( member(param(Ty, PN), Ps), c_facts_type_text(Ty, PT) ), Env0),
    findall(N-T, ( cf_sub(Body, declaration(_, _, _, Vs)), member(var(N, Ty, _), Vs), c_facts_type_text(Ty, T) ), Env1),
    append(Env0, Env1, Env),
    (   cf_sub_line(Body, 0, call(CE, _), L), cf_callee(CE, Env, C), F = c_call(Fn, C, at(File, L))
    ;   cf_sub(Body, declaration(L, _, _, Vs)), member(var(N, Ty, _), Vs), c_facts_type_text(Ty, T),
        F = c_local(Fn, N, T, at(File, L))
    ;   cf_sub_line(Body, 0, X, L), ( X = arrow(_, _) ; X = member(_, _) ),
        cf_path_text(X, Env, P), F = c_field(Fn, P, at(File, L))
    ).

%% whom a call calls: a function by its name, a method by its receiver's
%% type where that is known
cf_callee(id(C), _, C) :- !.
cf_callee(scoped(Ns, N), _, C) :- !, cf_name_text(scoped(Ns, N), C).
cf_callee(member(id(V), M), Env, C) :- memberchk(V-T, Env), cf_class_of(T, Cl), !, cf_qualify(Cl, M, C).
cf_callee(arrow(id(V), M), Env, C) :- memberchk(V-T, Env), cf_class_of(T, Cl), !, cf_qualify(Cl, M, C).
cf_callee(member(_, M), _, method(M)) :- !.
cf_callee(arrow(_, M), _, method(M)) :- !.

%% the class a variable's type names: `const geo::Point &' is geo::Point
cf_class_of(T, Cl) :-
    atomic_list_concat(Ws0, ' ', T),
    exclude([W]>>memberchk(W, [const, volatile, '&', '&&', '*', struct, class, union]), Ws0, [Cl]).

%% a subterm, with the line of the statement it stands in
cf_sub_line(X, L, X, L).
cf_sub_line(X, L0, Y, L) :-
    compound(X),
    ( cf_stmt_line(X, L1) -> true ; L1 = L0 ),
    X =.. [_|As], member(A, As), cf_sub_line(A, L1, Y, L).

cf_stmt_line(X, L) :-
    X =.. [F, L|_], integer(L),
    memberchk(F, [if, while, do, for, return, break, continue, goto, switch, case, default, label, expr,
                  declaration, defer]).

cf_sub(X, X).
cf_sub(X, Y) :- compound(X), X =.. [_|As], member(A, As), cf_sub(A, Y).

%% a field's path: `Type->field' where the base is a variable of a known
%% type, else the path as written
cf_path_text(arrow(id(V), Fd), Env, P) :- memberchk(V-T, Env), sub_atom(T, B, _, 0, ' *'), !,
    sub_atom(T, 0, B, _, T0), atomic_list_concat([T0, '->', Fd], P).
cf_path_text(member(id(V), Fd), Env, P) :- memberchk(V-T, Env), !,
    ( cf_class_of(T, Cl) -> true ; Cl = T ), atomic_list_concat([Cl, '.', Fd], P).
cf_path_text(arrow(E, Fd), Env, P) :- !, cf_expr_path(E, Env, P0), atomic_list_concat([P0, '->', Fd], P).
cf_path_text(member(E, Fd), Env, P) :- !, cf_expr_path(E, Env, P0), atomic_list_concat([P0, '.', Fd], P).

cf_expr_path(id(V), _, V) :- !.
cf_expr_path(X, Env, P) :- ( X = arrow(_, _) ; X = member(_, _) ), !, cf_path_text(X, Env, P).
cf_expr_path(index(E, _), Env, P) :- !, cf_expr_path(E, Env, P0), atom_concat(P0, '[]', P).
cf_expr_path(_, _, '?').

%% ---- types, as C writes them ------------------------------------------------------

c_facts_type_text(base(Qs, Specs), T) :- !,
    maplist(cf_spec_text, Specs, Ws0), append(Qs, Ws0, Ws1), exclude(==(''), Ws1, Ws),
    atomic_list_concat(Ws, ' ', T).
c_facts_type_text(ptr(Qs, Ty), T) :- !,
    c_facts_type_text(Ty, T0),
    (   Qs == [] -> atom_concat(T0, ' *', T)
    ;   atomic_list_concat(Qs, ' ', QT), atomic_list_concat([T0, ' * ', QT], T)
    ).
c_facts_type_text(arr(_, Ty), T) :- !, c_facts_type_text(Ty, T0), atom_concat(T0, ' []', T).
c_facts_type_text(fn(R, Ps, V), T) :- !,
    c_facts_type_text(R, RT),
    findall(PT, ( member(param(PTy, _), Ps), c_facts_type_text(PTy, PT) ), PTs0),
    ( V == true -> append(PTs0, ['...'], PTs) ; PTs = PTs0 ),
    atomic_list_concat(PTs, ', ', PA),
    format(atom(T), '~w (~w)', [RT, PA]).
c_facts_type_text(block(_, Ty), T) :- !, c_facts_type_text(Ty, T0), atom_concat(T0, ' ^', T).
c_facts_type_text(ref(_, Ty), T) :- !, c_facts_type_text(Ty, T0), atom_concat(T0, ' &', T).
c_facts_type_text(rref(_, Ty), T) :- !, c_facts_type_text(Ty, T0), atom_concat(T0, ' &&', T).
c_facts_type_text(X, T) :- format(atom(T), '~q', [X]).

cf_spec_text(typedef(N), T) :- !, cf_name_text(N, T).
cf_spec_text(class(K, N, _, _), T) :- !, ( atom(N) -> atomic_list_concat([K, N], ' ', T) ; T = K ).
cf_spec_text(struct(N, _), T) :- !, ( atom(N) -> atomic_list_concat([struct, N], ' ', T) ; T = struct ).
cf_spec_text(union(N, _), T) :- !, ( atom(N) -> atomic_list_concat([union, N], ' ', T) ; T = union ).
cf_spec_text(enum(N, _), T) :- !, ( atom(N) -> atomic_list_concat([enum, N], ' ', T) ; T = enum ).
cf_spec_text(S, S) :- atom(S), !.
cf_spec_text(S, T) :- format(atom(T), '~q', [S]).

%% ---- a definition as c_reader.pl's tree ------------------------------------------

c_facts_function(unit(Items), Name, function(Name, Params, Body)) :-
    (   member(function(_, _, _, Name, Ps, _, B), Items)
    ;   member(include(_, _, file(_, _, U)), Items), c_facts_function(U, Name, function(Name, Params, Body))
    ), !,
    (   var(Body)
    ->  findall(param(T, N), ( member(param(Ty, N), Ps), c_facts_type_text(Ty, T) ), Params),
        cf_stmt_list(B, Body)
    ;   true
    ).

cf_stmt_list(block(Items), Ss) :- !, cf_stmts(Items, Ss).
cf_stmt_list(S, Ss) :- cf_stmts([S], Ss).

cf_stmts([], []).
cf_stmts([S|Ss], Out) :-
    cf_stmt(S, R),
    ( is_list(R) -> append(R, Rest, Out) ; Out = [R|Rest] ),
    cf_stmts(Ss, Rest).

cf_stmt(block(Items), block(Ss)) :- !, cf_stmts(Items, Ss).
cf_stmt(declaration(_, _, _, [var(N, Ty, I)]), decl(T, N, IE)) :- !,
    c_facts_type_text(Ty, T), cf_init(I, IE).
cf_stmt(declaration(_, _, _, Vars), block(Ds)) :- !,
    findall(decl(T, N, IE), ( member(var(N, Ty, I), Vars), c_facts_type_text(Ty, T), cf_init(I, IE) ), Ds).
cf_stmt(if(_, C, Th, El), if(IC, ITh, IEl)) :- !,
    cf_expr(C, IC), cf_stmt_list(Th, ITh),
    (   El == none -> IEl = [] ; cf_stmt_list(El, IEl) ).
cf_stmt(while(_, C, S), while(IC, IS)) :- !, cf_expr(C, IC), cf_stmt_list(S, IS).
cf_stmt(do(_, S, C), do(IS, IC)) :- !, cf_stmt_list(S, IS), cf_expr(C, IC).
cf_stmt(for(_, I, C, St, S), for(II, IC, ISt, IS)) :- !,
    cf_opt(I, II), cf_opt(C, IC), cf_opt(St, ISt), cf_stmt_list(S, IS).
cf_stmt(return(_, E), return(IE)) :- !, cf_expr(E, IE).
cf_stmt(return(_), return) :- !.
cf_stmt(break(_), break) :- !.
cf_stmt(continue(_), continue) :- !.
cf_stmt(goto(_, N), goto(N)) :- !.
cf_stmt(label(_, N, S), [label(N)|IS]) :- !, cf_stmt_list(S, IS).
cf_stmt(switch(_, E, S), switch(IE, IS)) :- !, cf_expr(E, IE), cf_stmt_list(S, IS).
cf_stmt(case(_, E, S), [case(IE)|IS]) :- !, cf_expr(E, IE), cf_stmt_list(S, IS).
cf_stmt(default(_, S), [default|IS]) :- !, cf_stmt_list(S, IS).
cf_stmt(expr(_, E), expr(IE)) :- !, cf_expr(E, IE).
cf_stmt(empty, block([])) :- !.
cf_stmt(S, unread(S)).

cf_init(none, none) :- !.
cf_init(E, IE) :- cf_expr(E, IE).

cf_opt(none, none) :- !.
cf_opt(E, IE) :- ( E = declaration(_, _, _, _) -> cf_stmt(E, IE) ; cf_expr(E, IE) ).

cf_expr(id(N), id(N)) :- !.
cf_expr(int(N), num(N)) :- !.
cf_expr(float(F), num(F)) :- !.
cf_expr(str(Cs), str(A)) :- !, atom_codes(A, Cs).
cf_expr(chr(C), chr(C)) :- !.
cf_expr(call(F, As), call(IF, IAs)) :- !, cf_expr(F, IF), maplist(cf_expr, As, IAs).
cf_expr(index(A, I), index(IA, II)) :- !, cf_expr(A, IA), cf_expr(I, II).
cf_expr(member(E, N), dot(IE, N)) :- !, cf_expr(E, IE).
cf_expr(arrow(E, N), arrow(IE, N)) :- !, cf_expr(E, IE).
cf_expr(postinc(E), post('++', IE)) :- !, cf_expr(E, IE).
cf_expr(postdec(E), post('--', IE)) :- !, cf_expr(E, IE).
cf_expr(preinc(E), pre('++', IE)) :- !, cf_expr(E, IE).
cf_expr(predec(E), pre('--', IE)) :- !, cf_expr(E, IE).
cf_expr(neg(E), un('-', IE)) :- !, cf_expr(E, IE).
cf_expr(pos(E), un('+', IE)) :- !, cf_expr(E, IE).
cf_expr(not(E), un('!', IE)) :- !, cf_expr(E, IE).
cf_expr(bitnot(E), un('~', IE)) :- !, cf_expr(E, IE).
cf_expr(addr(E), un('&', IE)) :- !, cf_expr(E, IE).
cf_expr(deref(E), un('*', IE)) :- !, cf_expr(E, IE).
cf_expr(sizeof(E), sizeof(IE)) :- !, cf_expr(E, IE).
cf_expr(sizeof_type(T), sizeof(TT)) :- !, c_facts_type_text(T, TT).
cf_expr(cast(T, E), cast(TT, IE)) :- !, c_facts_type_text(T, TT), cf_expr(E, IE).
cf_expr(bin(Op, A, B), bin(Op, IA, IB)) :- !, cf_expr(A, IA), cf_expr(B, IB).
cf_expr(assign(Op, L, R), assign(Op, IL, IR)) :- !, cf_expr(L, IL), cf_expr(R, IR).
cf_expr(cond(C, A, B), cond(IC, IA, IB)) :- !, cf_expr(C, IC), cf_expr(A, IA), cf_expr(B, IB).
cf_expr(init(Items), init(IEs)) :- !,
    findall(IE, ( member(item(D, X), Items), cf_expr(X, IX), ( D = [field(F)|_] -> IE = field(F, IX) ; IE = IX ) ), IEs).
cf_expr(X, unread(X)).

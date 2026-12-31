%% library(reasoning/coding/repo/c_reader) -- the C that swipl's foreign
%% predicates are written in, read into a tree (2.34.0; REPOSITORY-PLAN.md,
%% stage 5's general path, step 5g).
%%
%%     c_function(+Text, +Name, -Function)
%%     c_functions(+Text, -Names)
%%     c_tokens(+Text, -Tokens)
%%     c_globals(+Text, +Options, -Globals)   (2.42.0, below)
%%
%% c_function/3 finds the definition of Name in Text -- a C function
%% `Type Name(Params) { ... }', or swipl's PRED_IMPL("name", Arity, cname,
%% Flags) { ... }, whose Name is cname and whose parameters are A1 .. An
%% -- and reads it: function(Name, Params, Body), Params a list of
%% param(Type, Name), Body a list of statements. c_functions/2 names every
%% definition the text has that the reader reads whole.
%%
%% Statements: decl(Type, Name, Init) (Init none where there is none; one
%% a declarator), if(C, Then, Else) (Else [] where there is none),
%% while(C, Body), do(Body, C), for(Init, C, Step, Body), switch(E, Body),
%% case(E), default, return(E) or return, break, continue, block(Stmts),
%% expr(E), and macro(Name) for a statement that is a name alone, as
%% swipl's GET_LD. Expressions: id(N), num(N), str(S), chr(C),
%% call(F, Args), bin(Op, A, B), un(Op, A) (! ~ - + & *), pre(Op, A) and
%% post(Op, A) (++ --), assign(Op, L, R) (= += -= ...), cond(C, A, B),
%% arrow(E, Field), dot(E, Field), index(A, I), cast(Type, E),
%% sizeof(X).
%%
%% THE PREPROCESSOR is read as the reader's options say: a line #ifdef X,
%% #ifndef X, #if ... is a branch, its text kept where the condition holds
%% for the macros given (defined([..]), none by default: `#if' of anything
%% else is false, so its #else is kept); any other directive is dropped.
%% Comments go; a string's pieces side by side are one string.
%%
%% WHAT IS NOT READ is said, never guessed: a construct outside the subset
%% raises c_syntax(Where, Tokens), Tokens the next few.

:- module(c_reader, [c_function/3, c_function/4, c_functions/2, c_functions/4, c_tokens/2, c_tokens/3, c_globals/3]).

:- set_prolog_flag(double_quotes, codes).

c_function(Text, Name, F) :- c_function(Text, Name, [], F).

c_function(Text, Name, Options, function(Name, Params, Body)) :-
    c_tokens(Text, Options, Ts),
    c_find(Ts, Name, Params, BodyTs), !,
    c_parse_block(BodyTs, Body).

c_functions(Text, Names) :- c_functions(Text, [], Names, _).

%% c_functions(+Text, +Options, -Read, -NotRead): the definitions read
%% whole, and the others with the reason, Name-c_syntax(Where, Near)
c_functions(Text, Options, Names, NotRead) :-
    c_tokens(Text, Options, Ts),
    findall(N-R, ( c_find(Ts, N, _, B),
                   catch(( c_parse_block(B, _) -> R = ok ; R = failed ), error(E, _), R = E) ), NRs0),
    sort(NRs0, NRs),
    findall(N, member(N-ok, NRs), Names),
    findall(N-R, ( member(N-R, NRs), R \== ok ), NotRead).

%% c_globals(+Text, +Options, -Globals) (2.42.0): the declarations at file
%% scope, each global(Name, Type, What): array(N) for `T Name[N];',
%% alias(Of, K) for `T *Name = &Of[K];' (Name the array Of read from its
%% K-th element), value(V) for `T Name = V;' and value(0) for `T Name;'
%% (C makes a static 0). An extern declaration, a prototype, a typedef, a
%% struct and an initialiser in braces are passed by: they define no
%% state the reader can name.
c_globals(Text, Options, Gs) :-
    c_tokens(Text, Options, Ts),
    c_top(Ts, [], Ds),
    findall(G, ( member(D, Ds), c_global(D, G) ), Gs).

%% the token runs at file scope that end in `;', a function's or a
%% struct's braces dropped with what stood before them
c_top([], _, []).
c_top([p('{')|Ts], _, Ds) :- !,
    (   c_balanced(Ts, '}', '{', _, Rest) -> true ; Rest = [] ),
    c_top(Rest, [], Ds).
c_top([p(';')|Ts], Acc, [D|Ds]) :- !, reverse(Acc, D), c_top(Ts, [], Ds).
c_top([p('(')|Ts], Acc, Ds) :- !,
    (   c_balanced(Ts, ')', '(', In, Rest) -> true ; In = Ts, Rest = [] ),
    reverse(In, RIn), append([p(')')|RIn], [p('(')|Acc], Acc1),
    c_top(Rest, Acc1, Ds).
c_top([T|Ts], Acc, Ds) :- c_top(Ts, [T|Acc], Ds).

c_global(D0, global(Name, Type, What)) :-
    \+ memberchk(p('('), D0), \+ memberchk(id(extern), D0), \+ memberchk(id(typedef), D0),
    exclude(==(id(static)), D0, D),
    (   append(TTs, [p(*), id(Name), p(=), p(&), id(Of), p('['), num(K), p(']')], D) -> What = alias(Of, K)
    ;   append(TTs, [id(Name), p('['), num(N), p(']')], D) -> What = array(N)
    ;   append(TTs, [id(Name), p(=), num(V)], D) -> What = value(V)
    ;   append(TTs, [id(Name), p(=), p(-), num(V0)], D) -> V is -V0, What = value(V)
    ;   append(TTs, [id(Name)], D) -> What = value(0)
    ),
    TTs \== [], forall(member(X, TTs), X = id(_)),
    c_type_text(TTs, Type).

%% ---- tokens ---------------------------------------------------------------------

c_tokens(Text, Ts) :- c_tokens(Text, [], Ts).

c_tokens(Text, Options, Ts) :-
    ( atom(Text) -> atom_codes(Text, Cs) ; string(Text) -> string_codes(Text, Cs) ; Cs = Text ),
    ( memberchk(defined(Ds), Options) -> true ; Ds = [] ),
    c_lines_pp(Cs, Ds, Cs1),
    c_tok(Cs1, Ts0),
    c_join_strings(Ts0, Ts).

%% the preprocessor: each line, kept or dropped by the branch it stands in
c_lines_pp(Cs0, Ds, Out) :-
    c_splice(Cs0, Cs),
    c_split_lines(Cs, Ls),
    c_pp(Ls, Ds, [keep], Kept),
    append(Kept, Out0), Out = Out0.

%% a backslash at a line's end joins it to the next (a macro's lines)
c_splice([], []).
c_splice([0'\\, 10|Cs], Out) :- !, c_splice(Cs, Out).
c_splice([0'\\, 13, 10|Cs], Out) :- !, c_splice(Cs, Out).
c_splice([C|Cs], [C|Out]) :- c_splice(Cs, Out).

c_split_lines([], []) :- !.
c_split_lines(Cs, [L|Ls]) :-
    (   append(L0, [10|Rest], Cs) -> append(L0, [10], L), c_split_lines(Rest, Ls)
    ;   L = Cs, Ls = []
    ).

c_pp([], _, _, []).
c_pp([L|Ls], Ds, Stack, Out) :-
    c_trim_left(L, T),
    (   T = [0'#|D0]
    ->  c_trim_left(D0, D),
        c_word(D, W, Rest),
        c_pp_dir(W, Rest, Ds, Stack, Stack1),
        Out = [[10]|Out1]
    ;   Stack = [S|_], ( S == keep, \+ memberchk(skip, Stack) -> Out = [L|Out1] ; Out = [[10]|Out1] ),
        Stack1 = Stack
    ),
    c_pp(Ls, Ds, Stack1, Out1).

c_pp_dir("ifdef", R, Ds, St, [B|St]) :- !, c_word_atom(R, X), ( memberchk(X, Ds) -> B = keep ; B = skip ).
c_pp_dir("ifndef", R, Ds, St, [B|St]) :- !, c_word_atom(R, X), ( memberchk(X, Ds) -> B = skip ; B = keep ).
c_pp_dir("if", _, _, St, [skip|St]) :- !.
c_pp_dir("elif", _, _, [_|St], [skip|St]) :- !.
c_pp_dir("else", _, _, [B|St], [B1|St]) :- !, ( B == keep -> B1 = skip ; B1 = keep ).
c_pp_dir("endif", _, _, [_|St], St) :- St \== [], !.
c_pp_dir(_, _, _, St, St).

c_word_atom(R, X) :- c_trim_left(R, R1), c_word(R1, W, _), atom_codes(X, W).

c_trim_left([C|Cs], T) :- ( C == 32 ; C == 9 ), !, c_trim_left(Cs, T).
c_trim_left(Cs, Cs).

c_word([C|Cs], [C|W], R) :- c_ident_char(C), !, c_word(Cs, W, R).
c_word(Cs, [], Cs).

c_ident_start(C) :- ( C >= 0'a, C =< 0'z ; C >= 0'A, C =< 0'Z ; C == 0'_ ), !.
c_ident_char(C) :- ( c_ident_start(C) ; C >= 0'0, C =< 0'9 ), !.

%% the tokens: id(A), num(N), str(Codes), chr(C), p(Punct)
c_tok([], []).
c_tok([C|Cs], Ts) :-
    (   ( C == 32 ; C == 9 ; C == 10 ; C == 13 ; C == 12 )
    ->  c_tok(Cs, Ts)
    ;   C == 0'/, Cs = [0'*|R]
    ->  c_skip_block_comment(R, R1), c_tok(R1, Ts)
    ;   C == 0'/, Cs = [0'/|R]
    ->  c_skip_line(R, R1), c_tok(R1, Ts)
    ;   c_ident_start(C)
    ->  c_word([C|Cs], W, R), atom_codes(A, W), Ts = [id(A)|Ts1], c_tok(R, Ts1)
    ;   C >= 0'0, C =< 0'9
    ->  c_number([C|Cs], N, R), Ts = [num(N)|Ts1], c_tok(R, Ts1)
    ;   C == 0'"
    ->  c_string(Cs, S, R), Ts = [str(S)|Ts1], c_tok(R, Ts1)
    ;   C == 0''
    ->  c_char(Cs, Ch, R), Ts = [chr(Ch)|Ts1], c_tok(R, Ts1)
    ;   c_punct([C|Cs], P, R)
    ->  Ts = [p(P)|Ts1], c_tok(R, Ts1)
    ;   atom_codes(A, [C]), throw(error(c_syntax(token, A), c_tokens/3))
    ).

c_skip_block_comment([0'*, 0'/|R], R) :- !.
c_skip_block_comment([_|Cs], R) :- c_skip_block_comment(Cs, R).
c_skip_block_comment([], []).

c_skip_line([10|R], R) :- !.
c_skip_line([_|Cs], R) :- c_skip_line(Cs, R).
c_skip_line([], []).

%% a number: its digits and what follows them (0x.., suffixes U, L), read
%% as the integer where it is one, else its text
c_number(Cs, N, R) :-
    c_numword(Cs, W, R),
    (   W = [0'0, X|H], ( X == 0'x ; X == 0'X ), c_strip_suffix(H, H1), H1 \== [],
        catch(( atom_codes(A, [0'0, 0'x|H1]), atom_number(A, N) ), _, fail)
    ->  true
    ;   c_strip_suffix(W, W1), catch(number_codes(N, W1), _, fail)
    ->  true
    ;   atom_codes(N, W)
    ).

c_numword([C|Cs], [C|W], R) :- ( c_ident_char(C) ; C == 0'. ), !, c_numword(Cs, W, R).
c_numword(Cs, [], Cs).

c_strip_suffix(W, W1) :-
    reverse(W, RW), c_drop_suffix(RW, RW1), reverse(RW1, W1).
c_drop_suffix([C|Cs], R) :- memberchk(C, "uUlL"), !, c_drop_suffix(Cs, R).
c_drop_suffix(Cs, Cs).

c_string(Cs, S, R) :- c_string_(Cs, S, R).
c_string_([0'"|R], [], R) :- !.
c_string_([0'\\, C|Cs], [0'\\, C|S], R) :- !, c_string_(Cs, S, R).
c_string_([C|Cs], [C|S], R) :- c_string_(Cs, S, R).

c_char([0'\\, C, 0''|R], Ch, R) :- !, c_escape(C, Ch).
c_char([C, 0''|R], C, R).

c_escape(0'n, 10) :- !.
c_escape(0't, 9) :- !.
c_escape(0'0, 0) :- !.
c_escape(C, C).

c_punct(Cs, P, R) :-
    member(PCs, ["<<=", ">>=", "...", "->", "++", "--", "<<", ">>", "<=", ">=", "==", "!=", "&&",
                 "||", "+=", "-=", "*=", "/=", "%=", "&=", "|=", "^=",
                 "{", "}", "(", ")", "[", "]", ";", ",", ".", "?", ":", "=", "<", ">",
                 "+", "-", "*", "/", "%", "&", "|", "^", "!", "~", "#"]),
    append(PCs, R, Cs), !,
    atom_codes(P, PCs).

c_join_strings([], []).
c_join_strings([str(A), str(B)|Ts], Out) :- !,
    append(A, B, AB), c_join_strings([str(AB)|Ts], Out).
c_join_strings([T|Ts], [T|Out]) :- c_join_strings(Ts, Out).

%% ---- finding a definition ----------------------------------------------------------

%% Name( params ) { body }, at the top level: the tokens of its body,
%% between its braces
c_find(Ts, Name, Params, Body) :-
    append(_, [id(Name), p('(')|Rest], Ts),
    \+ memberchk(Name, [if, while, for, switch, return, sizeof, 'PRED_IMPL']),
    c_balanced(Rest, ')', '(', PTs, [p('{')|BRest]),
    \+ memberchk(p(';'), PTs),
    c_params(PTs, Params),
    c_balanced(BRest, '}', '{', Body, _).
c_find(Ts, Name, Params, Body) :-
    append(_, [id('PRED_IMPL'), p('('), str(_), p(','), num(Ar), p(','), id(Name)|Rest], Ts),
    c_balanced(Rest, ')', '(', _, [p('{')|BRest]),
    findall(param(term_t, A), ( between(1, Ar, I), atom_concat('A', I, A) ), Params),
    c_balanced(BRest, '}', '{', Body, _).

%% the tokens up to the closing bracket that balances the one before them
c_balanced(Ts, Close, Open, In, After) :-
    c_balanced_(Ts, Close, Open, 0, In, After).

c_balanced_([p(Close)|Ts], Close, _, 0, [], Ts) :- !.
c_balanced_([p(Close)|Ts], Close, Open, D, [p(Close)|In], After) :- !,
    D1 is D - 1, c_balanced_(Ts, Close, Open, D1, In, After).
c_balanced_([p(Open)|Ts], Close, Open, D, [p(Open)|In], After) :- !,
    D1 is D + 1, c_balanced_(Ts, Close, Open, D1, In, After).
c_balanced_([T|Ts], Close, Open, D, [T|In], After) :-
    c_balanced_(Ts, Close, Open, D, In, After).

c_params([], []) :- !.
c_params([id(void)], []) :- !.
c_params(Ts, Ps) :-
    c_split_commas(Ts, Groups),
    maplist(c_param, Groups, Ps).

c_param(Ts, param(Type, Name)) :-
    append(TTs, [id(Name)], Ts), !,
    c_type_text(TTs, Type).
c_param(Ts, param(Type, '')) :- c_type_text(Ts, Type).

c_type_text(Ts, Type) :-
    findall(W, ( member(T, Ts), ( T = id(W) -> true ; T = p(W) ) ), Ws),
    atomic_list_concat(Ws, ' ', Type).

c_split_commas(Ts, [G|Gs]) :-
    c_until_comma(Ts, 0, G, Rest),
    (   Rest = [p(',')|R1] -> c_split_commas(R1, Gs) ; Gs = [] ).

c_until_comma([], _, [], []).
c_until_comma([p(',')|Ts], 0, [], [p(',')|Ts]) :- !.
c_until_comma([T|Ts], D, [T|G], R) :-
    ( T = p(P), memberchk(P, ['(', '[', '{']) -> D1 is D + 1
    ; T = p(P), memberchk(P, [')', ']', '}']) -> D1 is D - 1
    ; D1 = D ),
    c_until_comma(Ts, D1, G, R).

%% ---- statements ----------------------------------------------------------------

c_parse_block(Ts, Stmts) :-
    c_stmts(Ts, Stmts, Rest),
    (   Rest == [] -> true ; c_near(Rest, N), throw(error(c_syntax(statement, N), c_function/3)) ).

c_stmts([], [], []) :- !.
c_stmts([p('}')|Ts], [], [p('}')|Ts]) :- !.
c_stmts(Ts, [S|Ss], R) :-
    c_stmt(Ts, S, R1),
    c_stmts(R1, Ss, R).

c_near(Ts, N) :- length(Ts, L), K is min(L, 6), length(N, K), append(N, _, Ts).

%% braces that hold an initializer, not statements: no `;' in them
c_init_like(In) :- \+ memberchk(p(';'), In).

c_stmt([p(';')|Ts], block([]), Ts) :- !.
c_stmt([p('{')|Ts], block(Ss), R) :- !,
    c_stmts(Ts, Ss, [p('}')|R]).
c_stmt([id(if), p('(')|Ts], if(C, Th, El), R) :- !,
    c_expr_until(Ts, ')', C, R1),
    c_stmt_list(R1, Th, R2),
    (   R2 = [id(else)|R3] -> c_stmt_list(R3, El, R) ; El = [], R = R2 ).
c_stmt([id(while), p('(')|Ts], while(C, B), R) :- !,
    c_expr_until(Ts, ')', C, R1), c_stmt_list(R1, B, R).
c_stmt([id(do)|Ts], do(B, C), R) :- !,
    c_stmt_list(Ts, B, [id(while), p('(')|R1]),
    c_expr_until(R1, ')', C, [p(';')|R]).
c_stmt([id(for), p('(')|Ts], for(I, C, S, B), R) :- !,
    c_opt_expr_until(Ts, ';', I, R1),
    c_opt_expr_until(R1, ';', C, R2),
    c_opt_expr_until(R2, ')', S, R3),
    c_stmt_list(R3, B, R).
c_stmt([id(switch), p('(')|Ts], switch(E, B), R) :- !,
    c_expr_until(Ts, ')', E, R1), c_stmt_list(R1, B, R).
c_stmt([id(case)|Ts], case(E), R) :- !, c_expr_until(Ts, ':', E, R).
c_stmt([id(default), p(':')|Ts], default, Ts) :- !.
c_stmt([id(return), p(';')|Ts], return, Ts) :- !.
c_stmt([id(return)|Ts], return(E), R) :- !, c_expr_until(Ts, ';', E, R).
c_stmt([id(break), p(';')|Ts], break, Ts) :- !.
c_stmt([id(continue), p(';')|Ts], continue, Ts) :- !.
c_stmt([id(goto), id(L), p(';')|Ts], goto(L), Ts) :- !.
c_stmt([id(L), p(':')|Ts], label(L), Ts) :- L \== default, !.
c_stmt(Ts, S, R) :-
    c_decl_start(Ts), !,
    c_decl(Ts, S, R).
%% a name alone, a macro of swipl's (GET_LD): no `;', no `(' after it
c_stmt([id(M), Next|Ts], macro(M), [Next|Ts]) :-
    \+ c_type_start(M), Next \= p(_), !.
c_stmt([id(M), p('}')|Ts], macro(M), [p('}')|Ts]) :- !.
c_stmt([id(M), p('(')|Ts], with(M, Args, Body), R) :-
    c_balanced(Ts, ')', '(', ATs, R0),
    R0 = [N|_], ( N = p('{') ; N = id(W), \+ memberchk(W, [else]) ), !,
    c_args_of(ATs, Args),
    c_stmt_list(R0, Body, R).
c_stmt(Ts, expr(E), R) :-
    c_expr_until(Ts, ';', E, R).

c_args_of([], []) :- !.
c_args_of(Ts, As) :- append(Ts, [p(')')], Ts1), c_args(Ts1, As, []).

%% the body of an if, a while, a for: one statement, as a list (a block's
%% statements)
c_stmt_list(Ts, Ss, R) :-
    c_stmt(Ts, S, R),
    ( S = block(Ss) -> true ; Ss = [S] ).

%% a declaration: a type (its words: names, `*', const, struct X) and one
%% or more declarators; each declarator its own decl/3 (several in a
%% block)
c_decl_start([id(T)|Ts]) :-
    c_type_start(T), !, \+ Ts = [p('(')|_], \+ Ts = [p('=')|_].
c_decl_start([id(_), id(_), X|_]) :- memberchk(X, [p(';'), p('='), p(','), p('[')]), !.
c_decl_start([id(_), p('*')|Ts]) :- c_after_stars(Ts, [id(_)|R]), R = [N|_], memberchk(N, [p(';'), p('='), p(','), p('[')]).

c_after_stars([p('*')|Ts], R) :- !, c_after_stars(Ts, R).
c_after_stars(Ts, Ts).

c_type_start(T) :-
    memberchk(T, [int, char, long, short, unsigned, signed, double, float, void, const, struct,
                  union, enum, static, size_t, bool, volatile, register]).

c_decl(Ts, S, R) :-
    c_type_words(Ts, TWs, R1),
    c_declarators(R1, TWs, Ds, R),
    ( Ds = [D] -> S = D ; S = block(Ds) ).

c_type_words([id(W)|Ts], [W|Ws], R) :-
    memberchk(W, [const, static, unsigned, signed, struct, union, enum, volatile, register, long, short]), !,
    c_type_words(Ts, Ws, R).
c_type_words([id(W)|Ts], [W], Ts).

c_declarators(Ts, TWs, [decl(Type, Name, Init)|Ds], R) :-
    c_stars(Ts, Stars, [id(Name)|R1]),
    (   R1 = [p('[')|R2] -> c_balanced(R2, ']', '[', _, R3), Arr = ' []' ; R3 = R1, Arr = '' ),
    append(TWs, Stars, TW1), atomic_list_concat(TW1, ' ', Type0), atom_concat(Type0, Arr, Type),
    (   R3 = [p('=')|R4]
    ->  %% a declarator's value is an assignment expression: its comma
        %% begins the next declarator (2.35.0; `atom_t alias = NULL_ATOM,
        %% idname;' read as one value, a comma expression)
        c_assign(R4, Init, R5)
    ;   Init = none, R5 = R3
    ),
    (   R5 = [p(',')|R6] -> c_declarators(R6, TWs, Ds, R)
    ;   R5 = [p(';')|R] -> Ds = []
    ;   c_near(R5, N), throw(error(c_syntax(declaration, N), c_function/3))
    ).

c_stars([p('*')|Ts], ['*'|S], R) :- !, c_stars(Ts, S, R).
c_stars(Ts, [], Ts).

%% ---- expressions: precedence climbing -------------------------------------------

c_expr_until(Ts, Close, E, R) :-
    c_expr_upto(Ts, [Close], E, [p(Close)|R]), !.
c_expr_until(Ts, Close, _, _) :-
    c_near(Ts, N), throw(error(c_syntax(expression(Close), N), c_function/3)).

c_opt_expr_until([p(Close)|R], Close, none, R) :- !.
c_opt_expr_until(Ts, Close, E, R) :- c_expr_until(Ts, Close, E, R).

%% an expression that ends at one of Closes (left in Rest)
c_expr_upto(Ts, Closes, E, Rest) :-
    c_comma_expr(Ts, E, Rest),
    Rest = [p(P)|_], memberchk(P, Closes).

c_comma_expr(Ts, E, R) :-
    c_assign(Ts, E0, R0),
    (   R0 = [p(',')|R1], \+ c_comma_ends(R1)
    ->  c_comma_expr(R1, E1, R), E = bin(',', E0, E1)
    ;   E = E0, R = R0
    ).

c_comma_ends(_) :- fail.

c_assign(Ts, E, R) :-
    c_cond(Ts, L, R0),
    (   R0 = [p(Op)|R1], memberchk(Op, ['=', '+=', '-=', '*=', '/=', '%=', '&=', '|=', '^=', '<<=', '>>='])
    ->  c_assign(R1, Rv, R), E = assign(Op, L, Rv)
    ;   E = L, R = R0
    ).

c_cond(Ts, E, R) :-
    c_bin(Ts, 1, C, R0),
    (   R0 = [p('?')|R1]
    ->  c_comma_expr(R1, A, [p(':')|R2]), c_cond(R2, B, R), E = cond(C, A, B)
    ;   E = C, R = R0
    ).

c_prec('||', 1). c_prec('&&', 2). c_prec('|', 3). c_prec('^', 4). c_prec('&', 5).
c_prec('==', 6). c_prec('!=', 6).
c_prec('<', 7). c_prec('>', 7). c_prec('<=', 7). c_prec('>=', 7).
c_prec('<<', 8). c_prec('>>', 8).
c_prec('+', 9). c_prec('-', 9).
c_prec('*', 10). c_prec('/', 10). c_prec('%', 10).

c_bin(Ts, Min, E, R) :-
    c_unary(Ts, L, R0),
    c_bin_rest(L, R0, Min, E, R).

c_bin_rest(L, [p(Op)|Ts], Min, E, R) :-
    c_prec(Op, P), P >= Min, !,
    P1 is P + 1,
    c_bin(Ts, P1, Rt, R1),
    c_bin_rest(bin(Op, L, Rt), R1, Min, E, R).
c_bin_rest(E, R, _, E, R).

c_unary([p(Op)|Ts], un(Op, E), R) :- memberchk(Op, ['!', '~', '-', '+', '&', '*']), !, c_unary(Ts, E, R).
c_unary([p(Op)|Ts], pre(Op, E), R) :- memberchk(Op, ['++', '--']), !, c_unary(Ts, E, R).
c_unary([id(sizeof), p('(')|Ts], sizeof(X), R) :- !,
    c_balanced(Ts, ')', '(', In, R), c_type_text(In, X).
c_unary([p('(')|Ts], cast(Type, E), R) :-
    c_balanced(Ts, ')', '(', In, R0),
    (   c_is_type(In) -> true
    ;   In = [id(_)|Stars], forall(member(S, Stars), S == p('*')), Stars \== [] -> true
    ;   In = [id(_)], R0 = [N|_], ( N = id(_) ; N = num(_) ; N = p('(') )
    ), !,
    c_type_text(In, Type), c_unary(R0, E, R).
c_unary(Ts, E, R) :-
    c_primary(Ts, P, R0), c_postfix(P, R0, E, R).

%% the tokens of a cast's type: words a type has and stars, a known type
%% first or a name ending in _t
c_is_type([id(T)|Ts]) :-
    ( c_type_start(T) ; sub_atom(T, _, 2, 0, '_t') ; c_known_type(T) ), !,
    forall(member(X, Ts), ( X = p('*') ; X = id(_) )).

%% swipl's own type names that end in no _t
c_known_type(T) :- memberchk(T, [word, sword, 'Word', 'Code', 'Module', 'Procedure', 'Definition',
                                 'LocalFrame', 'QueryFrame', 'Choice', 'Record', 'IOSTREAM',
                                 'PL_local_data_t', 'PL_thread_info_t', thread_handle, 'Table', 'TableEnum']).

c_primary([id(N)|Ts], id(N), Ts) :- !.
c_primary([num(N)|Ts], num(N), Ts) :- !.
c_primary([str(S)|Ts], str(A), Ts) :- !, atom_codes(A, S).
c_primary([chr(C)|Ts], chr(C), Ts) :- !.
c_primary([p('(')|Ts], E, R) :- !,
    c_comma_expr(Ts, E, [p(')')|R]).
%% an initializer list, { e, ... } or { .f = e, ... }
c_primary([p('{')|Ts], init(Es), R) :- !,
    c_balanced(Ts, '}', '{', In, R),
    (   In == [] -> Es = []
    ;   c_split_commas(In, Gs), exclude(==([]), Gs, Gs1), maplist(c_init_item, Gs1, Es)
    ).
c_primary(Ts, _, _) :- c_near(Ts, N), throw(error(c_syntax(primary, N), c_function/3)).

c_postfix(P, [p('(')|Ts], E, R) :- !,
    c_args(Ts, Args, R0), c_postfix(call(P, Args), R0, E, R).
c_postfix(P, [p('[')|Ts], E, R) :- !,
    c_comma_expr(Ts, I, [p(']')|R0]), c_postfix(index(P, I), R0, E, R).
c_postfix(P, [p('->'), id(F)|Ts], E, R) :- !, c_postfix(arrow(P, F), Ts, E, R).
c_postfix(P, [p('.'), id(F)|Ts], E, R) :- !, c_postfix(dot(P, F), Ts, E, R).
c_postfix(P, [p(Op)|Ts], E, R) :- memberchk(Op, ['++', '--']), !, c_postfix(post(Op, P), Ts, E, R).
c_postfix(E, R, E, R).

c_init_item([p('.'), id(F), p('=')|Ts], field(F, E)) :- !,
    c_assign(Ts, E, []).
c_init_item(Ts, E) :- c_assign(Ts, E, []).

c_args([p(')')|R], [], R) :- !.
c_args([p('{')|Ts], [block(Ss)|As], R) :-
    c_balanced(Ts, '}', '{', In, R0), \+ c_init_like(In), !,
    c_parse_block(In, Ss),
    (   R0 = [p(',')|R1] -> c_args(R1, As, R)
    ;   R0 = [p(')')|R] -> As = []
    ;   c_near(R0, N), throw(error(c_syntax(arguments, N), c_function/3))
    ).
c_args(Ts, [A|As], R) :-
    c_assign(Ts, A, R0),
    (   R0 = [p(',')|R1] -> c_args(R1, As, R)
    ;   R0 = [p(')')|R] -> As = []
    ;   c_near(R0, N), throw(error(c_syntax(arguments, N), c_function/3))
    ).

%% coding/repo/c_forms.pl -- THE FORMS BESIDE A C OR C++ PROGRAM (2.101.0).
%%
%% What a reviewer of a compiler's change tries by hand: the program that
%% was mended with another name hidden, a member taken out, another type,
%% the statement in a block or a lambda. This file makes them from the
%% program's text with no model: the text is cut into tokens, the tokens
%% into a tree of brackets, the tree into units (what a `;' or a body ends),
%% and each rule below changes one place. No rule asks whether its variant
%% is a valid program, nor what it should print: review.pl asks the
%% reference compiler both.
%%
%%   c_tokens(+Codes, -Tokens)         atoms; pp(Line) for a directive
%%   c_tree(+Tokens, -Nodes)           a token, or g(Open, Nodes, Close)
%%   c_text(+Nodes, -Atom)             the text again
%%   c_form(+Rule, +Lang, +Nodes, -What, -Nodes1)   every variant, by
%%                                     backtracking; What says the change
%%   c_merge(+NodesA, +NodesB, -Nodes) two programs as one
%%   c_smaller(+Nodes, -Nodes1)        one unit less, by backtracking
%%                                     (review.pl reduces with it)

%% ---- tokens ------------------------------------------------------------------

c_tokens([], []) :- !.
c_tokens([C|Cs], Ts) :- C =< 32, !, c_tokens(Cs, Ts).
c_tokens([0'\\, 0'\n|Cs], Ts) :- !, c_tokens(Cs, Ts).
c_tokens([0'/, 0'/|Cs], Ts) :- !, c_to_line(Cs, _, R), c_tokens(R, Ts).
c_tokens([0'/, 0'*|Cs], Ts) :- !, ( append(_, [0'*, 0'/|R], Cs) -> true ; R = [] ), c_tokens(R, Ts).
c_tokens([0'#|Cs], [pp(A)|Ts]) :- !, c_directive(Cs, L, R), atom_codes(A, [0'#|L]), c_tokens(R, Ts).
c_tokens([C|Cs], [T|Ts]) :- c_word_start(C), !,
    c_word(Cs, W, R0),
    (   R0 = [Q|R1], memberchk(Q, [0'", 0'']), c_text_prefix([C|W])
    ->  c_quoted(R1, Q, S, R2), c_word(R2, U, R), append([[C|W], [Q], S, U], X), atom_codes(T, X)
    ;   R = R0, atom_codes(T, [C|W]) ),
    c_tokens(R, Ts).
c_tokens([C|Cs], [T|Ts]) :- memberchk(C, [0'", 0'']), !,
    c_quoted(Cs, C, S, R0), c_word(R0, U, R), append([[C], S, U], X), atom_codes(T, X), c_tokens(R, Ts).
c_tokens([C|Cs], [T|Ts]) :- ( c_digit(C) ; C == 0'., Cs = [D|_], c_digit(D) ), !,
    c_number(Cs, N, R), atom_codes(T, [C|N]), c_tokens(R, Ts).
c_tokens(Cs, [T|Ts]) :-
    member(T, ['<<=', '>>=', '...', '->*', '<=>', '::', '->', '++', '--', '<<', '>>', '<=', '>=', '==', '!=', '&&', '||', '+=', '-=', '*=', '/=', '%=', '&=', '|=', '^=', '.*', '##']),
    atom_codes(T, P), append(P, R, Cs), !, c_tokens(R, Ts).
c_tokens([C|Cs], [T|Ts]) :- atom_codes(T, [C]), c_tokens(Cs, Ts).

c_to_line([], [], []) :- !.
c_to_line([0'\n|Cs], [], Cs) :- !.
c_to_line([C|Cs], [C|L], R) :- c_to_line(Cs, L, R).

%% a directive goes on past a backslash at its line's end
c_directive([], [], []) :- !.
c_directive([0'\\, 0'\n|Cs], [0' |L], R) :- !, c_directive(Cs, L, R).
c_directive([0'/, 0'/|Cs], [], R) :- !, c_to_line(Cs, _, R).
c_directive([0'\n|Cs], [], Cs) :- !.
c_directive([C|Cs], [C|L], R) :- c_directive(Cs, L, R).

c_digit(C) :- C >= 0'0, C =< 0'9.
c_word_start(C) :- ( C >= 0'a, C =< 0'z ; C >= 0'A, C =< 0'Z ; C == 0'_ ; C == 0'$ ; C > 127 ), !.
c_word([C|Cs], [C|W], R) :- ( c_word_start(C) ; c_digit(C) ), !, c_word(Cs, W, R).
c_word(R, [], R).
c_text_prefix(W) :- atom_codes(A, W), memberchk(A, ['L', u, 'U', u8]).
c_quoted([], _, [], []) :- !.
c_quoted([0'\\, C|Cs], Q, [0'\\, C|S], R) :- !, c_quoted(Cs, Q, S, R).
c_quoted([Q|Cs], Q, [Q], Cs) :- !.
c_quoted([C|Cs], Q, [C|S], R) :- c_quoted(Cs, Q, S, R).
c_number([E, S|Cs], [E, S|N], R) :- memberchk(E, [0'e, 0'E, 0'p, 0'P]), memberchk(S, [0'+, 0'-]), !, c_number(Cs, N, R).
c_number([0'', C|Cs], [0'', C|N], R) :- ( c_digit(C) ; c_word_start(C) ), !, c_number(Cs, N, R).
c_number([C|Cs], [C|N], R) :- ( c_digit(C) ; c_word_start(C) ; C == 0'. ), !, c_number(Cs, N, R).
c_number(R, [], R).

%% ---- the tree -------------------------------------------------------------------

c_tree(Ts, Ns) :- c_nodes(Ts, none, Ns, []).

c_nodes([], _, [], []) :- !.
c_nodes([T|Ts], Close, [], Ts) :- T == Close, !.
c_nodes([O|Ts], Close, [g(O, Is, C)|Ns], R) :- atom(O), c_bracket(O, C), !, c_nodes(Ts, C, Is, R0), c_nodes(R0, Close, Ns, R).
c_nodes([T|Ts], Close, [T|Ns], R) :- c_nodes(Ts, Close, Ns, R).

c_bracket('(', ')').
c_bracket('{', '}').
c_bracket('[', ']').

c_flat([], []).
c_flat([g(O, Is, C)|Ns], Ts) :- !, c_flat(Is, T1), c_flat(Ns, T2), append([O|T1], [C|T2], Ts).
c_flat([T|Ns], [T|Ts]) :- c_flat(Ns, Ts).

%% the text: a line a unit of the file, a space where the tokens want one
c_text(Ns, A) :-
    c_units(Ns, Us),
    findall(L, ( member(U, Us), c_flat(U, Ts), c_line(Ts, none, Ps), atomic_list_concat(Ps, L) ), Ls),
    atomic_list_concat(Ls, '\n', A0), atom_concat(A0, '\n', A).

c_line([], _, []).
c_line([pp(D)|Ts], P, Ps) :- !, ( P == none -> Ps = [D|R] ; Ps = ['\n', D|R] ), ( Ts == [] -> R = [] ; R = ['\n'|R1], c_line(Ts, none, R1) ).
c_line([T|Ts], P, Ps) :- ( c_tight(P, T) -> Ps = [T|R] ; Ps = [' ', T|R] ), c_line(Ts, T, R).

c_tight(none, _) :- !.
c_tight(P, _) :- memberchk(P, ['(', '[', '::', '.', '->', '!', '~']), !.
c_tight(_, T) :- memberchk(T, [';', ',', ')', ']', '.', '->']), !.
c_tight(P, T) :- memberchk(T, ['(', '[', '++', '--']), c_name(P), \+ memberchk(P, [if, for, while, switch, return, catch]), !.
c_tight(P, '::') :- c_name(P), \+ c_keyword(P), !.
c_tight(')', T) :- memberchk(T, ['(', '[']), !.
c_tight(']', T) :- memberchk(T, ['(', '[']), !.

%% ---- units -------------------------------------------------------------------------
%%
%% a declaration, a definition, a statement: up to its `;', or up to a body
%% that no `;' follows. A guess here costs nothing: a variant the reference
%% refuses is dropped.
c_units([], []) :- !.
c_units([pp(D)|Ns], [[pp(D)]|Us]) :- !, c_units(Ns, Us).
c_units(Ns, [U|Us]) :- c_unit(Ns, [], U, R), c_units(R, Us).

c_unit([], Acc, U, []) :- !, reverse(Acc, U).
c_unit([pp(D)|R], Acc, U, [pp(D)|R]) :- Acc \== [], !, reverse(Acc, U).
c_unit([';'|R], Acc, U, R) :- !, reverse([';'|Acc], U).
c_unit([g('{', Is, C)|R], Acc, U, R) :- c_body_ends(Acc, R), !, reverse([g('{', Is, C)|Acc], U).
c_unit([N|R], Acc, U, R1) :- c_unit(R, [N|Acc], U, R1).

%% a brace group ends its unit: a function's or a control's body, a
%% namespace, a block -- and no else, while or catch goes on after it
c_body_ends(Acc, R) :-
    \+ ( R = [N|_], memberchk(N, [else, catch, ';', ',', ')', '=', '.', '->']) ),
    (   Acc == [] -> true
    ;   Acc = [L|_],
        ( L = g('(', _, _) ; memberchk(L, [else, do, try, const, noexcept, override, final]) ; last(Acc, namespace) ; last(Acc, extern) ; last(Acc, inline), memberchk(namespace, Acc) ; memberchk(':', Acc), member(g('(', _, _), Acc), \+ memberchk('=', Acc) ; memberchk('->', Acc) ),
        \+ ( last(Acc, F), memberchk(F, [struct, class, union, enum, typedef]) ),
        \+ memberchk('=', Acc), \+ last(Acc, return)
    ), !.

%% c_inside(+Nodes, -Kind, -Units, -Rebuild): each list of units of the
%% program, the file's own and every body's, with the whole made again
%% from other units (Rebuild is New-Whole, Whole made when New is bound)
c_inside(Ns, file, Us, New-Whole) :- c_units(Ns, Us), Whole = join(New).
c_inside(Ns, Kind, Us, New-Whole) :-
    append(Pre, [g(O, Is, C)|Post], Ns),
    (   O == '{', memberchk(';', Is), c_group_kind(Pre, Kind), c_units(Is, Us),
        Whole = around(Pre, O, join(New), C, Post)
    ;   c_inside(Is, Kind, Us, New-Inner), Inner \= join(_), Whole = around(Pre, O, Inner, C, Post)
    ).

c_group_kind(Pre, Kind) :-
    c_since(Pre, S),
    (   memberchk(namespace, S), \+ member(g('(', _, _), S) -> Kind = namespace
    ;   member(K, [struct, class, union]), memberchk(K, S), \+ ( append(_, [g('(', _, _)|_], S) ) -> Kind = class
    ;   Kind = body
    ).

%% the nodes after the last `;' or body: the head of the group that comes
c_since(Pre, S) :- reverse(Pre, R), c_since_(R, S0), reverse(S0, S).
c_since_([], []).
c_since_([N|_], []) :- ( N == ';' ; N = pp(_) ; N = g('{', _, _) ), !.
c_since_([N|Ns], [N|S]) :- c_since_(Ns, S).

c_whole(join(Us), Ns) :- append(Us, Ns).
c_whole(around(Pre, O, In, C, Post), Ns) :- c_whole(In, Is), append(Pre, [g(O, Is, C)|Post], Ns).

%% ---- the rules ----------------------------------------------------------------------

c_rule(collide).
c_rule(apart).
c_rule(shadow).
c_rule(without).
c_rule(retype).
c_rule(bind).
c_rule(wrap).
c_rule(swap).
c_rule(alias).
c_rule(space).
c_rule(another).
c_rule(hoist).
c_rule(named).

%% two names of the program are one: a local and a namespace's, a member and
%% a global, two enumerators
c_form(collide, _, Ns, What, Ns1) :-
    c_names(Ns, Names), member(X, Names), member(Y, Names), X \== Y,
    c_rename(Ns, Y, X, Ns1),
    format(atom(What), 'the name `~w` is `~w` too', [Y, X]).

%% a name of one body is a name of its own there (what a path names stays):
%% what a local of the name hid is hidden no more
c_form(apart, _, Ns, What, Ns1) :-
    c_names(Ns, Names), c_inside(Ns, Kind, Us, New-Whole), memberchk(Kind, [body, class, namespace]),
    member(X, Names), c_uses(Us, X), atom_concat(X, '_1', Y),
    findall(V, ( member(U, Us), c_rename_bare(U, none, X, Y, V) ), New), New \== Us, c_whole(Whole, Ns1),
    format(atom(What), '`~w` is `~w` in one ~w', [X, Y, Kind]).

%% a body's own object hides a name it uses
c_form(shadow, _, Ns, What, Ns1) :-
    c_names(Ns, Names),
    c_inside(Ns, body, Us, New-Whole),
    member(X, Names), c_uses(Us, X),
    member(D-T, ['int ~w = 1;'-int, 'double ~w = 0.5;'-double, 'struct { int a; } ~w = {7};'-'a struct']),
    format(atom(A), D, [X]), c_program(A, DNs), c_units(DNs, DUs),
    append(DUs, Us, New), c_whole(Whole, Ns1),
    format(atom(What), 'a local `~w` (~w) hides the outer one', [X, T]).

%% one unit less: a member, a declaration, a statement
c_form(without, _, Ns, What, Ns1) :-
    c_less(Ns, U, Ns1),
    c_flat(U, Ts), c_line(Ts, none, Ps), atomic_list_concat(Ps, L0),
    ( atom_length(L0, N), N > 60 -> sub_atom(L0, 0, 60, _, L1), atom_concat(L1, '...', L) ; L = L0 ),
    format(atom(What), 'without `~w`', [L]).

c_form(retype, Lang, Ns, What, Ns1) :-
    c_flat(Ns, Ts),
    append(Pre, [T|Post], Ts), memberchk(T, [int, double, char, long, short]),
    \+ ( T == long, Post = [P|_], memberchk(P, [long, double, int]) ), \+ ( Post = [P1|_], memberchk(P1, [main, printf]) ),
    c_type_beside(Lang, T, T1), atomic_list_concat(W, ' ', T1),
    append(Pre, W, A), append(A, Post, Ts1), c_tree(Ts1, Ns1),
    ( Post = [X|_], atom(X) -> true ; X = '' ),
    format(atom(What), '`~w ~w` is `~w ~w`', [T, X, T1, X]).

%% a declaration with an initializer binds a reference, or a pointer
c_form(bind, cpp, Ns, What, Ns1) :-
    c_inside(Ns, Kind, Us, New-Whole), memberchk(Kind, [body, file]),
    append(P, [U|Q], Us),
    append(Ty, [X, '='|I], U), c_name(X), \+ c_keyword(X), Ty = [T0|_], atom(T0), \+ memberchk(T0, [return, typedef, using, namespace]),
    \+ member(g(_, _, _), Ty), \+ memberchk('&', Ty), \+ memberchk('*', Ty), \+ memberchk('::', Ty),
    member(M, [[auto, '&'], [const, auto, '&'], [auto, '&&'], same]),
    ( M == same -> append(Ty, ['&'], Ty1) ; Ty1 = M ),
    append(Ty1, [X, '='|I], U1), append(P, [U1|Q], New), c_whole(Whole, Ns1),
    atomic_list_concat(Ty1, ' ', TT), format(atom(What), '`~w` is bound as `~w`', [X, TT]).

%% a statement in a block, a loop, a lambda, a branch
c_form(wrap, Lang, Ns, What, Ns1) :-
    c_inside(Ns, body, Us, New-Whole),
    append(P, [U|Q], Us), U \= [pp(_)],
    (   last(Us, Last), U \== Last, member(M, [rest])
    ;   \+ memberchk(return, U), \+ memberchk(break, U), \+ memberchk(continue, U), member(M, [block, loop, branch]) ; Lang == cpp, \+ memberchk(return, U), \+ memberchk(break, U), \+ memberchk(continue, U), M = lambda ),
    c_wrapped(M, U, Q, Mid, Rest), append(P, [Mid|Rest], New), c_whole(Whole, Ns1),
    c_flat(U, Ts), c_line(Ts, none, Ps), atomic_list_concat(Ps, L0), ( atom_length(L0, N), N > 50 -> sub_atom(L0, 0, 50, _, L1), atom_concat(L1, '...', L) ; L = L0 ),
    c_wrap_says(M, MT), format(atom(What), '`~w` ~w', [L, MT]).

%% two units beside each other change places
c_form(swap, _, Ns, What, Ns1) :-
    c_inside(Ns, Kind, Us, New-Whole),
    append(P, [U, V|Q], Us), U \= [pp(_)], V \= [pp(_)], append(P, [V, U|Q], New), c_whole(Whole, Ns1),
    c_flat(V, Ts), c_line(Ts, none, Ps), atomic_list_concat(Ps, L0), ( atom_length(L0, N), N > 50 -> sub_atom(L0, 0, 50, _, L1), atom_concat(L1, '...', L) ; L = L0 ),
    format(atom(What), '`~w` comes first in its ~w', [L, Kind]).

%% a namespace is named by an alias
c_form(alias, cpp, Ns, What, Ns1) :-
    c_units(Ns, Us), append(P, [U|Q], Us), U = [namespace, N, g('{', _, _)|_], atom(N),
    c_through(Q, N, z_, Q1), Q1 \== Q,
    append(P, [U, [namespace, z_, '=', N, ';']|Q1], Us1), append(Us1, Ns1),
    format(atom(What), '`~w` is named by an alias', [N]).

%% what is at file scope stands in a namespace, reached by using or by name
c_form(space, cpp, Ns, What, Ns1) :-
    c_units(Ns, Us), append(P, [U|Q], Us), U \= [pp(_)], U \= [namespace|_], U \= [extern|_], U \= [using|_], \+ c_defines_main(U),
    member(M, [using, inline]),
    (   M == using -> New = [[namespace, w_, g('{', U, '}')], [using, namespace, w_, ';']], T = 'a namespace with a using directive'
    ;   New = [[inline, namespace, w_, g('{', U, '}')]], T = 'an inline namespace' ),
    append(P, New, A), append(A, Q, Us1), append(Us1, Ns1),
    c_flat(U, Ts), c_line(Ts, none, Ps), atomic_list_concat(Ps, L0), ( atom_length(L0, N), N > 50 -> sub_atom(L0, 0, 50, _, L1), atom_concat(L1, '...', L) ; L = L0 ),
    format(atom(What), '`~w` stands in ~w', [L, T]).

%% one word is another of its kind: a union a struct, a thread's object a
%% static one, a reference a value, a number another number
c_form(another, Lang, Ns, What, Ns1) :-
    c_flat(Ns, Ts), append(Pre, [T|Post], Ts), atom(T), c_word_beside(Lang, T, Pre, Post, New),
    append(Pre, New, A), append(A, Post, Ts1), c_tree(Ts1, Ns1),
    ( New == [] -> format(atom(What), 'without `~w`', [T]) ; New = [N1|_], format(atom(What), '`~w` is `~w`', [T, N1]) ).

%% a type defined inside an expression or a type name is defined before it
c_form(hoist, _, Ns, What, Ns1) :-
    c_inside(Ns, Kind, Us, New-Whole), memberchk(Kind, [body, file]),
    append(P, [U|Q], Us), c_hoisted(U, Def, U1), append(P, [Def, U1|Q], New), c_whole(Whole, Ns1),
    c_line_of(Def, L), format(atom(What), '`~w` is defined before it is used', [L]).

%% an argument, or what an operator takes, is a variable's value first
c_form(named, Lang, Ns, What, Ns1) :-
    c_inside(Ns, body, Us, New-Whole), append(P, [U|Q], Us), U \= [pp(_)], \+ memberchk(U, [[for|_], [while|_], [if|_], [switch|_]]), U \= [for|_], U \= [while|_], U \= [if|_], U \= [switch|_],
    append(H, [g('(', Is, ')')|R], U), H = [_|_], append(E0, R0, Is), ( E0 == [] ; last(E0, ',') ), append(E, R1, R0), E = [_, _|_], ( R1 == [] ; R1 = [','|_] ), \+ memberchk(',', E),
    append(E0, [v_|R1], Is1), append(H, [g('(', Is1, ')')|R], U1), ( Lang == cpp -> Ty = auto ; Ty = int ), append([Ty, v_, '='|E], [';'], Def),
    append(P, [Def, U1|Q], New), c_whole(Whole, Ns1),
    c_line_of(E, L), format(atom(What), '`~w` is a variable''s value first', [L]).

c_line_of(U, L) :- c_flat(U, Ts), c_line(Ts, none, Ps), atomic_list_concat(Ps, L0), ( atom_length(L0, N), N > 50 -> sub_atom(L0, 0, 50, _, L1), atom_concat(L1, '...', L) ; L = L0 ).

c_hoisted(U, Def, U1) :- append(A, [g('(', Is, ')')|B], U), c_hoisted_in(Is, Def, Js), append(A, [g('(', Js, ')')|B], U1).
c_hoisted_in(Is, [K, N, g('{', D, '}'), ';'], Js) :-
    append(A, [K|R0], Is), memberchk(K, [enum, struct, union]),
    (   R0 = [N, g('{', D, '}')|R], atom(N) -> true ; R0 = [g('{', D, '}')|R], N = h_ ), append(A, [K, N|R], Js).
c_hoisted_in(Is, Def, Js) :- append(A, [g(O, Ks, C)|B], Is), c_hoisted_in(Ks, Def, Ms), append(A, [g(O, Ms, C)|B], Js).

c_word_beside(_, union, _, _, [struct]).
c_word_beside(_, struct, _, _, [union]).
c_word_beside(cpp, enum, _, [N|_], [enum, class]) :- N \== class, atom(N), c_name(N).
c_word_beside(cpp, class, Pre, _, []) :- last(Pre, enum).
c_word_beside(_, T, _, _, []) :- memberchk(T, [static, const, constexpr, extern, inline, volatile, thread_local, mutable, unsigned]).
c_word_beside(_, thread_local, _, _, [static]).
c_word_beside(_, '&', Pre, [N|_], []) :- last(Pre, P), ( memberchk(P, [auto, int, char, double, long, short, const, '>']) ; c_name(P), c_name(N), \+ c_keyword(P) ).
c_word_beside(_, '&&', Pre, _, ['&']) :- last(Pre, P), memberchk(P, [auto, int, char, double, '>']).
c_word_beside(_, T, _, _, [N]) :- atom_codes(T, [C]), c_digit(C), C1 is 48 + (C - 48 + 1) mod 10, atom_codes(N, [C1]).
c_word_beside(_, T, _, _, ['0']) :- atom_codes(T, [C|_]), c_digit(C), T \== '0'.
c_word_beside(_, T, _, _, [N]) :- memberchk(T-N, ['+'-'-', '*'-'+', '=='-'!=', '<'-'<=', '+='-'=', '^'-'|', '<<'-'>>', '->'-'.', '.'-'->']).

c_wrapped(block, U, Q, [g('{', U, '}')], Q).
c_wrapped(rest, U, Q, [g('{', B, '}')], []) :- append([U|Q], B).
c_wrapped(loop, U, Q, [for, g('(', [int, i_, '=', '0', ';', i_, '<', '1', ';', i_, '++'], ')'), g('{', U, '}')], Q).
c_wrapped(branch, U, Q, [if, g('(', ['1'], ')'), g('{', U, '}')], Q).
c_wrapped(lambda, U, Q, [g('[', ['&'], ']'), g('{', U, '}'), g('(', [], ')'), ';'], Q).

c_wrap_says(block, 'stands in a block').
c_wrap_says(rest, 'and what follows stand in a block').
c_wrap_says(loop, 'stands in a loop').
c_wrap_says(branch, 'stands in a branch').
c_wrap_says(lambda, 'stands in a lambda').

c_type_beside(_, int, T) :- member(T, ['long long', short, 'unsigned char', double, 'unsigned']).
c_type_beside(_, double, T) :- member(T, [float, 'long double', int]).
c_type_beside(_, char, T) :- member(T, [int, 'unsigned char', short]).
c_type_beside(_, long, T) :- member(T, [int, 'unsigned long']).
c_type_beside(_, short, T) :- member(T, [int, 'unsigned short']).

c_defines_main(U) :- append(_, [main, g('(', _, _)|_], U), !.

%% ---- one unit less, and two programs as one ---------------------------------------

c_less(Ns, U, Ns1) :-
    c_inside(Ns, _, Us, New-Whole), append(P, [U|Q], Us), U \= [pp(_)], \+ c_defines_main(U), append(P, Q, New), c_whole(Whole, Ns1).

c_smaller(Ns, Ns1) :- c_less(Ns, _, Ns1).
%% an element of a list: an argument, an initializer, an enumerator
c_smaller(Ns, Ns1) :-
    c_flat(Ns, Ts), append(A, [O|R], Ts), memberchk(O, ['{', '(', ',']), c_element(R, 0, E, R1), E \== [],
    (   O == ',' -> append(A, R1, Ts1) ; R1 = [','|R2] -> append(A, [O|R2], Ts1) ; append(A, [O|R1], Ts1) ),
    c_tree(Ts1, Ns1).

%% tokens up to the `,' or the bracket that ends an element
c_element([T|Ts], 0, [], [T|Ts]) :- memberchk(T, [',', ')', '}', ']']), !.
c_element([T|_], 0, _, _) :- T == ';', !, fail.
c_element([T|Ts], D, [T|E], R) :- !,
    ( atom(T), c_bracket(T, _) -> D1 is D + 1 ; memberchk(T, [')', '}', ']']) -> D1 is D - 1 ; D1 = D ), c_element(Ts, D1, E, R).

%% B's main is a function A's main calls as it ends
c_merge(NsA, NsB, Ns) :-
    c_names(NsA, As), c_names(NsB, Bs),
    c_unlike(Bs, As, NsB, NsB1),
    c_rename(NsB1, main, main_b_, NsB2),
    c_units(NsB2, UsB0), c_units(NsA, UsA),
    exclude([U]>>memberchk(U, UsA), UsB0, UsB),
    append(P, [U0|Q], UsA), c_defines_main(U0), !,
    append(H, [g('{', Is, C)], U0), c_units(Is, Ss),
    ( append(S1, [[return|R]], Ss) -> append(S1, [[main_b_, g('(', [], ')'), ';'], [return|R]], Ss1) ; append(Ss, [[main_b_, g('(', [], ')'), ';']], Ss1) ),
    append(Ss1, Is1), append(H, [g('{', Is1, C)], U1),
    append([P, UsB, [U1|Q]], Us), append(Us, Ns).

%% names both programs have: B's go under another
c_unlike([], _, Ns, Ns).
c_unlike([N|Bs], As, Ns0, Ns) :- ( memberchk(N, As) -> atom_concat(N, '_b', M), c_rename(Ns0, N, M, Ns1) ; Ns1 = Ns0 ), c_unlike(Bs, As, Ns1, Ns).

%% ---- names ------------------------------------------------------------------------------

%% the program's own names: declared here, by a guess that every variant's
%% test forgives: a word after a type, a `,' or a tag, before what follows
%% a declarator
c_names(Ns, Names) :-
    c_flat(Ns, Ts),
    findall(X, ( append(_, [A, X, B|_], Ts), c_name(X), \+ c_keyword(X), \+ c_foreign(X),
                 atom(A), atom(B),
                 ( c_name(A), \+ memberchk(A, [return, else, new, case, goto, throw, sizeof, using]) ; memberchk(A, ['&', '*', '&&', ',', '{', '}', '>', ')']) ),
                 memberchk(B, ['=', ';', ',', '(', '[', '{', ')', '}', ':']) ), Xs0),
    c_once(Xs0, [], Names).

c_once([], _, []).
c_once([X|Xs], Seen, Ys) :- ( memberchk(X, Seen) -> Ys = Ys1 ; Ys = [X|Ys1] ), c_once(Xs, [X|Seen], Ys1).

c_name(X) :- atom(X), atom_length(X, L), L > 0, sub_atom(X, 0, 1, _, C), char_code(C, K), c_word_start(K).

c_foreign(X) :- memberchk(X, [main, printf, puts, putchar, std, size_t, assert, malloc, free, memcpy, strlen, z_, w_, i_, main_b_, 'NULL', nullptr_t, move, string, vector, thread, map, begin, end]).

c_keyword(X) :-
    memberchk(X, [int, char, short, long, double, float, unsigned, signed, void, bool, auto, const, volatile, static, extern, inline, register, struct, class, union, enum, typedef, using, namespace, template, typename,
                  if, else, for, while, do, switch, case, default, break, continue, return, goto, sizeof, alignof, new, delete, this, true, false, nullptr, try, catch, throw, operator, public, private, protected, virtual,
                  override, final, friend, constexpr, consteval, constinit, noexcept, decltype, static_assert, thread_local, mutable, explicit, concept, requires, co_await, co_return, co_yield, '_Bool', '_Static_assert',
                  '_Generic', '_Alignas', '_Atomic', restrict, typeof, asm, '__attribute__', '__extension__', static_cast, const_cast, reinterpret_cast, dynamic_cast, and, or, not, xor, wchar_t, char8_t, char16_t, char32_t]).

c_uses(Us, X) :- member(U, Us), c_flat(U, Ts), memberchk(X, Ts), !.

c_rename([], _, _, []).
c_rename([g(O, Is, C)|Ns], Y, X, [g(O, Js, C)|Ms]) :- !, c_rename(Is, Y, X, Js), c_rename(Ns, Y, X, Ms).
c_rename([T|Ns], Y, X, [S|Ms]) :- ( T == Y -> S = X ; S = T ), c_rename(Ns, Y, X, Ms).

%% a name but where `::', `.' or `->' stands before it
c_rename_bare([], _, _, _, []).
c_rename_bare([g(O, Is, C)|Ns], _, Y, X, [g(O, Js, C)|Ms]) :- !, c_rename_bare(Is, O, Y, X, Js), c_rename_bare(Ns, C, Y, X, Ms).
c_rename_bare([T|Ns], P, Y, X, [S|Ms]) :- ( T == Y, \+ memberchk(P, ['::', '.', '->']) -> S = X ; S = T ), c_rename_bare(Ns, T, Y, X, Ms).

%% N:: is Z::
c_through([], _, _, []).
c_through([g(O, Is, C)|Ns], N, Z, [g(O, Js, C)|Ms]) :- !, c_through(Is, N, Z, Js), c_through(Ns, N, Z, Ms).
c_through([N, '::'|Ns], N, Z, [Z, '::'|Ms]) :- !, c_through(Ns, N, Z, Ms).
c_through([U|Ns], N, Z, [V|Ms]) :- is_list(U), !, c_through(U, N, Z, V), c_through(Ns, N, Z, Ms).
c_through([T|Ns], N, Z, [T|Ms]) :- c_through(Ns, N, Z, Ms).

c_program(A, Ns) :- atom_codes(A, Cs), c_tokens(Cs, Ts), c_tree(Ts, Ns).

%% a program's shape: its names numbered in their order, its literals one
c_shape(Ns, Sh) :- c_flat(Ns, Ts), c_shape_(Ts, [], Sh).
c_shape_([], _, []).
c_shape_([T|Ts], Seen, [S|Ss]) :-
    (   atom(T), c_name(T), \+ c_keyword(T), \+ sub_atom(T, _, _, _, '"')
    ->  ( nth0(I, Seen, T) -> Seen1 = Seen ; length(Seen, I), append(Seen, [T], Seen1) ), S = v(I)
    ;   ( atom(T), sub_atom(T, 0, 1, _, C), char_code(C, K), ( K == 0'" ; c_digit(K) ) -> S = l ; S = T ), Seen1 = Seen ),
    c_shape_(Ts, Seen1, Ss).

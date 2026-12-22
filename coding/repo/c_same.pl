%% coding/repo/c_same.pl -- THE SAME PROGRAM IN ANOTHER FORM (2.102.0).
%%
%% Rules of C and C++ that say one construct by others: the body of a loop
%% is a block, a typedef of an unnamed union is a named union, a type
%% defined inside an expression is defined before it, a local that hides a
%% name may have any other name. Each rule keeps what the program means
%% (review.pl's reference compiler can be asked), so where a compiler has
%% one form right and the other wrong, the rule is also the change that
%% mends it: write the wrong form as the right one.
%%
%%   c_same(?Rule, +Lang, +Nodes, -What, -Nodes1)   one place, by backtracking
%%   c_same_all(+Rule, +Lang, +Nodes, -Nodes1)      every place

:- use_module('coding/repo/c_forms.pl').
:- discontiguous c_same/5.
:- discontiguous c_said/6.

c_same_rule(block).      % a control's one statement is a block
c_same_rule(tag).        % an unnamed type of an object has a name
c_same_rule(typedef).    % a typedef of an unnamed type is the named type
c_same_rule(split).      % a type's definition apart from its objects; one declarator a declaration
c_same_rule(hoist).      % a type defined inside an expression is defined before it
c_same_rule(apart).      % a local that hides a name has a name of its own
c_same_rule(object).     % an unnamed union's object has a name, its members are reached through it
c_same_rule(arrow).      % p->x is (*p).x
c_same_rule(named).      % an argument is a variable's value first
c_same_rule(alias).      % a namespace is named by an alias
c_same_rule(unnamed_ns). % namespace { } is namespace U { } using namespace U;
c_same_rule(static).     % a local static object is made behind a flag
c_same_rule(range).      % for (D : E) S over an array, or by begin and end
c_same_rule(if_init).    % if (I; C) S is { I; if (C) S }; if (T x = E) S is { T x = E; if (x) S }
c_same_rule(while_decl). % while (T x = E) S is while (1) { T x = E; if (!x) break; S }
c_same_rule(for_while).  % for (I; C; E) S is { I; while (C) { S E; } }
c_same_rule(compound).   % X op= E is X = X op (E); X++ is X += 1
c_same_rule(cond).       % X = C ? A : B is if (C) X = A; else X = B
c_same_rule(this).       % a member's bare name is this->name
c_same_rule(using).      % a name brought by using is the qualified one
c_same_rule(default).    % a default argument is written in the call
c_same_rule(instance).   % a template's instance is written out
c_same_rule(outside).    % a member function is defined outside its class
c_same_rule(value).      % a constant's name is its value
c_same_rule(index).      % a[i] is *(a + i)
c_same_rule(string).     % string literals beside each other are one
c_same_rule(init).       % T x = E is T x(E), T x{E}, T x; x = E
c_same_rule(synonym).    % a typedef's name is the type; using T = X is typedef X T
c_same_rule(result).     % return E is T r = E; return r
c_same_rule(member).     % an unnamed member's members are reached through a name of it

c_same(R, L, Ns, W, Ns1) :- memberchk(R, [hoist, apart, named, alias]), c_form(R, L, Ns, W, Ns1).

%% ---- by the standard's own definitions -------------------------------------------------

%% one statement, or declaration, is one or more others
c_same(R, L, Ns, What, Ns1) :-
    c_inside(Ns, Kind, Us, New-Whole), append(P, [U|Q], Us), U \= [pp(_)],
    c_said(R, L, Kind, Ns, U, Us1), append(P, Us1, A), append(A, Q, New), c_whole(Whole, Ns1),
    c_line_of(U, X), format(atom(What), '~w: `~w`', [R, X]).

c_said(static, _, body, Ns, [static|D], [[static, int, G, ';'], [static|D1], [if, g('(', ['!', G], ')'), g('{', [X, '='|E1], '}')]]) :-
    append(Ty, [X, '='|E], D), c_name(X), \+ c_keyword(X), Ty \== [], \+ memberchk(const, Ty), \+ memberchk(constexpr, Ty), \+ memberchk('&', Ty), \+ memberchk(auto, Ty), \+ memberchk(',', E), !,
    c_fresh(Ns, 'g_', G), append(Ty, [X, ';'], D1), append(E, [G, '=', '1', ';'], E1).
c_said(range, _, body, Ns, [for, g('(', H, ')')|S0], [[for, g('(', H1, ')'), g('{', B, '}')]]) :-
    append(D, [':'|E], H), \+ memberchk(';', D), \+ E = [g('{', _, _)|_], ( S0 = [g('{', S, '}')] -> true ; S = S0 ), c_fresh(Ns, 'i_', I), PE = g('(', E, ')'),
    (   H1 = [int, I, '=', '0', ';', I, '<', int, g('(', [sizeof, PE, '/', sizeof, g('(', [PE, g('[', ['0'], ']')], ')')], ')'), ';', I, '++'], V = [PE, g('[', [I], ']')]
    ;   H1 = [auto, I, '=', PE, '.', begin, g('(', [], ')'), ';', I, '!=', PE, '.', end, g('(', [], ')'), ';', '++', I], V = ['*', I] ),
    append(D, ['='|V], D1), append(D1, [';'|S], B).
c_said(if_init, _, body, _, [K, g('(', H, ')')|S], [[g('{', B, '}')]]) :-
    memberchk(K, [if, switch]),
    (   append(I, [';'|C], H), C \== [] -> append(I, [';', K, g('(', C, ')')|S], B)
    ;   append(Ty, [X, '='|E], H), Ty = [T0|_], atom(T0), ( c_name(T0) ), c_name(X), last(Ty, LT), ( LT == '*' ; LT == '&' ; c_name(LT) ), append(Ty, [X, '='|E], D), append(D, [';', K, g('(', [X], ')')|S], B) ).
c_said(while_decl, _, body, _, [while, g('(', H, ')')|S], [[while, g('(', ['1'], ')'), g('{', B, '}')]]) :-
    append(Ty, [X, '='|E], H), Ty = [T0|_], atom(T0), c_name(T0), c_name(X), append(Ty, [X, '='|E], D), append(D, [';', if, g('(', ['!', X], ')'), break, ';'|S], B).
c_said(for_while, _, body, _, [for, g('(', H, ')')|S], [[g('{', B, '}')]]) :-
    append(I, [';'|R], H), append(C, [';'|E], R), \+ memberchk(':', I), \+ ( c_flat(S, Ts), memberchk(continue, Ts) ),
    ( C == [] -> C1 = ['1'] ; C1 = C ), ( E == [] -> E1 = [] ; append(E, [';'], E1) ), append(S, E1, B1), append(I, [';', while, g('(', C1, ')'), g('{', B1, '}')], B).
c_said(compound, _, body, _, U, [U1]) :-
    U = [U0|_], \+ memberchk(U0, [for, while, if, switch, do, return, else, case, default]),
    (   append(X, [Op|E0], U), atom(Op), memberchk(Op-O, ['+='-'+', '-='-'-', '*='-'*', '/='-'/', '%='-'%', '<<='-'<<', '>>='-'>>', '&='-'&', '|='-'|', '^='-'^']), append(E, [';'], E0), X = [_|_], append(X, ['='|X], A), append(A, [O, g('(', E, ')'), ';'], U1)
    ;   ( append(X, [Op, ';'], U) ; U = [Op|R], append(X, [';'], R) ), memberchk(Op-O, ['++'-'+=', '--'-'-=']), X = [_|_], append(X, [O, '1', ';'], U1) ).
c_said(cond, _, body, _, U, [[if, g('(', C, ')'), g('{', A1, '}'), else, g('{', B1, '}')]]) :-
    ( U = [return|R0], P = [return] ; append(X, ['='|R0], U), X = [_|_], append(X, ['='], P), ( X = [_] ; \+ ( X = [N1, N2|_], atom(N1), atom(N2), c_name(N1), c_name(N2) ) ) ),
    U = [U0|_], \+ memberchk(U0, [for, while, if, switch, do, else, case, default, static]), append(C, ['?'|R1], R0), append(A, [':'|R2], R1), append(B, [';'], R2), !, append(P, A, A0), append(A0, [';'], A1), append(P, B, B0), append(B0, [';'], B1).
c_said(result, cpp, body, Ns, [return|E], [[auto, R, '='|E], [return, R, ';']]) :- E = [_, _|_], E \= [_, ';'], c_fresh(Ns, 'r_', R).
c_said(init, L, K, _, U, Us) :-
    append(Ty, [X, '='|E0], U), c_name(X), \+ c_keyword(X), Ty = [T0|_], atom(T0), c_name(T0), T0 \== return, \+ memberchk('=', Ty), \+ ( member(G, Ty), \+ atom(G) ), append(E, [';'], E0), \+ memberchk(',', E),
    (   L == cpp, \+ E = [g('{', _, _)], append(Ty, [X, g('(', E, ')'), ';'], U1), Us = [U1]
    ;   L == cpp, ( E = [g('{', _, _)] -> G1 = E ; G1 = [g('{', E, '}')] ), append(Ty, [X|G1], U0), append(U0, [';'], U1), Us = [U1]
    ;   K == body, \+ memberchk(const, Ty), \+ memberchk(auto, Ty), \+ memberchk('&', Ty), \+ E = [g('{', _, _)|_], \+ memberchk(static, Ty), append(Ty, [X, ';'], U1), Us = [U1, [X, '='|E0]] ).
c_said(synonym, _, _, _, [using, T, '='|X], [[typedef|D]]) :- append(X0, [';'], X), append(X0, [T, ';'], D).

c_same(unnamed_ns, cpp, Ns, 'the unnamed namespace has a name and a using directive', Ns1) :-
    c_at(Ns, [namespace, g('{', B, C)|R], [namespace, N, g('{', B, C), using, namespace, N, ';'|R], Ns1), c_fresh(Ns, 'n_', N).

c_same(index, _, Ns, What, Ns1) :-
    c_at(Ns, [A, g('[', I, _)|R], [g('(', ['*', g('(', [A, '+'|I], ')')], ')')|R], Ns1), atom(A), c_name(A), \+ c_keyword(A), I \== [], format(atom(What), 'the element of `~w` is `*(~w + i)`', [A, A]).

c_same(string, _, Ns, 'two string literals are one', Ns1) :-
    c_at(Ns, [A, B|R], [C|R], Ns1), atom(A), atom(B), sub_atom(A, 0, 1, _, '"'), sub_atom(B, 0, 1, _, '"'), sub_atom(A, 0, _, 1, A1), sub_atom(B, 1, _, 0, B1), atom_concat(A1, B1, C).

%% a member function's body names a member: this->m
c_same(this, cpp, Ns, What, Ns1) :-
    c_at(Ns, [K, N, g('{', B, C)|R], [K, N, g('{', B1, C)|R], Ns1), memberchk(K, [struct, class, union]), atom(N), c_data_members(B, Ms), Ms \== [],
    c_this_bodies(B, Ms, B1), B1 \== B, format(atom(What), 'the members in the bodies of `~w` are reached by this->', [N]).

%% using n::f; f(...)  is n::f(...); using namespace n; and a name of n
c_same(using, cpp, Ns, What, Ns1) :-
    c_inside(Ns, _, Us, New-Whole), append(P, [[using|U]|Q], Us),
    (   U = [N, '::', F, ';'], atom(F), Fs = [F] ; U = [namespace, N, ';'], c_units(Ns, Fu), member([namespace, N, g('{', B, _)|_], Fu), c_names(B, Fs) ),
    c_qualified(Q, N, Fs, Q1), Q1 \== Q, append(P, Q1, New), c_whole(Whole, Ns1), format(atom(What), 'what `~w` brings is named by its path', [N]).

%% f(int x = 3), f() is f(3)
c_same(default, cpp, Ns, What, Ns1) :-
    c_at(Ns, [F, g('(', Ps, C)|R], [F, g('(', Ps, C)|R], _), atom(F), c_name(F), \+ c_keyword(F), last_param(Ps, N, V), !,
    c_call_with(Ns, F, N, V, Ns1), Ns1 \== Ns, format(atom(What), 'the last argument of `~w` is written in its calls', [F]).

%% template < class T > ... N ...: N<A> is N_1 with A for T
c_same(instance, cpp, Ns, What, Ns1) :-
    c_units(Ns, Us), append(P, [[template, '<', K, T, '>'|D]|Q], Us), atom(T), memberchk(K, [class, typename, int, bool, char, long, unsigned]),
    c_template_name(D, N), c_instances(Q, N, As), As \== [], length(As, L), L =< 4, c_write_out(As, 1, N, T, D, Ds, Map), c_use_instances(Q, N, Map, Q1), append(P, Ds, A1), append(A1, Q1, Us1), append(Us1, Ns1),
    format(atom(What), 'the instances of the template `~w` are written out', [N]).

%% struct S { int f() { ... } }: int f(); there and int S::f() { ... } after
c_same(outside, cpp, Ns, What, Ns1) :-
    c_units(Ns, Us), append(P, [U|Q], Us), U = [K, N|H], memberchk(K, [struct, class, union]), atom(N), c_name(N), append(H0, [g('{', B, C)|R], H), \+ member(g(_, _, _), H0),
    c_units(B, Bs), append(P1, [F|Q1], Bs), append(Ty, [M, g('(', Ps, ')')|T0], F), atom(M), c_name(M), \+ c_keyword(M), append(T1, [g('{', Bd, '}')], T0), \+ memberchk(':', T1), \+ memberchk(friend, Ty), !,
    append(Ty, [M, g('(', Ps, ')')|T1], D0), append(D0, [';'], D), append(P1, [D|Q1], Bs1), append(Bs1, B1), append(H0, [g('{', B1, C)|R], H1),
    findall(X, ( member(X, Ty), \+ memberchk(X, [static, virtual, explicit, inline]) ), Ty1), findall(X, ( member(X, T1), \+ memberchk(X, [override, final]) ), T2),
    append([inline|Ty1], [N, '::', M, g('(', Ps, ')')|T2], O0), append(O0, [g('{', Bd, '}')], O), append(P, [[K, N|H1], O|Q], Us1), append(Us1, Ns1), format(atom(What), '`~w::~w` is defined outside its class', [N, M]).

%% an enumerator, a const int: its value where it is used
c_same(value, _, Ns, What, Ns1) :-
    c_constant(Ns, N, V), c_value_uses(Ns, N, V, Ns1), Ns1 \== Ns, format(atom(What), '`~w` is written as its value', [N]).

%% typedef X T; T y is X y
c_same(synonym, _, Ns, What, Ns1) :-
    c_units(Ns, Us), append(P, [U|Q], Us), ( U = [typedef|D], append(X, [T, ';'], D) ; U = [using, T, '='|D], append(X, [';'], D) ), atom(T), c_name(T), X = [_|_], \+ member(g(_, _, _), X), \+ memberchk('*', X), \+ memberchk('&', X),
    c_rename_to(Q, T, X, Q1), Q1 \== Q, append(P, [U|Q1], Us1), append(Us1, Ns1), format(atom(What), '`~w` is written as its type', [T]).

%% struct { struct { int a; }; } x; x.a is struct { struct { int a; } s_1; } x; x.s_1.a
c_same(member, _, Ns, What, Ns1) :-
    c_at(Ns, [K, g('{', B, C), ';'|R], [K, g('{', B, C), S, ';'|R], Ns0), memberchk(K, [struct, union]), c_in_type(Ns, B), c_fresh(Ns, 's_', S), c_member_names(B, Ms), Ms \== [],
    c_step(Ns0, Ms, S, B, Ns1), format(atom(What), 'the unnamed member is `~w`', [S]).

c_same(block, _, Ns, What, Ns1) :-
    c_at(Ns, [K|R0], New, Ns1), memberchk(K, [for, while, if, else, do]),
    (   memberchk(K, [else, do]) -> R0 = R, H = [K] ; R0 = [g('(', Is, C)|R], H = [K, g('(', Is, C)] ),
    \+ R = [g('{', _, _)|_], \+ R = [';'|_], \+ ( K == else, R = [if|_] ), c_statement(R, S, Q), S \== [],
    append(H, [g('{', S, '}')|Q], New), c_line_of(S, L), format(atom(What), 'the body `~w` is a block', [L]).

c_same(tag, _, Ns, What, Ns1) :-
    c_at(Ns, [K, g('{', B, C)|R], [K, T, g('{', B, C)|R], Ns1), memberchk(K, [struct, union, class, enum]), \+ R = [';'|_],
    c_fresh(Ns, 't_', T), format(atom(What), 'the unnamed ~w is `~w`', [K, T]).

c_same(typedef, Lang, Ns, What, Ns1) :-
    c_at(Ns, [typedef, K, g('{', B, C), T|R], New, Ns1), memberchk(K, [struct, union, class, enum]), atom(T), c_name(T),
    (   R = [';'|Q] -> ( Lang == cpp -> New = [K, T, g('{', B, C), ';'|Q] ; New = [typedef, K, T, g('{', B, C), T, ';'|Q] )
    ;   R = [','|Q], ( Lang == cpp -> New = [K, T, g('{', B, C), ';', typedef, T|Q] ; New = [typedef, K, T, g('{', B, C), T, ';', typedef, T|Q] ) ),
    format(atom(What), 'the typedef `~w` is a named ~w', [T, K]).

c_same(split, _, Ns, What, Ns1) :-
    c_inside(Ns, _, Us, New-Whole), append(P, [U|Q], Us), U \= [typedef|_],
    (   append(H, [K, N, g('{', B, C)|D], U), memberchk(K, [struct, union, class, enum]), atom(N), c_name(N), D \== [';'], D = [_|_], last(D, ';'), \+ ( member(X, H), \+ atom(X) )
    ->  append([K, N|D], [], D1), append(H, D1, U2), New0 = [[K, N, g('{', B, C), ';'], U2]
    ;   last(U, ';'), \+ member(g('{', _, _), U), \+ memberchk('<', U), \+ U = [using|_], \+ U = [return|_], append(Ty, [X|R], U), Ty = [_|_], \+ ( member(Y, Ty), \+ atom(Y) ), \+ memberchk('*', Ty), \+ memberchk('&', Ty), \+ memberchk('=', Ty),
        last(Ty, LT), ( c_name(LT) ; memberchk(LT, ['*', '&']) ), append(D1, [','|D2], [X|R]), \+ memberchk(',', D1), D1 \== [], D2 \== [], !,
        append(Ty, D1, U1a), append(U1a, [';'], U1), append(Ty, D2, U2), New0 = [U1, U2] ),
    append(P, New0, A), append(A, Q, New), c_whole(Whole, Ns1), c_line_of(U, L), format(atom(What), '`~w` is two declarations', [L]).

c_same(object, _, Ns, What, Ns1) :-
    c_at(Ns, [union, g('{', B, C), ';'|R], [union, g('{', B, C), O, ';'|R], Ns0), \+ c_in_type(Ns, B),
    c_fresh(Ns, 'u_', O), c_member_names(B, Ms), Ms \== [], c_reach(Ns0, Ms, O, B, Ns1),
    format(atom(What), 'the unnamed union''s object is `~w`', [O]).

c_same(arrow, _, Ns, What, Ns1) :-
    c_at(Ns, [X, '->', N|R], [g('(', ['*', X], ')'), '.', N|R], Ns1), atom(X), c_name(X), atom(N),
    format(atom(What), '`~w->~w` is `(*~w).~w`', [X, N, X, N]).

%% every place of a rule: again and again until none is left
c_same_all(R, L, Ns, Ns1) :- c_same_times(12, R, L, Ns, 0, N, Ns1), N > 1.
c_same_times(0, _, _, Ns, N, N, Ns) :- !.
c_same_times(K, R, L, Ns, N0, N, Ns1) :-
    (   c_same(R, L, Ns, _, Ns2), Ns2 \== Ns -> N1 is N0 + 1, K1 is K - 1, c_same_times(K1, R, L, Ns2, N1, N, Ns1)
    ;   N = N0, Ns1 = Ns ).

%% ---- helpers ------------------------------------------------------------------------

%% c_at(Ns, Tail, New, Ns1): a tail of a list of nodes, at any depth, and the whole with New in its place
c_at(Ns, T, New, Ns1) :- append(P, T, Ns), T = [_|_], append_later(P, New, Ns1).
c_at(Ns, T, New, Ns1) :- append(P, [g(O, Is, C)|Q], Ns), c_at(Is, T, New, Js), append_later(P, [g(O, Js, C)|Q], Ns1).
%% New is bound after: the list is made when it is asked (freeze-less: New may be a variable tail)
append_later([], N, N).
append_later([X|P], N, [X|R]) :- append_later(P, N, R).

%% a statement: a control with its own, a block, or what a `;' ends
c_statement([K, g('(', Is, C)|R], [K, g('(', Is, C)|S], Q) :- memberchk(K, [for, while, switch]), !, c_statement(R, S, Q).
c_statement([if, g('(', Is, C)|R], [if, g('(', Is, C)|S], Q) :- !,
    c_statement(R, S1, R1), ( R1 = [else|R2] -> c_statement(R2, S2, Q), append(S1, [else|S2], S) ; S = S1, Q = R1 ).
c_statement([do|R], [do|S], Q) :- !, c_statement(R, S1, [while, G, ';'|Q]), append(S1, [while, G, ';'], S).
c_statement([g('{', Is, C)|R], [g('{', Is, C)], R) :- !.
c_statement([';'|R], [';'], R) :- !.
c_statement([T|R], [T|S], Q) :- c_statement_(R, S, Q).
c_statement_([';'|R], [';'], R) :- !.
c_statement_([T|R], [T|S], Q) :- c_statement_(R, S, Q).

c_fresh(Ns, P, T) :- c_flat(Ns, Ts), between(1, 99, I), atom_concat(P, I, T), \+ memberchk(T, Ts), !.

%% the union is an unnamed MEMBER of a type: it has no object of its own
c_in_type(Ns, B) :- append(P, [g('{', Is, _)|_], Ns), ( c_group_kind(P, class), c_has(Is, B) ; c_in_type(Is, B) ), !.
c_in_type(Ns, B) :- member(g(_, Is, _), Ns), c_in_type(Is, B), !.
c_has(Is, B) :- ( append(_, [union, g('{', B1, _)|_], Is), B1 == B ; member(g(_, Js, _), Is), c_has(Js, B) ), !.

c_member_names(B, Ms) :- findall(M, c_member_name(B, M), Ms0), sort(Ms0, Ms).
c_member_name(B, M) :- append(_, [M, X|_], B), atom(M), c_name(M), \+ c_keyword(M), memberchk(X, [';', ':', '=', ',', g('[', _, _), g('{', _, _)]).
c_member_name(B, M) :- append(_, [K, g('{', Is, _), ';'|_], B), memberchk(K, [struct, union]), c_member_name(Is, M).

%% a member's name, used bare or after a namespace's path, is reached through the object
c_reach(Ns, Ms, O, B, Ns1) :- c_reach_(Ns, none, Ms, O, B, Ns1).
c_reach_([], _, _, _, _, []).
c_reach_([g(X, Is, C)|R], _, Ms, O, B, [g(X, Js, C)|R1]) :- !, ( Is == B -> Js = Is ; c_reach_(Is, none, Ms, O, B, Js) ), c_reach_(R, none, Ms, O, B, R1).
c_reach_([T|R], P, Ms, O, B, R1) :- atom(T), memberchk(T, Ms), \+ memberchk(P, ['.', '->', struct, union, enum, int, char, auto, '&']), !, R1 = [O, '.', T|R2], c_reach_(R, T, Ms, O, B, R2).
c_reach_([T|R], _, Ms, O, B, [T|R1]) :- c_reach_(R, T, Ms, O, B, R1).

c_data_members(B, Ms) :- c_units(B, Us), findall(M, ( member(U, Us), last(U, ';'), \+ ( member(G, U), G = g('(', _, _) ), c_member_name(U, M) ), Ms0), sort(Ms0, Ms).
c_this_bodies(B, Ms, B1) :- c_units(B, Us), maplist(c_this_unit(Ms), Us, Us1), append(Us1, B1).
c_this_unit(Ms, U, U1) :- ( append(H, [g('(', Ps, C)|T0], U), append(T1, [g('{', Bd, D)|T2], T0), \+ memberchk(static, H) -> c_this_words(Bd, none, Ms, Bd1), append(T1, [g('{', Bd1, D)|T2], T3), append(H, [g('(', Ps, C)|T3], U1) ; U1 = U ).
c_this_words([], _, _, []).
c_this_words([g(O, Is, C)|R], _, Ms, [g(O, Js, C)|R1]) :- !, c_this_words(Is, O, Ms, Js), c_this_words(R, C, Ms, R1).
c_this_words([T|R], P, Ms, R2) :- ( memberchk(T, Ms), \+ memberchk(P, ['.', '->', '::']) -> R2 = [this, '->', T|R1] ; R2 = [T|R1] ), c_this_words(R, T, Ms, R1).

c_qualified([], _, _, []).
c_qualified([U|Us], N, Fs, [V|Vs]) :- c_paths(U, none, N, Fs, V), c_qualified(Us, N, Fs, Vs).
c_paths([], _, _, _, []).
c_paths([g(O, Is, C)|R], _, N, Fs, [g(O, Js, C)|R1]) :- !, c_paths(Is, O, N, Fs, Js), c_paths(R, C, N, Fs, R1).
c_paths([T|R], P, N, Fs, R2) :- ( memberchk(T, Fs), \+ memberchk(P, ['.', '->', '::']), \+ ( atom(P), c_name(P), \+ memberchk(P, [return, else, case, throw]) ) -> R2 = [N, '::', T|R1] ; R2 = [T|R1] ), c_paths(R, T, N, Fs, R1).

last_param(Ps, N, V) :- ( append(A, [','|L], Ps), \+ memberchk(',', L) -> findall(x, member(',', A), Xs), length(Xs, N0), N is N0 + 1 ; L = Ps, N = 0 ), append(Ty, ['='|V], L), Ty \== [], V \== [].
c_call_with([], _, _, _, []).
c_call_with([F, g('(', As, C)|R], F, N, V, [F, g('(', Bs, C)|R1]) :- !, ( As == [] -> K = 0 ; findall(x, member(',', As), Xs), length(Xs, K0), K is K0 + 1 ), ( K =:= N, \+ memberchk('=', As) -> ( As == [] -> Bs = V ; append(As, [','|V], Bs) ) ; Bs = As ), c_call_with(R, F, N, V, R1).
c_call_with([g(O, Is, C)|R], F, N, V, [g(O, Js, C)|R1]) :- !, c_call_with(Is, F, N, V, Js), c_call_with(R, F, N, V, R1).
c_call_with([T|R], F, N, V, [T|R1]) :- c_call_with(R, F, N, V, R1).

c_template_name([K, N|_], N) :- memberchk(K, [struct, class, union]), !, atom(N).
c_template_name(D, N) :- append(_, [N, g('(', _, _)|_], D), atom(N), c_name(N), !.
c_instances(Us, N, As) :- findall(A, ( member(U, Us), c_flat(U, Ts), append(_, [N, '<', A, '>'|_], Ts), atom(A) ), As0), sort(As0, As).
c_write_out([], _, _, _, _, [], []).
c_write_out([A|As], I, N, T, D, [D2|Ds], [A-M|Map]) :- format(atom(M), '~w_~w', [N, I]), c_rename(D, T, A, D1), c_rename(D1, N, M, D2), I1 is I + 1, c_write_out(As, I1, N, T, D, Ds, Map).
c_use_instances([], _, _, []).
c_use_instances([U|Us], N, Map, [V|Vs]) :- c_use_instance(U, N, Map, V), c_use_instances(Us, N, Map, Vs).
c_use_instance([], _, _, []).
c_use_instance([N, '<', A, '>'|R], N, Map, [M|R1]) :- memberchk(A-M, Map), !, c_use_instance(R, N, Map, R1).
c_use_instance([g(O, Is, C)|R], N, Map, [g(O, Js, C)|R1]) :- !, c_use_instance(Is, N, Map, Js), c_use_instance(R, N, Map, R1).
c_use_instance([T|R], N, Map, [T|R1]) :- c_use_instance(R, N, Map, R1).

c_constant(Ns, N, V) :- c_flat(Ns, Ts), append(_, [N, '=', V, X|_], Ts), findall(x, member(N, Ts), [_, _|_]), atom(N), c_name(N), \+ c_keyword(N), atom(V), atom_codes(V, [C|_]), c_digit(C), memberchk(X, [',', '}', ';']),
    findall(x, append(_, [N, '='|_], Ts), [_]), \+ append(_, [N, '++'|_], Ts), \+ append(_, ['++', N|_], Ts), \+ append(_, ['&', N|_], Ts).
c_value_uses(Ns, N, V, Ns1) :- c_value_uses_(Ns, none, N, V, Ns1).
c_value_uses_([], _, _, _, []).
c_value_uses_([g(O, Is, C)|R], _, N, V, [g(O, Js, C)|R1]) :- !, c_value_uses_(Is, O, N, V, Js), c_value_uses_(R, C, N, V, R1).
c_value_uses_([N, '='|R], _, N, V, [N, '='|R1]) :- !, c_value_uses_(R, '=', N, V, R1).
c_value_uses_([T|R], P, N, V, [S|R1]) :- ( T == N, \+ memberchk(P, ['.', '->', '::']) -> S = V ; S = T ), c_value_uses_(R, T, N, V, R1).

c_rename_to([], _, _, []).
c_rename_to([U|Us], T, X, [V|Vs]) :- is_list(U), !, c_rename_to(U, T, X, V), c_rename_to(Us, T, X, Vs).
c_rename_to([g(O, Is, C)|R], T, X, [g(O, Js, C)|R1]) :- !, c_rename_to(Is, T, X, Js), c_rename_to(R, T, X, R1).
c_rename_to([T|R], T, X, R2) :- !, append(X, R1, R2), c_rename_to(R, T, X, R1).
c_rename_to([S|R], T, X, [S|R1]) :- c_rename_to(R, T, X, R1).

%% .a and ->a of the unnamed member's names go through its name
c_step([], _, _, _, []).
c_step([g(O, Is, C)|R], Ms, S, B, [g(O, Js, C)|R1]) :- !, ( Is == B -> Js = Is ; c_step(Is, Ms, S, B, Js) ), c_step(R, Ms, S, B, R1).
c_step([P, M|R], Ms, S, B, [P, S, '.', M|R1]) :- memberchk(P, ['.', '->']), atom(M), memberchk(M, Ms), !, c_step(R, Ms, S, B, R1).
c_step([T|R], Ms, S, B, [T|R1]) :- c_step(R, Ms, S, B, R1).

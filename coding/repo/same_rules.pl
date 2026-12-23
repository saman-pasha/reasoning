%% coding/repo/same_rules.pl -- WHAT C AND C++ SAY BY OTHER WORDS, AS DATA (2.102.0).
%%
%% This file is read, not loaded: same_write.pl writes a compiler's code
%% from it, in the form the compiler has a program's words in, and the same
%% code, with the plain words, makes the forms that c_same.pl offers.
%%
%% same(Name, Languages, Kind, From, To, Conditions, Why)
%%   Kind    tail: From stands anywhere in a list of nodes
%%           inner(Before): inside brackets of a unit; Before are units put before it
%%           scope(Kinds, Out, Us, Us1): From is a unit of a body, a file, a space (a namespace, extern "C"), a class or an
%%           unnamed class (Kinds), Out the names that
%%           the lists around it declare, and vague(yes) inside a function or a class that other units may have too,
%%           Us the units after it, Us1 what they become
%%   From, To are lists of
%%     word           the word itself           o(X, Words)  one of these keywords, a(X, Words) one of these names
%%     n(X)           a name, no keyword        x(X)         any one node
%%     b(Is) p(Is) k(Is)   { } ( ) [ ] with Is inside
%%     bg(X) pg(X) kg(X)   such a group, whole
%%     s(X)           any nodes, up to the next element
%%     e(X)           nodes with no `,' or `;' among them, one at least
%%     st(X)          one statement             r(X)         what is left
%%     f(X, Prefix)   a name that the program does not have (in To)
%%   Conditions are goals over the code below; \+ [Goal] must not hold; either(Goals) is one of them, the narrow one
%%   first: the loop takes the first of those that mend the most.
%%
%% code(Name/Arity, Clauses): the predicates the rules and the pass need. leaf(Kind, Word, Line) stands for a word as the compiler has it,
%% x_ for the prefix of the compiler's names.
%% pass_first(Name, Needs): the pass calls Name over the whole program first, where a predicate of Needs is among the code.
%%
%% A rule here is a claim: same_prove.pl asks the reference compiler about it over any programs one has. A program may be one
%% file of several, so a claim is about a unit: what another file sees of it, its symbols, stays as it is (2.104.0).
%% whole(Name): the claim holds for a program of one file alone; a form that explains a fault, no change of a compiler.
whole(unnamed_ns).

%% ---- the rules ---------------------------------------------------------------------

same(typedef, [cpp], tail,
     [typedef, o(K, [struct, union, class, enum]), bg(B), n(T), ';', r(R)], [o(K), n(T), bg(B), ';', r(R)], [no_name_in(B, T)],
     'a typedef of an unnamed type is the type by that name ([dcl.typedef]/4)').
same(typedef, [cpp], tail,
     [typedef, o(K, [struct, union, class, enum]), bg(B), n(T), ',', r(R)], [o(K), n(T), bg(B), ';', typedef, n(T), r(R)], [no_name_in(B, T)],
     '... and the names after it are typedefs of the named type').
same(typedef, [cpp], tail,
     [typedef, o(K, [struct, union, class]), n(T), bg(B), n(N), r(R)], [o(K), n(T), bg(B), ';', typedef, n(T), n(N), r(R)], [functions(B)],
     '... and a named class is defined before its typedef').
same(unnamed_ns, [cpp], tail,
     [namespace, bg(B), r(R)], [namespace, n(N), bg(B), using, namespace, n(N), ';', r(R)], [one_name(n, N)],
     'an unnamed namespace has a name, one in the whole program, and a using directive ([namespace.unnamed]/1)').
same(attribute, [c, cpp], tail,
     ['__attribute__', p([p([a(A, [unused, '__unused__', maybe_unused])])]), r(R)], [r(R)], [],
     'an attribute that only quiets a warning says nothing of what the program does').
same(block, [c, cpp], tail,
     [o(K, [for, while]), pg(H), st(S), r(R)], [o(K), pg(H), b([s(S)]), r(R)], [no_block(S)],
     'the statement of a loop is a block ([stmt.iter]/2)').
same(arrow, [c, cpp], tail,
     [n(X), '->', n(M), r(R)], [p(['*', n(X)]), '.', n(M), r(R)], [a_pointer(X), \+ [a_member(X)]],
     'p->m is (*p).m for a pointer p ([expr.ref]/2)').
same(tag, [cpp], scope([body, unnamed], Out, Us, Us),
     [s(P), o(K, [struct, union, class]), bg(B), x(X), r(R)], [s(P), o(K), f(T, t), bg(B), x(X), r(R)], [no_word(X, ';'), no_typedef(P), \+ [torn(B)], \+ [memberchk(vague(yes), Out)]],
     'an unnamed type of an object may have a name where no other file sees it: in a function, in an unnamed class').
same(hoist, [c, cpp], inner([[o(K), n(N), bg(B), ';']]),
     [o(K, [enum, struct, union]), n(N), bg(B), r(R)], [o(K), n(N), r(R)], [],
     'a type defined inside an expression is defined before it (C 6.2.1/7: its scope begins there)').
same(hoist, [c, cpp], inner([[o(K), n(N), bg(B), ';']]),
     [o(K, [enum, struct, union]), bg(B), r(R)], [o(K), f(N, h), r(R)], [],
     '... with a name, where it has none').
same(apart, [c, cpp], scope([body], Out, Us, Us1),
     [r(U)], [r(U1)],
     [declares(U, Ds), member(N, Ds), own_name(U, N), \+ [lost_path(N)], once_here(Us, N, Out), \+ [names_outer(U, N)], by_itself(U, Us, N), \+ [two_kinds(U, Us, N)], \+ [shared(U, Out)], either([path_in([U], N), path_in([U|Us], N), hides([U|Us], N, Out)]), other(N, M), a_tag(U, N), rename(U, [], N, M, U1), rename_units(Us, N, M, Us1)],
     'a local that hides a name may have any other name ([basic.scope.block])').
same(apart, [c, cpp], scope([body], Out, Us, Us),
     [for, pg(H), r(S)], [for, pg(H1), r(S1)],
     [for_names(H, Ds), member(N, Ds), \+ [lost_path(N)], either([path_in([[H]], N), path_in([[H|S]], N), hides([[H|S]], N, Out)]), other(N, M), a_tag([], N), rename([H], [], N, M, [H1]), rename(S, [], N, M, S1)],
     '... a for''s own name too').
same(apart, [c, cpp], scope([file, space, class], Out, Us, Us),
     [s(A), pg(P), b([r(B)])], [s(A), pg(P1), b([r(B1)])],
     [parameters(P, Ds), member(N, Ds), \+ [lost_path(N)], either([path_in([[P]], N), path_in([[P|B]], N), hides([[P|B]], N, Out)]), other(N, M), a_tag([], N), rename([P], [], N, M, [P1]), rename(B, [], N, M, B1)],
     '... and a parameter').
same(enum_apart, [c, cpp], scope([body], Out, Us, Us1),
     [r(U)], [r(U1)],
     [enum_names(U, Ds), member(N, Ds), \+ [lost_path(N)], again([U|Us], N, Out), \+ [memberchk(vague(yes), Out)], once_here(Us, N, Out), by_itself(U, Us, N), \+ [names_outer(U, N)], \+ [two_kinds(U, Us, N)], other(N, M), a_tag(U, N), rename(U, [], N, M, U1), rename_units(Us, N, M, Us1)],
     'a block''s enumeration is one of its own: its name and its enumerators'' may be any others ([dcl.enum]/11, C 6.2.1)').
same(object, [cpp], scope([body], _, Us, Us1),
     [s(A), union, b([r(B)]), ';'], [s(A), union, b([r(B1)]), n(O), ';'], [fresh(u, O), named_members(B, [O], B1, Ms), Ms = [_|_], \+ [captured(A, Us, Ms)], reach_units(Us, Ms, Us1)],
     'an unnamed union declares an object, whose members its names are ([class.union.anon]/1)').
same(object, [cpp], scope([file], _, Us, Us1),
     [s(A), union, b([r(B)]), ';'], [s(A), union, b([r(B1)]), n(O), ';'], [has(A, static), fresh(u, O), named_members(B, [O], B1, Ms), Ms = [_|_], reach_units(Us, Ms, Us2), reach_root_units(Us2, Ms, Us1)],
     '... after `::'' too, where it is the file''s').
same(object, [cpp], scope([file], _, Us, Us1),
     [namespace, n(N), b([r(Is)])], [namespace, n(N), b([r(Js)])], [closed(N, Us), object_in(Is, Js, Ms), reach_path_units(Us, N, Ms, Us1)],
     '... a path of its namespace reaches them too').
same(class, [cpp], scope([body, unnamed], Out, Us, [[s(P), o(K), n(T), x(X), r(R)]|Us]),
     [s(P), o(K, [struct, union, class]), bg(B), x(X), r(R)], [o(K), n(T), bg(B), ';'], [objects(X, R), functions(B), no_typedef(P), \+ [torn(B)], \+ [memberchk(vague(yes), Out)], fresh(t, T)],
     'an unnamed class with objects is a class with a name, declared before them ([class.pre]/1)').
same(class, [cpp], scope([file, space], _, Us, [[s(P), o(K), n(T), x(X), r(R)]|Us]),
     [s(P), o(K, [struct, union, class]), bg(B), x(X), r(R)], [namespace, b([o(K), n(T), bg(B), ';'])], [objects(X, R), functions(B), no_typedef(P), \+ [torn(B)], fresh(t, T)],
     '... in an unnamed namespace where the object is the file''s: no other file sees either').
same(defined, [cpp], scope([body, file, space], _, Us, [[s(P), n(T), x(X), r(R)]|Us]),
     [s(P), o(K, [struct, union, class]), n(T), bg(B), x(X), r(R)], [o(K), n(T), bg(B), ';'], [objects(X, R), no_typedef(P), \+ [a_thing(T)], \+ [torn(B)], either([complete(B), true])],
     'a class defined in the declaration of its objects may be defined before it ([class.pre]/1)').
same(defined, [cpp], scope([body, file, space], Out, Us, [[s(P), o(K), n(T), x(X), r(R)]|Us]),
     [s(P), o(K, [struct, union, class]), n(T), bg(B), x(X), r(R)], [o(K), n(T), bg(B), ';'], [objects(X, R), no_typedef(P), a_thing(T), \+ [memberchk(vague(yes), Out)], \+ [torn(B)], either([complete(B), true])],
     '... and is named after its key where an object has its name ([dcl.type.elab])').
same(function, [cpp], scope([body, file, space, class], _, Us, Us),
     [s(P), o(K, [struct, union, class]), n(T), b([r(B)]), r(R)], [s(P), o(K), n(T), b([static, void, n(F), p([]), ';', r(B)]), r(R)], [\+ [functions(g(none, B, none))], inner_functions(g(none, B, none)), \+ [torn(g(none, B, none))], fresh(f, F)],
     'a class may declare one static member function more, which nobody calls ([class.static.mfct])').
same(function, [cpp], scope([body, file, space, class, unnamed], _, Us, Us),
     [s(P), o(K, [struct, union, class]), b([r(B)]), x(X), r(R)], [s(P), o(K), b([static, void, n(F), p([]), ';', r(B)]), x(X), r(R)], [no_word(X, ';'), no_typedef(P), \+ [functions(g(none, B, none))], inner_functions(g(none, B, none)), \+ [torn(g(none, B, none))], fresh(f, F)],
     '... an unnamed one too').
same(key, [cpp], scope([body], Out, Us, Us1),
     [r(U)], [r(U)], [enum_tag(U, N), once_here(Us, N, Out), \+ [a_thing(N)], \+ [an_enumerator(N)], a_tag([], N), keyed(Us, N, Us1)],
     'an enumeration''s name and that name after `enum'' are the same type ([dcl.type.elab])').
same(range, [cpp], scope([body], _, Us, Us),
     [r(U)], [r(U1)], [loop_of_rows(U, U1)],
     'a loop over the rows of an array is one over their numbers, and a row has its type ([stmt.ranged]/1)').

same(tag_apart, [c], scope([body, file], _, Us, Us1),
     [r(U)], [r(U1)], [defines(U, T), member(V, Us), \+ [union_end(V)], declarator(V, T), other(T, M), retag([U|Us], T, M, [U1|Us1])],
     'a type may have any other name than an object beside it (C 6.2.3)').
same(tag_apart, [cpp], scope([body], Out, Us, Us1),
     [r(U)], [r(U1)], [\+ [memberchk(vague(yes), Out)], defines(U, T), \+ [lost_path(T)], member(V, Us), \+ [union_end(V)], declarator(V, T), other(T, M), retag([U|Us], T, M, [U1|Us1])],
     '... in C++ in a function, where no symbol has it ([basic.scope.hiding]/2)').
same(alias, [cpp], scope([file], _, Us, Us1),
     [namespace, n(N), b([r(Is)])], [namespace, n(N), b([r(Is)])], [has_name(Is, N), other(N, M), aliased(Us, N, M, Us1)],
     'a namespace that has a member of its own name may be called by another name, an alias''s ([namespace.alias])').
same(using, [cpp], scope([body], Out, Us, [[r(U1)]|Us1]),
     [r(U)], [using, n(N), '::', n(M), ';'], [path_of_space(U, N, M), \+ [lost_path(M)], either([mode(K, addressed), mode(K, asked), mode(K, any)]), fits(K, U, [N, '::', M]), \+ [memberchk(own(M), Out)], unused([U|Us], M), off_paths([U|Us], K, N, M, [U1|Us1])],
     'a using-declaration brings a namespace''s name into a block ([namespace.udecl])').
same(using, [cpp], scope([body], Out, Us, [[r(U1)]|Us1]),
     [r(U)], [using, '::', n(M), ';'], [path_of_file(U, M), \+ [lost_path(M)], either([mode(K, addressed), mode(K, asked), mode(K, any)]), fits(K, U, ['::', M]), \+ [memberchk(own(M), Out)], unused([U|Us], M), off_files([U|Us], K, M, [U1|Us1])],
     '... and one of the file''s own').
same(bare, [cpp], scope([body], Out, Us, Us),
     [r(U)], [r(U1)], [path_of_file(U, M), only_there(M, Out), \+ [lost_path(M)], either([mode(K, addressed), mode(K, asked), mode(K, any)]), fits(K, U, ['::', M]), off_files([U], K, M, [U1])],
     '`::'' and a name that nothing else in the program has is that name ([basic.lookup.unqual])').
same(ref_init, [cpp], scope([body, file, space], _, Us, Us),
     [s(A), '&', n(R), p([e(E)]), ';'], [s(A), '&', n(R), '=', s(E), ';'], [type_last(A), an_object(E)],
     'a reference initialized in ( ) is one with = ([dcl.init.ref])').
same(ref_init, [cpp], scope([body, file, space], _, Us, Us),
     [s(A), '&', n(R), b([e(E)]), ';'], [s(A), '&', n(R), '=', s(E), ';'], [type_last(A), an_object(E)],
     '... or in { }').
same(value, [cpp], scope([body], Out, Us, Us),
     [s(A), '&', n(R), '=', x(E), ';'], [s(A), n(R), '=', x(E), ';'], [type_last(A), only_const(A), a_value(E), \+ [shared(A, Out)]],
     'a reference to const bound to a value is an object of its own with that value ([dcl.init.ref]/5)').

%% ---- the pass --------------------------------------------------------------------------

code(pass/2, [
    (x_pass(Ts0, Ts) :- ( x_wanted(Ts0), \+ x_spelled(Ts0), \+ getenv('X_OFF', _) -> x_taken(Ts0), x_rounds(3, Ts0, Ts), ( Ts == Ts0 -> true ; nb_setval('$x_did', yes) ) ; Ts = Ts0 ))]).
%% the program's own names in the form of those made here
code(taken/1, [
    (x_taken(Ts) :- findall(W, ( member(leaf(_, W, _), Ts), atom(W), once(sub_atom(W, _, _, _, '__')) ), Ws0), sort(Ws0, Ws), nb_setval('$x_taken', Ws), nb_setval('$x_fresh', 0), nb_setval('$x_made', []))]).
%% a rule may have its place only after another: again while something changes, three times at most
code(rounds/3, [
    (x_rounds(K, Ts0, Ts) :- x_tree(Ts0, Ns0), x_before(Ns0), x_walk(Ns0, file, [], Ns), x_flat(Ns, Ts1), ( ( Ts1 == Ts0 ; K =< 1 ) -> Ts = Ts1 ; K1 is K - 1, x_rounds(K1, Ts1, Ts) ))]).
%% a program that asks how a type or a function is spelled keeps every name
code(spelled/1, [
    (x_spelled(Ts) :- member(leaf(_, W, _), Ts), memberchk(W, [typeid, '__PRETTY_FUNCTION__', '__FUNCSIG__']), !)]).
pass_first(twice, [again/3, find_rows/1, only_there/2]).
pass_first(paths, [path_in/2]).
pass_first(find_rows, [loop_of_rows/2]).
pass_first(find_pointers, [a_pointer/1]).
pass_first(find_members, [a_member/1]).
pass_first(find_used, [closed/2]).
pass_first(find_spaces, [path_of_space/3]).
pass_first(find_types, [a_type/1]).
pass_first(find_objects, [an_object/1]).
pass_first(find_enumerators, [a_value/1]).
pass_first(find_parameters, [only_there/2, a_thing/1]).
pass_first(find_things, [two_kinds/3, a_thing/1]).
pass_first(find_declared, [complete/1]).
pass_first(find_all_enumerators, [an_enumerator/1]).
pass_first(find_lost_paths, [lost_path/1]).
code(wanted/1, [
    (x_wanted(Ts) :- member(leaf(_, W, _), Ts), x_key(W), !)]).

code(tree/2, [
    (x_tree(Ts, Ns) :- x_nodes(Ts, end(file), Ns, _, _))]).
code(nodes/5, [
    x_nodes([], _, [], none, []),
    (x_nodes([leaf(K, W, L)|Ts], C, Ns, E, R) :-
        (   W == C -> Ns = [], E = leaf(K, W, L), R = Ts
        ;   x_bracket(W, C1) -> x_nodes(Ts, C1, Is, E1, R1), Ns = [g(leaf(K, W, L), Is, E1)|Ns1], x_nodes(R1, C, Ns1, E, R)
        ;   Ns = [leaf(K, W, L)|Ns1], x_nodes(Ts, C, Ns1, E, R) ))]).
code(bracket/2, [
    x_bracket('(', ')'), x_bracket('{', '}'), x_bracket('[', ']')]).
code(flat/2, [
    x_flat([], []),
    (x_flat([g(O, Is, C)|Ns], [O|Ts]) :- !, x_flat(Is, T1), x_flat(Ns, T2), ( C == none -> append(T1, T2, Ts) ; append(T1, [C|T2], Ts) )),
    (x_flat([T|Ns], [T|Ts]) :- x_flat(Ns, Ts))]).

%% each list of nodes, from the outside in: its units by the rules of a scope, its places by the others
code(walk/4, [
    (x_walk(Ns0, Kind, Out, Ns) :-
        (   Kind == group -> Ns1 = Ns0, Out1 = Out
        ;   x_units(Ns0, Us0), x_unit_rules(Us0, Kind, Out, Us), append(Us, Ns1), findall(N, ( member(U, Us), x_declared_in(U, N) ), Ds), append(Ds, Out, Out2), ( Kind == class -> Out1 = [vague(yes)|Out2] ; Out1 = Out2 ) ),
        x_tails(Ns1, Ns2), x_inside(Ns2, [], Out1, Ns))]).
code(inside/4, [
    x_inside([], _, _, []),
    (x_inside([g(O, Is, C)|Ns], P, Out, [g(O, Js, C)|Ms]) :- !, x_kind(O, P, K), ( K == body -> x_own_of(P, Out, Out1) ; Out1 = Out ), x_walk(Is, K, Out1, Js), x_inside(Ns, [g(O, Is, C)|P], Out, Ms)),
    (x_inside([T|Ns], P, Out, [T|Ms]) :- ( T = leaf(_, ';', _) -> P1 = [] ; P1 = [T|P] ), x_inside(Ns, P1, Out, Ms))]).
%% own(N): the list itself has an N already, as a parameter or by a unit before (unit_rules). vague(yes): other units may have
%% the function too, and its local types and static objects have one name in all of them ([basic.def.odr]/15)
code(own_of/3, [
    (x_own_of(P, Out, Out1) :- findall(N, ( member(N, Out), ( atom(N) ; N = vague(_) ) ), Out9), ( \+ memberchk(vague(yes), Out9), x_head_of(P, W), memberchk(W, [inline, constexpr, consteval, template]) -> Out0 = [vague(yes)|Out9] ; Out0 = Out9 ), ( P = [G|_], G = g(leaf(_, '(', _), _, _) -> x_parameters(G, Ds), findall(own(N), member(N, Ds), Os), append(Ds, Out0, Out2), append(Os, Out2, Out1) ; Out1 = Out0 ))]).
%% the words of a function's head, back to the body before it
code(head_of/2, [
    (x_head_of(P, W) :- member(T, P), ( T = g(leaf(_, '{', _), _, _) -> !, fail ; T = leaf(_, W, _) ))]).
%% what a brace opens, by the words before it
code(kind/3, [
    (x_kind(leaf(_, O, _), P, K) :-
        (   O \== '{' -> K = group
        ;   P = [g(leaf(_, '(', _), _, _)|_] -> K = body
        ;   P = [leaf(_, W, _)|_], memberchk(W, [struct, class, union]) -> K = unnamed
        ;   member(leaf(_, W, _), P), memberchk(W, [struct, class, union, enum]) -> K = class
        ;   member(leaf(_, W, _), P), memberchk(W, [namespace, extern]) -> K = space
        ;   P = [leaf(_, W, _)|_], memberchk(W, ['=', ',', return]) -> K = group
        ;   x_valued(P) -> K = group
        ;   K = body ))]).
%% ... values: after a name, a type or an array's brackets, where no function's `->' stands before
code(valued/1, [
    (x_valued([T|R]) :- ( T = leaf(name, _, _) ; T = leaf(_, W, _), memberchk(W, ['>', int, char, short, long, double, float, unsigned, signed, bool]) ; T = g(leaf(_, '[', _), _, _), R = [leaf(name, _, _)|_] ), \+ member(leaf(_, '->', _), R), !)]).
code(tails/2, [
    x_tails([], []),
    (x_tails(Ns0, Ns) :- x_tail(_, Ns0, Ns1), Ns1 \== Ns0, !, x_tails(Ns1, Ns)),
    (x_tails([T|Ns0], [T|Ns]) :- x_tails(Ns0, Ns))]).
code(unit_rules/4, [
    x_unit_rules([], _, _, []),
    (x_unit_rules([U|Us], K, Out, Vs) :- ( x_unit(_, K, Out, U, Us, V, Us1), \+ ( V == [U], Us1 == Us ) -> append(V, Us1, Ws), x_unit_rules(Ws, K, Out, Vs) ; Vs = [U|Vs1], ( K == body -> x_declares(U, Ds), findall(own(N), member(N, Ds), Os), append(Os, Out, Out1) ; Out1 = Out ), x_unit_rules(Us, K, Out1, Vs1) ))]).
%% a rule inside a unit's brackets, those of a body aside, and the head of a statement that is a scope of its own
code(inner_at/4, [
    (x_inner_at(N, U, V, Bs) :- append(P, [g(O, Is, C)|Q], U), O \= leaf(_, '{', _), \+ ( last(P, leaf(_, W, _)), memberchk(W, [for, while, if, switch]) ), ( append(P1, R, Is), x_inner(N, R, R1, Bs), append(P1, R1, Js) ; x_inner_at(N, Is, Js, Bs) ), !, append(P, [g(O, Js, C)|Q], V))]).

%% the line of a list's first word
code(first_line/2, [
    (x_first_line([N|_], L) :- ( N = leaf(_, _, L) ; N = g(leaf(_, _, L), _, _) ), !)]).

%% ---- what the command says -----------------------------------------------------------------------

%% The translator's command over one file goes through here once (mend.pl puts the call before the command's own predicate).
%% A program whose words the pass has changed and that is refused all the same is told of as it stands: the same command runs
%% again with the pass off, and what that one prints and ends with is the answer. So no program that was taken before is refused
%% for the pass, and a wrong one has the messages it had. Any other answer says the program's names, not those made here.
code(door/1, [
    (x_door(P) :- \+ nb_current('$x_in', _), nb_setval('$x_in', yes), current_prolog_flag(os_argv, As), last(As, Q), atom_concat(P, '(', C), sub_atom(Q, _, _, _, C), !)]).
code(command/1, [
    (x_command(G) :-
        with_output_to(atom(T0), x_held(G, R)),
        (   nb_current('$x_did', yes), ( R = threw(_) -> true ; sub_atom(T0, _, _, _, 'error: ') -> true ), x_as_it_stands(T, S) -> write(T), flush_output, halt(S)
        ;   x_written(T0, T), write(T), ( R = threw(E) -> throw(E) ; R == yes ) ))]).
code(held/2, [
    (x_held(G, R) :- catch(( G -> R = yes ; R = no ), E, R = threw(E)))]).
code(as_it_stands/2, [
    (x_as_it_stands(T, S) :-
        \+ getenv('X_OFF', _), current_prolog_flag(os_argv, As), findall(Q, ( member(A, As), x_quoted(A, Q) ), Qs),
        atomic_list_concat(['X_OFF=1'|Qs], ' ', C), catch(proc_run(C, 3600000, Cs, S), _, fail), S =\= 124, atom_codes(T, Cs))]).
code(quoted/2, [
    (x_quoted(A, Q) :- atomic_list_concat(Ps, '\'', A), atomic_list_concat(Ps, '\'\\\'\'', A1), atomic_list_concat(['\'', A1, '\''], Q))]).
%% each name made here that stands for one of the program's, where it stands as a whole word
code(written/2, [
    (x_written(T0, T) :- ( nb_current('$x_made', L) -> true ; L = [] ), x_written_(L, T0, T)),
    x_written_([], T, T),
    (x_written_([M-N|L], T0, T) :- atomic_list_concat(Ps, M, T0), ( Ps = [P|Qs], Qs \== [] -> x_put_back(Qs, P, M, N, Rs), atomic_list_concat([P|Rs], T1) ; T1 = T0 ), x_written_(L, T1, T))]).
code(put_back/5, [
    x_put_back([], _, _, _, []),
    (x_put_back([Q|Qs], P, M, N, [W, Q|Rs]) :- ( ( sub_atom(P, _, 1, 0, A), x_word_char(A) ; sub_atom(Q, 0, 1, _, B), x_word_char(B) ) -> W = M ; W = N ), x_put_back(Qs, Q, M, N, Rs))]).
code(word_char/1, [
    (x_word_char(A) :- ( A == '_' ; A @>= a, A @=< z ; A @>= 'A', A @=< 'Z' ; A @>= '0', A @=< '9' ), !)]).
%% N is what the program calls M: where a name goes out by itself, as to a debugger
code(shown/2, [
    (x_shown(M, N) :- atom(M), nb_current('$x_made', L), memberchk(M-N, L), !)]).

%% ---- units ---------------------------------------------------------------------------------

%% a declaration, a definition or a statement: up to its `;', or up to a body that nothing follows
code(units/2, [
    x_units([], []),
    (x_units(Ns, [U|Us]) :- Ns = [_|_], x_one_unit(Ns, [], U, R), x_units(R, Us))]).
code(one_unit/4, [
    (x_one_unit([], A, U, []) :- reverse(A, U)),
    (x_one_unit([N|R], A, U, R1) :-
        (   ( N = leaf(_, ';', _) ; N = g(leaf(_, '{', _), _, _), x_body_ends(A, R) ) -> reverse([N|A], U), R1 = R
        ;   x_one_unit(R, [N|A], U, R1) ))]).
code(body_ends/2, [
    (x_body_ends(A, R) :-
        \+ ( R = [leaf(_, N, _)|_], memberchk(N, [else, catch, ';', ',', ')', '=', '.', '->']) ),
        (   A == [] -> true
        ;   append(B, [leaf(_, W, _)|_], A), memberchk(W, [struct, class, union, enum]), \+ member(g(leaf(_, '(', _), _, _), B) -> fail
        ;   last(A, leaf(_, F, _)), memberchk(F, [struct, class, union, enum, typedef, return]) -> fail
        ;   member(leaf(_, '=', _), A) -> fail
        ;   A = [g(leaf(_, '(', _), _, _)|_] -> true
        ;   member(leaf(_, W1, _), A), memberchk(W1, [namespace, extern, else, do, try, const, noexcept, override, final]) -> true ))]).

%% ---- statements, elements ----------------------------------------------------------------------

code(statement/3, [
    (x_statement([g(O, Is, C)|R], [g(O, Is, C)], R) :- O = leaf(_, '{', _), !),
    (x_statement([leaf(K, W, L), G|R], [leaf(K, W, L), G|S], Q) :- memberchk(W, [for, while, switch, if]), !, x_statement(R, S0, Q0),
        ( W == if, Q0 = [E|Q1], E = leaf(_, else, _) -> x_statement(Q1, S1, Q), append(S0, [E|S1], S) ; S = S0, Q = Q0 )),
    (x_statement([leaf(K, do, L)|R], [leaf(K, do, L)|S], Q) :- !, x_statement(R, S0, [W, G, E|Q]), append(S0, [W, G, E], S)),
    (x_statement(Ns, S, Q) :- append(S0, [E|Q], Ns), E = leaf(_, ';', _), !, append(S0, [E], S))]).
code(element/3, [
    (x_element([T|R], [T|E], Q) :- \+ ( T = leaf(_, W, _), memberchk(W, [',', ';']) ), x_element_(R, E, Q)),
    (x_element_([T|R], [T|E], Q) :- \+ ( T = leaf(_, W, _), memberchk(W, [',', ';']) ), !, x_element_(R, E, Q)),
    x_element_(R, [], R)]).
code(no_block/1, [
    (x_no_block([T|_]) :- T \= g(leaf(_, '{', _), _, _), T \= leaf(_, ';', _))]).
code(no_word/2, [
    (x_no_word(T, W) :- T \= leaf(_, W, _))]).
%% what stands behind a class's body are its objects, up to a `;'. Where the body's own `;' is missing the next declaration
%% stands there, and the program is none: it must stay one that is refused
code(objects/2, [
    (x_objects(X, R) :- ( X = leaf(name, _, _) -> \+ R = [leaf(name, _, _)|_] ; X = leaf(_, W, _) -> memberchk(W, ['*', '&', '&&']) ; X = g(leaf(_, '(', _), _, _) ), last([X|R], leaf(_, ';', _)))]).
%% a class that has one name for an object and for a function, or for two objects, is none ([class.mem.general]/5): the compiler
%% may have a word for it only by the form it stands in
code(torn/1, [
    (x_torn(g(_, Is, _)) :- x_units(Is, Us), findall(N-K, ( member(U, Us), x_member_as(U, N, K) ), NKs), append(_, [N-object|R], NKs), ( memberchk(N-function, NKs) ; memberchk(N-object, R) ), !),
    (x_torn(g(_, Is, _)) :- append(_, [leaf(_, K, _)|R], Is), memberchk(K, [struct, union, class]), ( R = [G|_] ; R = [leaf(name, _, _), G|_] ), G = g(leaf(_, '{', _), _, _), x_torn(G), !)]).
code(member_as/3, [
    (x_member_as(U, N, K) :- U = [T|_], x_type_start(T, U), x_declarator(U, N), once(append(_, [leaf(name, N, _), X|_], U)), ( X = g(leaf(_, '(', _), _, _) -> K = function ; K = object ))]).
%% a class that has a member of a class which the program only declares is refused, and the compiler's words for it may be those
%% of the form it stands in
code(complete/1, [
    (x_complete(B) :- nb_getval('$x_declared', Ds), \+ ( member(D, Ds), \+ x_no_name_in(B, D) ))]).
code(find_declared/1, [
    (x_find_declared(Ns) :- findall(D, ( x_list_in(Ns, L), append(_, [leaf(_, K, _), leaf(name, D, _), leaf(_, ';', _)|_], L), memberchk(K, [struct, union, class]) ), Ds0), sort(Ds0, Ds1), findall(D, ( member(D, Ds1), \+ ( x_list_in(Ns, L), append(_, [leaf(_, K, _), leaf(name, D, _), g(leaf(_, '{', _), _, _)|_], L), memberchk(K, [struct, union, class]) ) ), Ds), nb_setval('$x_declared', Ds))]).
code(list_in/2, [
    x_list_in(Ns, Ns),
    (x_list_in(Ns, L) :- member(g(_, Is, _), Ns), x_list_in(Is, L))]).

%% ---- names ---------------------------------------------------------------------------------------

%% the names that a unit of a body declares: its objects, a tag it defines, its enumerators; a for's own
code(declares/2, [
    (x_declares(U, Ns) :- findall(N, x_declared(U, N), Ns0), sort(Ns0, Ns))]).
code(declared/2, [
    (x_declared(U, N) :- U = [T|_], x_type_start(T, U), ( x_declarator(U, N) ; x_binding(U, N) )),
    (x_declared(U, N) :- append(_, [leaf(_, K, _)|R], U), memberchk(K, [enum, struct, union, class]), ( R = [leaf(_, K1, _)|R0], memberchk(K1, [class, struct]) -> true ; R0 = R ), R0 = [leaf(name, N, _)|R1], ( R1 = [G|_] ; R1 = [leaf(_, ':', _)|R2], append(_, [G|_], R2) ), G = g(leaf(_, '{', _), _, _)),
    (x_declared(U, N) :- append(_, [leaf(_, enum, _)|R], U), \+ R = [leaf(_, class, _)|_], \+ R = [leaf(_, struct, _)|_], append(_, [g(leaf(_, '{', _), Is, _)|_], R), !, x_enumerator(Is, N)),
    (x_declared(U, N) :- append(_, [leaf(_, union, _), g(leaf(_, '{', _), Is, _), leaf(_, ';', _)], U), x_member_name(Is, N)),
    (x_declared([leaf(_, using, _), leaf(name, N, _), leaf(_, '=', _)|_], N)),
    (x_declared([leaf(_, using, _)|R], N) :- append(_, [leaf(_, '::', _), leaf(name, N, _), leaf(_, ';', _)], R))]).
%% ... and what a namespace has, which a using may bring out
code(declared_in/2, [
    (x_declared_in(U, N) :- x_declared(U, N)),
    (x_declared_in([leaf(_, namespace, _), leaf(name, _, _), g(_, Is, _)|_], N) :- x_units(Is, Us), member(U, Us), x_declared_in(U, N))]).
code(enum_names/2, [
    (x_enum_names(U, Ds) :- member(leaf(_, enum, _), U), findall(N, ( x_declared(U, N), \+ x_declarator(U, N) ), Ds0), sort(Ds0, Ds))]).
code(for_names/2, [
    (x_for_names(g(_, H, _), Ds) :- append(I, [leaf(_, S, _)|_], H), memberchk(S, [';', ':']), !, x_declares_as(I, Ds))]).
code(parameters/2, [
    (x_parameters(g(_, Ps, _), Ds) :- x_declares_as(Ps, Ds0), findall(N, ( append(_, [P, leaf(name, N, _), leaf(_, ',', _)|_], Ps), P \= leaf(_, ',', _), x_typed(P) ), Ds1), append(Ds0, Ds1, Ds2), findall(N, ( append(_, [leaf(_, ',', _)|R], Ps), x_declares_as(R, Ds3), member(N, Ds3) ), Ds4), append(Ds2, Ds4, Ds5), sort(Ds5, Ds))]).
code(declares_as/2, [
    (x_declares_as(I, Ds) :- ( I = [T|_], append(I, [leaf(mark, ';', _)], U), x_type_start(T, U) -> findall(N, ( x_declarator(U, N) ; x_binding(U, N) ), Ds) ; Ds = [] ))]).
code(type_word/1, [
    (x_type_word(W) :- memberchk(W, [int, char, short, long, double, float, unsigned, signed, bool, void, auto, const, volatile, static, constexpr, struct, class, union, enum, wchar_t, char8_t, char16_t, char32_t, '_Bool', register, thread_local, typename,
                                      extern, inline, typedef, mutable, virtual, friend, template]))]).
code(type_start/2, [
    (x_type_start(leaf(_, W, _), _) :- ( W == decltype ; x_type_word(W) ), !),
    (x_type_start(leaf(name, _, _), [_, T|_]) :- ( T = leaf(name, _, _) ; T = leaf(_, W, _), memberchk(W, ['::', '<', '*', '&', const]) ), !)]).
%% auto [a, b]
code(binding/2, [
    (x_binding(U, N) :- append(_, [leaf(_, auto, _)|R], U), ( R = [G|_] ; R = [leaf(_, A, _), G|_], memberchk(A, ['&', '&&']) ), G = g(leaf(_, '[', _), Is, _), !, member(leaf(name, N, _), Is))]).
%% what an unnamed union's body names, what is unnamed inside it too
code(member_name/2, [
    (x_member_name(Is, N) :- append(_, [leaf(name, N, _), X|_], Is), x_ends_member(X)),
    (x_member_name(Is, N) :- append(_, [leaf(_, K, _), g(leaf(_, '{', _), Js, _), leaf(_, ';', _)|_], Is), memberchk(K, [struct, union]), x_member_name(Js, N))]).
%% what U declares as N is an object or a type of its own: no function, no unnamed union's member, no name of another place
code(own_name/2, [
    (x_own_name(U, N) :- \+ append(_, [leaf(_, union, _), g(_, _, _), leaf(_, ';', _)], U), \+ ( U = [leaf(_, W, _)|_], memberchk(W, [extern, using, friend]) ), \+ ( append(_, [leaf(name, N, _), g(leaf(_, '(', _), Ps, _)|_], U), ( Ps == [] ; Ps = [T|_], x_type_start(T, Ps) ) ))]).
%% an object of U is one with other units' in a function that they may have too
code(shared/2, [
    (x_shared(U, Out) :- memberchk(vague(yes), Out), member(leaf(_, W, _), U), memberchk(W, [static, thread_local]), !)]).
%% no other unit of the list declares an N, as a type or as an object
code(once_here/3, [
    (x_once_here(Us, N, Out) :- \+ memberchk(own(N), Out), \+ ( member(V, Us), x_declared(V, N) ))]).
%% a name's scope begins after its declarator, an enumerator's after its value: an N there is the one outside, and so is the
%% type of `N N;'
code(names_outer/2, [
    (x_names_outer(U, N) :- ( append(H, [leaf(_, E, _)|_], U), memberchk(E, ['=', ';', ',']) -> true ; H = U ), append(_, [leaf(name, N, _)|R], H), member(leaf(name, N, _), R)),
    (x_names_outer(U, N) :- append(_, [leaf(name, N, _)|R], U), x_in_dimensions(R, N)),
    (x_names_outer(U, N) :- append(_, [leaf(_, enum, _)|R], U), member(g(leaf(_, '{', _), Is, _), R), append(P, [leaf(name, N, _)|Q], Is), ( x_mentions(P, N) ; Q = [leaf(_, '=', _)|V], x_element(V, E, _), x_mentions(E, N) ))]).
code(in_dimensions/2, [
    (x_in_dimensions([g(leaf(_, '[', _), Is, _)|R], N) :- ( x_mentions(Is, N) ; x_in_dimensions(R, N) ), !)]).
code(mentions/2, [
    (x_mentions(Is, N) :- member(leaf(name, N, _), Is)),
    (x_mentions(Is, N) :- member(g(_, Js, _), Is), x_mentions(Js, N))]).
%% no path through U's enumeration names N after it
code(by_itself/3, [
    (x_by_itself(U, Us, N) :- \+ ( append(_, [leaf(_, enum, _), leaf(name, E, _)|_], U), member(V, [U|Us]), x_path_by(V, E, N) ))]).
code(path_by/3, [
    (x_path_by(U, E, N) :- append(_, [leaf(name, E, _), leaf(_, '::', _), leaf(name, N, _)|_], U)),
    (x_path_by(U, E, N) :- member(g(_, Is, _), U), x_path_by(Is, E, N))]).
%% U defines a type N, some object is an N too, and an N stands bare in the units after: which of the two it is, C and C++
%% do not agree (C 6.2.3)
code(two_kinds/3, [
    (x_two_kinds(U, Us, N) :- append(_, [leaf(_, K, _), leaf(name, N, _)|R], U), memberchk(K, [enum, struct, union, class]), member(g(leaf(_, '{', _), _, _), R), nb_getval('$x_things', Ts), memberchk(N, Ts), nb_setval('$x_tag', none), member(V, Us), x_says(V, [], N), !)]).
%% an object, a function or a parameter of the program is an N
code(a_thing/1, [
    (x_a_thing(N) :- ( nb_getval('$x_things', Ts), memberchk(N, Ts) ; nb_getval('$x_parameters', Ps), memberchk(N, Ps) ), !)]).
code(find_things/1, [
    (x_find_things(Ns) :- findall(N, x_thing_of(Ns, N), Ts0), sort(Ts0, Ts), nb_setval('$x_things', Ts)),
    (x_thing_of(Ns, N) :- x_units(Ns, Us), member(U, Us), U = [T|_], x_type_start(T, U), x_declarator(U, N)),
    (x_thing_of(Ns, N) :- member(g(_, Is, _), Ns), x_thing_of(Is, N))]).
%% N is the name of a type that U defines, or not: kept for x_bare/3
code(a_tag/2, [
    (x_a_tag(U, N) :- ( append(_, [leaf(_, K, _), leaf(name, N, _)|R], U), memberchk(K, [enum, struct, union, class]), member(g(leaf(_, '{', _), _, _), R) -> T = N ; T = none ), nb_setval('$x_tag', T))]).
%% each declarator's name, before its `=': a type, a `*' or a `,' stands before it, and what follows a declarator after it;
%% where a class is defined, after its body
code(declarator/2, [
    (x_declarator(U, N) :- append(H, [leaf(_, decltype, _), _|R], U), \+ member(leaf(_, '=', _), H), !, x_declarator_(R, leaf(keyword, auto, 0), N)),
    (x_declarator(U, N) :- ( append(H, [G|R], U), G = g(leaf(_, B, _), _, _), memberchk(B, ['{', '(']) -> true ; H = [], R = U ), ( B == '{', member(leaf(_, K, _), H), memberchk(K, [struct, class, union, enum]), \+ member(leaf(_, '=', _), H) -> x_declarator_(R, G, N) ; x_declarator_(U, none, N) )),
    (x_declarator_([leaf(_, '=', _)|R], _, N) :- !, append(_, [leaf(_, ',', _)|R1], R), !, x_declarator_(R1, leaf(mark, ',', 0), N)),
    (x_declarator_([leaf(_, '<', _)|R], P, N) :- P = leaf(name, _, _), x_angle(R, 1, G, R1), !, x_declarator_(R1, G, N)),
    (x_declarator_([T|R], P, N) :- T = leaf(K, W, _), K == kind(name), \+ x_reserved(W), x_typed(P), R = [X|_], ( X = g(_, _, _) ; X = leaf(_, E, _), memberchk(E, [';', '=', ',', ':']) ), N = W),
    (x_declarator_([G, X|_], P, N) :- G = g(leaf(_, '(', _), [leaf(_, A, _)|Is], _), memberchk(A, ['&', '&&', '*']), x_typed(P), X = g(_, _, _), last(Is, leaf(name, N, _))),
    (x_declarator_([T|R], _, N) :- x_declarator_(R, T, N))]).
%% a word of the compiler's own, `__attribute__' or `_BitInt': no name that a program declares ([lex.name]/3, C 7.1.3)
code(reserved/1, [
    (x_reserved(W) :- ( sub_atom(W, 0, 2, _, '__') ; sub_atom(W, 0, 1, _, '_'), sub_atom(W, 1, 1, _, C), C @>= 'A', C @=< 'Z' ), !)]).
%% to the end of a template's arguments
code(angle/4, [
    (x_angle([T|R], D, G, R1) :- \+ T = leaf(_, ';', _), ( T = leaf(_, '<', _) -> E is D + 1 ; T = leaf(_, '>', _) -> E is D - 1 ; T = leaf(_, '>>', _) -> E is D - 2 ; E = D ), ( E =< 0 -> G = T, R1 = R ; x_angle(R, E, G, R1) ))]).
code(typed/1, [
    x_typed(g(leaf(_, '{', _), _, _)),
    (x_typed(leaf(K, P, _)) :- ( K == kind(keyword), \+ memberchk(P, [return, goto, new, delete, throw, case, sizeof, enum, struct, union, class, namespace, using]) ; K == kind(name) ; memberchk(P, ['*', '&', '&&', '>', ',']) ), !)]).
code(enumerator/2, [
    (x_enumerator([leaf(name, N, _)|_], N)),
    (x_enumerator(Is, N) :- append(_, [leaf(_, ',', _), leaf(name, N, _)|_], Is))]).

%% a name hides another: a path names it in the units after; or a list around declares it; or the program declares it
%% at two places
code(hides/3, [
    (x_hides(Us, N, Out) :- ( x_path_in(Us, N) ; memberchk(N, Out) ), !)]).
code(again/3, [
    (x_again(Us, N, Out) :- ( x_hides(Us, N, Out) ; nb_getval('$x_twice', Ds), memberchk(N, Ds) ), !)]).
code(path_in/2, [
    (x_path_in(Us, N) :- nb_getval('$x_paths', Ps), memberchk(N, Ps), member(U, Us), x_path_of(U, N), !)]).
code(path_of/2, [
    (x_path_of(U, N) :- append(_, [leaf(_, '::', _), leaf(name, N, _)|_], U)),
    (x_path_of(U, N) :- member(g(_, Is, _), U), x_path_of(Is, N))]).
code(paths/1, [
    (x_paths(Ns) :- findall(N, x_path_of(Ns, N), Ps0), sort(Ps0, Ps), nb_setval('$x_paths', Ps))]).
%% some path to N names nothing that the program has: `::N' where no unit of the file declares an N, `A::N' where the program's
%% namespace A has none. Such a text is no program, or the name is a header's, which is not read here: what it names stays as it is
code(lost_path/1, [
    (x_lost_path(N) :- nb_getval('$x_lost', Ls), memberchk(N, Ls))]).
code(find_lost_paths/1, [
    (x_find_lost_paths(Ns) :-
        findall(A-N, x_path_to(Ns, none, A, N), Ps0), sort(Ps0, Ps),
        ( Ps == [] -> Ls = [] ; findall(A, member(A-_, Ps), As0), sort(As0, As), findall(D, ( member(A, As), x_scope_name(Ns, A, D) ), Ds0), sort(Ds0, Ds), findall(N, ( member(A-N, Ps), memberchk(space(A), Ds), \+ memberchk(A-N, Ds) ), Ls) ),
        nb_setval('$x_lost', Ls))]).
%% each path A::N, with the name before the `::', or `::' where none is
code(path_to/4, [
    (x_path_to([leaf(_, '::', _), leaf(name, N, _)|_], P, A, N) :- ( P = name(A) -> true ; P \== '>', A = '::' )),
    (x_path_to([g(_, Is, _)|_], _, A, N) :- x_path_to(Is, none, A, N)),
    (x_path_to([T|Ns], P, A, N) :- ( T = leaf(name, W, _) -> Q = name(W) ; T = leaf(_, W, _) -> Q = W ; P == decltype -> Q = '>' ; Q = none ), x_path_to(Ns, Q, A, N))]).
%% what the file has, and what each namespace A of the program has where no type is an A too
code(scope_name/3, [
    (x_scope_name(Ns, '::', D) :- !, ( D = space('::') ; x_file_name(Ns, N), D = '::'-N )),
    (x_scope_name(Ns, A, D) :- \+ x_a_type_named([Ns], A), x_list_in(Ns, L), append(_, [leaf(_, namespace, _), leaf(name, A, _), g(leaf(_, '{', _), Is, _)|_], L), ( D = space(A) ; x_file_name(Is, N), D = A-N ))]).
code(file_name/2, [
    (x_file_name(Ns, N) :- x_units(Ns, Us), member(U, Us), x_unit_name(U, N))]).
%% a unit's names, a namespace's own, a class's that is only declared, and what an extern "C", an unnamed or an inline namespace
%% holds
code(unit_name/2, [
    (x_unit_name(U, N) :- x_declared(U, N)),
    (x_unit_name(U, N) :- append(H, [leaf(_, K, _), leaf(name, N, _)|R], U), memberchk(K, [namespace, struct, union, class]), \+ member(leaf(_, using, _), H), ( K == namespace ; R = [leaf(_, ';', _)] )),
    (x_unit_name(U, N) :- append(H, [g(leaf(_, '{', _), Is, _)|_], U), ( H = [leaf(_, extern, _)|_] ; H = [leaf(_, namespace, _)] ; H = [leaf(_, inline, _), leaf(_, namespace, _)|_] ), !, x_file_name(Is, N))]).
code(twice/1, [
    (x_twice(Ns) :- x_all_declared(Ns, Ds, []), msort(Ds, Es), findall(N, append(_, [N, N|_], Es), Ts), sort(Ts, Us), nb_setval('$x_twice', Us))]).
code(all_declared/3, [
    (x_all_declared(Ns, Ds, R) :- x_units(Ns, Us), findall(N, ( member(U, Us), x_declared(U, N) ), Ms), append(Ms, D1, Ds), x_all_inner(Ns, D1, R)),
    x_all_inner([], R, R),
    (x_all_inner([g(_, Is, _)|Ns], Ds, R) :- !, x_all_declared(Is, Ds, D1), x_all_inner(Ns, D1, R)),
    (x_all_inner([_|Ns], Ds, R) :- x_all_inner(Ns, Ds, R))]).

%% N is M where it stands bare; P are the nodes before, the nearest first, back to a `;'. After a using that brings an N
%% the name is that one, to the end of its block
code(rename/5, [
    x_rename([], _, _, _, []),
    (x_rename([T|Ns], _, N, _, [T|Ns]) :- T = leaf(_, using, _), x_brings(Ns, N), !),
    (x_rename([G|Ns], P, N, M, [G1|Ms]) :- G = g(O, Is, C), !, ( x_has_own(G, P, N) -> G1 = G ; x_rename(Is, [], N, M, Js), G1 = g(O, Js, C) ), x_rename(Ns, [g(O, [], C)|P], N, M, Ms)),
    (x_rename([T|Ns], P, N, M, [T1|Ms]) :- T = leaf(K, W, L), ( W == N, x_bare(P, N, Ns) -> T1 = leaf(K, M, L) ; T1 = T ), x_nearer(T, P, P1), x_rename(Ns, P1, N, M, Ms))]).
code(brings/2, [
    x_brings([leaf(_, '::', _), leaf(name, N, _), leaf(_, ';', _)|_], N),
    (x_brings([T|Ns], N) :- T \= leaf(_, ';', _), x_brings(Ns, N))]).
code(rename_units/4, [
    x_rename_units([], _, _, []),
    (x_rename_units([U|Us], N, M, [V|Vs]) :- x_rename(U, [], N, M, V), x_rename_units(Us, N, M, Vs))]).
code(nearer/3, [
    (x_nearer(T, P, P1) :- ( T = leaf(_, ';', _) -> P1 = [] ; P1 = [T|P] ))]).
%% no member, no label; after struct and its like, and before `::', only where N is a type
code(bare/3, [
    (x_bare(P, N, Ns) :- \+ ( P = [leaf(_, W, _)|_], ( memberchk(W, ['::', '.', '->', goto]) ; memberchk(W, [struct, class, union, enum]), \+ nb_getval('$x_tag', N) ) ), \+ ( Ns = [leaf(_, '::', _)|_], \+ nb_getval('$x_tag', N) ), \+ ( P == [], Ns = [leaf(_, ':', _)|_] ))]).
%% a class whose member N is, or a scoped enumeration that has an N: the name there is another
code(has_own/3, [
    (x_has_own(g(O, Is, _), P, N) :- O = leaf(_, '{', _), x_kind(O, P, K), memberchk(K, [class, unnamed]), ( member(leaf(_, enum, _), P) -> member(leaf(_, C, _), P), memberchk(C, [class, struct]), x_enumerator(Is, N) ; x_units(Is, Us), member(U, Us), x_declared(U, N) ), !)]).

%% the members of an unnamed union by their paths: what is unnamed inside it gets a name, and its members are its
code(named_members/4, [
    x_named_members([], _, [], []),
    (x_named_members([leaf(K, W, L), g(O, Is, C), E|Ns], P, [leaf(K, W, L), g(O, Js, C), leaf(name, S, L), E|Ns1], Ms) :- O = leaf(_, '{', _), E = leaf(_, ';', _), memberchk(W, [struct, union]), !,
        x_fresh(s, S), append(P, [S], P1), x_named_members(Is, P1, Js, M1), x_named_members(Ns, P, Ns1, M2), append(M1, M2, Ms)),
    (x_named_members([T|Ns], P, [T|Ns1], Ms) :- ( T = leaf(name, M, _), Ns = [X|_], x_ends_member(X) -> Ms = [M-P|M1] ; Ms = M1 ), x_named_members(Ns, P, Ns1, M1))]).
code(ends_member/1, [
    (x_ends_member(X) :- ( X = g(leaf(_, '[', _), _, _) ; X = leaf(_, W, _), memberchk(W, [';', ',', '=', ':']) ), !)]).
%% ... where they are used: M is O.M, but where another M is declared
code(reach_units/3, [
    x_reach_units([], _, []),
    (x_reach_units([U|Us], Ms, [V|Vs]) :- x_declares(U, Ds), x_less(Ms, Ds, M1), x_reach(U, [], M1, V), x_reach_units(Us, M1, Vs))]).
code(reach/4, [
    x_reach([], _, _, []),
    (x_reach([G|Ns], P, Ms, [g(B, Js, C)|Vs]) :- G = g(B, Is, C), !, x_holds(P, G, Ns, Ds, S, Q), x_less(Ms, Ds, M1), x_kind(B, P, K),
        ( K == group -> x_reach(Is, [], M1, Js) ; x_units(Is, Us), ( memberchk(K, [class, unnamed]) -> findall(N, ( member(U, Us), x_declared(U, N) ), Es), x_less(M1, Es, M2) ; M2 = M1 ), x_reach_units(Us, M2, Vs0), append(Vs0, Js) ),
        x_reach(S, [g(B, [], C)|P], M1, V1), x_reach(Q, [g(B, [], C)|P], Ms, V2), append(V1, V2, Vs)),
    (x_reach([T|Ns], P, Ms, Vs) :- T = leaf(K, W, L), ( K == kind(name), memberchk(W-Os, Ms), x_bare(P, W, Ns) -> x_path_words(Os, L, Vs, [T|Vs1]) ; Vs = [T|Vs1] ), x_nearer(T, P, P1), x_reach(Ns, P1, Ms, Vs1))]).
code(reach_root_units/3, [
    x_reach_root_units([], _, []),
    (x_reach_root_units([U|Us], Ms, [V|Vs]) :- x_reach_root(U, ';', Ms, V), x_reach_root_units(Us, Ms, Vs)),
    x_reach_root([], _, _, []),
    (x_reach_root([g(B, Is, C)|Ns], _, Ms, [g(B, Js, C)|Vs]) :- !, x_reach_root(Is, ';', Ms, Js), x_reach_root(Ns, ')', Ms, Vs)),
    (x_reach_root([D, leaf(K, M, L)|Ns], P, Ms, [D|Vs]) :- D = leaf(_, '::', _), \+ x_name_word(P), P \== '>', memberchk(M-Os, Ms), !, x_path_words(Os, L, Vs, [leaf(K, M, L)|Vs1]), x_reach_root(Ns, M, Ms, Vs1)),
    (x_reach_root([T|Ns], _, Ms, [T|Vs]) :- T = leaf(_, W, _), x_reach_root(Ns, W, Ms, Vs))]).
code(less/3, [
    (x_less(Ms, Ds, M1) :- ( Ds == [] -> M1 = Ms ; findall(M-P, ( member(M-P, Ms), \+ memberchk(M, Ds) ), M1) ))]).
code(path_words/4, [
    x_path_words([], _, Vs, Vs),
    (x_path_words([O|Os], L, [leaf(name, O, L), leaf(mark, '.', L)|Vs], R) :- x_path_words(Os, L, Vs, R))]).
%% the names that a group in ( ) declares, and what follows it: S, where they hold, and Q
code(holds/6, [
    (x_holds(P, G, Ns, Ds, S, Q) :- G = g(leaf(_, '(', _), _, _), P = [leaf(_, W, _)|_], memberchk(W, [for, while, switch, if, constexpr]), !, ( W == for -> x_for_names(G, Ds) ; x_parameters(G, Ds) ), !, ( x_statement([leaf(keyword, W, 0), G|Ns], [_, _|S], Q) -> true ; S = Ns, Q = [] )),
    (x_holds(P, G, Ns, Ds, S, Q) :- G = g(leaf(_, '(', _), Is, _), x_parameters(G, Ds), Ds \== [], ( x_to_body(Ns, S, Q) -> true ; S = [], Q = Ns, ( Is = [leaf(keyword, _, _)|_] ; P = [leaf(name, _, _), T|_], x_typed(T), \+ member(leaf(_, '=', _), P) ) ), !),
    x_holds(_, _, Ns, [], [], Ns)]).
%% what stands between a parameter list and the end of its function's body
code(to_body/3, [
    (x_to_body(Ns, S, Q) :- append(A, [G|Q], Ns), G = g(leaf(_, '{', _), _, _), \+ ( Q = [leaf(_, ',', _)|_] ; Q = [g(leaf(_, '{', _), _, _)|_], member(leaf(_, ':', _), A) ), !, \+ ( member(leaf(_, W, _), A), memberchk(W, [';', '=']) ), append(A, [G], S))]).
%% an unnamed union among the units of a namespace, and n::M where the path names it
code(has/2, [
    (x_has(A, W) :- member(leaf(_, W, _), A), !)]).
%% a lambda after it names a member: it cannot capture an unnamed union, and the program is none ([expr.prim.lambda.capture]);
%% one that is static is not captured
code(captured/3, [
    (x_captured(A, Us, Ms) :- \+ member(leaf(_, static, _), A), member(U, Us), x_lambda_in(U, Is), member(M-_, Ms), x_mentions(Is, M), !)]).
code(lambda_in/2, [
    (x_lambda_in(Ns, Is) :- append(_, [g(leaf(_, '[', _), _, _)|R], Ns), ( R = [g(leaf(_, '{', _), Is, _)|_] ; R = [g(leaf(_, '(', _), _, _)|R1], append(_, [g(leaf(_, '{', _), Is, _)|_], R1) )),
    (x_lambda_in(Ns, Is) :- member(g(_, Js, _), Ns), x_lambda_in(Js, Is))]).
code(object_in/3, [
    (x_object_in(Is, Js, Ms) :- x_units(Is, Us), append(P, [U|Q], Us), append(A, [leaf(K, union, L), g(O, B, C), E], U), O = leaf(_, '{', _), E = leaf(_, ';', _), x_has(A, static), !,
        x_fresh(u, N), x_named_members(B, [N], B1, Ms), x_reach_units(Q, Ms, Q1), append(A, [leaf(K, union, L), g(O, B1, C), leaf(name, N, L), E], V), append(P, [V|Q1], Vs), append(Vs, Js))]).
code(reach_path_units/4, [
    x_reach_path_units([], _, _, []),
    (x_reach_path_units([U|Us], N, Ms, [V|Vs]) :- ( U = [A, B, g(O, Is, C)], A = leaf(_, namespace, _), B = leaf(name, N, _) -> x_units(Is, Js), x_reach_units(Js, Ms, Ks), append(Ks, Ls), U1 = [A, B, g(O, Ls, C)] ; U1 = U ), x_reach_path(U1, N, Ms, V), x_reach_path_units(Us, N, Ms, Vs))]).
%% no using, no alias and no definition by a path gives N's names outside it
code(closed/2, [
    (x_closed(N, Us) :- nb_getval('$x_used', Ns), \+ memberchk(N, Ns), \+ ( member(U, Us), last(U, g(leaf(_, '{', _), _, _)), append(_, [leaf(name, N, _), leaf(_, '::', _)|_], U) ))]).
code(find_used/1, [
    (x_find_used(Ns) :- x_used(Ns, Us0, []), sort(Us0, Us), nb_setval('$x_used', Us))]).
code(used/3, [
    x_used([], R, R),
    (x_used([g(_, Is, _)|Ns], Us, R) :- !, x_used(Is, Us, U1), x_used(Ns, U1, R)),
    (x_used([leaf(_, W, _)|Ns], Us, R) :- ( W == using ; W == namespace, Ns = [_, leaf(_, '=', _)|_] ), !, x_used_names(Ns, Us, U1), x_used(Ns, U1, R)),
    (x_used([_|Ns], Us, R) :- x_used(Ns, Us, R))]).
code(used_names/3, [
    (x_used_names([leaf(K, N, _)|Ns], Us, R) :- N \== ';', !, ( K == kind(name) -> Us = [N|U1] ; Us = U1 ), x_used_names(Ns, U1, R)),
    x_used_names(_, R, R)]).
code(reach_path/4, [
    x_reach_path([], _, _, []),
    (x_reach_path([g(B, Is, C)|Ns], N, Ms, [g(B, Js, C)|Vs]) :- !, x_reach_path(Is, N, Ms, Js), x_reach_path(Ns, N, Ms, Vs)),
    (x_reach_path([A, D, leaf(K, M, L)|Ns], N, Ms, [A, D|Vs]) :- A = leaf(name, N, _), D = leaf(_, '::', _), memberchk(M-Os, Ms), !, x_path_words(Os, L, Vs, [leaf(K, M, L)|Vs1]), x_reach_path(Ns, N, Ms, Vs1)),
    (x_reach_path([T|Ns], N, Ms, [T|Vs]) :- x_reach_path(Ns, N, Ms, Vs))]).

%% ---- types, namespaces, paths --------------------------------------------------------------------------

%% the types the program defines or names; a type before a declarator is known by its last word
code(find_types/1, [
    (x_find_types(Ns) :- x_types_in(Ns, Ts0, []), sort(Ts0, Ts), nb_setval('$x_types', Ts)),
    x_types_in([], R, R),
    (x_types_in([g(_, Is, _)|Ns], Ts, R) :- !, x_types_in(Is, Ts, T1), x_types_in(Ns, T1, R)),
    (x_types_in([leaf(_, K, _)|Ns], Ts, R) :- memberchk(K, [struct, class, union, enum]), ( Ns = [leaf(_, K1, _), leaf(name, N, _)|_], memberchk(K1, [class, struct]) ; Ns = [leaf(name, N, _)|_] ), !, Ts = [N|T1], x_types_in(Ns, T1, R)),
    (x_types_in([leaf(_, using, _), leaf(name, N, _), leaf(_, '=', _)|Ns], [N|Ts], R) :- !, x_types_in(Ns, Ts, R)),
    (x_types_in([leaf(_, typedef, _)|Ns], Ts, R) :- append(H, [leaf(_, ';', _)|_], Ns), last(H, leaf(name, N, _)), !, Ts = [N|T1], x_types_in(Ns, T1, R)),
    (x_types_in([_|Ns], Ts, R) :- x_types_in(Ns, Ts, R))]).
code(a_type/1, [
    (x_a_type(leaf(K, W, _)) :- ( K == kind(name) -> nb_getval('$x_types', Ts), memberchk(W, Ts) ; x_type_word(W) ), !)]).
code(type_last/1, [
    (x_type_last(A) :- last(A, T), x_a_type(T), !)]).
%% a name that the program declares and that is no type, alone or at a path's end
code(find_objects/1, [
    (x_find_objects(Ns) :- x_all_declared(Ns, Ds0, []), sort(Ds0, Ds), nb_setval('$x_objects', Ds))]).
code(an_object/1, [
    (x_an_object(E) :- last(E, leaf(name, N, _)), \+ ( member(T, E), \+ ( T = leaf(name, _, _) ; T = leaf(_, '::', _) ) ), nb_getval('$x_objects', Ds), memberchk(N, Ds), \+ x_a_type(leaf(name, N, 0)))]).
%% a const type of integers: the object is a constant expression by its name, as the reference is
code(only_const/1, [
    (x_only_const(A) :- member(leaf(_, const, _), A), \+ ( member(leaf(_, W, _), A), \+ memberchk(W, [const, auto, static, constexpr, int, unsigned, signed, long, short, char, bool]) ))]).
%% a number, or an enumerator that nothing else in the program is
code(find_enumerators/1, [
    (x_find_enumerators(Ns) :- x_all_declared(Ns, Ds0, []), msort(Ds0, Ds), findall(N, ( x_enumerator_in(Ns, N), \+ append(_, [N, N|_], Ds) ), Es0), sort(Es0, Es), nb_setval('$x_enumerators', Es)),
    (x_enumerator_in(Ns, N) :- append(_, [leaf(_, enum, _)|R], Ns), \+ ( R = [leaf(_, C, _)|_], memberchk(C, [class, struct]) ), append(H, [G|_], R), G = g(leaf(_, '{', _), Is, _), !, \+ member(leaf(_, ';', _), H), x_enumerator(Is, N)),
    (x_enumerator_in(Ns, N) :- append(_, [leaf(_, ';', _)|R], Ns), !, x_enumerator_in(R, N)),
    (x_enumerator_in(Ns, N) :- member(g(_, Is, _), Ns), x_enumerator_in(Is, N))]).
%% ... each name that an enumerator without a scope has: it hides a type of that name ([basic.scope.hiding]/2)
code(an_enumerator/1, [
    (x_an_enumerator(N) :- nb_getval('$x_all_enumerators', Es), memberchk(N, Es))]).
code(find_all_enumerators/1, [
    (x_find_all_enumerators(Ns) :- findall(N, ( x_list_in(Ns, L), append(_, [leaf(_, enum, _)|R], L), \+ ( R = [leaf(_, C, _)|_], memberchk(C, [class, struct]) ), append(H, [g(leaf(_, '{', _), Is, _)|_], R), \+ member(leaf(_, ';', _), H), \+ member(g(leaf(_, '{', _), _, _), H), x_enumerator(Is, N) ), Es0), sort(Es0, Es), nb_setval('$x_all_enumerators', Es))]).
code(a_value/1, [
    (x_a_value(E) :- ( E = leaf(number, _, _) -> true ; E = leaf(name, N, _), nb_getval('$x_enumerators', Es), memberchk(N, Es) ))]).
%% the type a unit defines by a name
code(defines/2, [
    (x_defines(U, N) :- append(_, [leaf(_, K, _)|R], U), memberchk(K, [enum, struct, union, class]), ( R = [leaf(_, K1, _)|R0], memberchk(K1, [class, struct]) -> true ; R0 = R ), !, R0 = [leaf(name, N, _)|R1], R1 = [X|_], ( X = g(leaf(_, '{', _), _, _) ; X = leaf(_, ':', _) ))]).
code(union_end/1, [
    (x_union_end(U) :- append(_, [leaf(_, union, _), g(_, _, _), leaf(_, ';', _)], U))]).
%% the type T is M in each unit: every T up to the object's declaration, after it where a type alone may stand
code(retag/4, [
    x_retag([], _, _, []),
    (x_retag([U|Us], T, M, [V|Vs]) :- nb_setval('$x_tag', T),
        (   x_declarator(U, T) -> ( append(A, [D|R], U), D = leaf(name, T, _), last(A, P), x_typed(P) -> x_rename(A, [], T, M, A1), x_tag_in(R, T, T, M, R1), append(A1, [D|R1], V) ; x_tag_in(U, none, T, M, V) ), x_tagged(Us, T, M, Vs)
        ;   x_rename(U, [], T, M, V), x_retag(Us, T, M, Vs) ))]).
code(tagged/4, [
    x_tagged([], _, _, []),
    (x_tagged([U|Us], T, M, [V|Vs]) :- x_tag_in(U, none, T, M, V), x_tagged(Us, T, M, Vs)),
    x_tag_in([], _, _, _, []),
    (x_tag_in([g(O, Is, C)|Ns], _, T, M, [g(O, Js, C)|Ms]) :- !, x_tag_in(Is, none, T, M, Js), x_tag_in(Ns, none, T, M, Ms)),
    (x_tag_in([leaf(K, W, L)|Ns], P, T, M, [leaf(K, V, L)|Ms]) :- ( W == T, ( memberchk(P, [struct, class, union, enum]) ; P \== '::', Ns = [leaf(_, '::', _)|_] ) -> V = M ; V = W ), x_tag_in(Ns, W, T, M, Ms))]).
%% a namespace that has a member of its own name, and its name in the units after it
code(has_name/2, [
    (x_has_name(Is, N) :- x_units(Is, Us), member(U, Us), x_declared(U, N), !)]).
%% a path inside it begins at the member where that is a type, else at the namespace
%% each path from the namespace N goes by its alias M, declared before them; none, no alias. Inside the namespace, opened again,
%% its member is what N names, and so is a type N of any scope there
code(aliased/4, [
    (x_aliased(Us, N, M, [[leaf(keyword, namespace, L), leaf(name, M, L), leaf(mark, '=', L), leaf(name, N, L), leaf(mark, ';', L)]|Vs]) :- Us = [U|_], x_first_line(U, L), \+ x_a_type_named(Us, N), x_alias_units(Us, N, M, Vs), Vs \== Us)]).
code(a_type_named/2, [
    (x_a_type_named(Us, N) :- member(U, Us), ( append(_, [leaf(_, K, _), leaf(name, N, _)|_], U), memberchk(K, [struct, class, union, enum, typename]) ; member(g(_, Is, _), U), x_a_type_named([Is], N) ), !)]).
code(alias_units/4, [
    x_alias_units([], _, _, []),
    (x_alias_units([U|Us], N, M, [V|Vs]) :- ( U = [leaf(_, namespace, _), leaf(name, N, _), g(_, _, _)|_] -> V = U ; x_alias_in(U, none, N, M, V) ), x_alias_units(Us, N, M, Vs))]).
code(alias_in/5, [
    x_alias_in([], _, _, _, []),
    (x_alias_in([g(O, Is, C)|Ns], _, N, M, [g(O, Js, C)|Ms]) :- !, x_alias_in(Is, none, N, M, Js), x_alias_in(Ns, ')', N, M, Ms)),
    (x_alias_in([leaf(K, W, L)|Ns], P, N, M, [leaf(K, V, L)|Ms]) :- ( W == N, P \== '::', Ns = [leaf(_, '::', _)|_] -> V = M ; V = W ), x_alias_in(Ns, W, N, M, Ms))]).
code(name_word/1, [
    (x_name_word(W) :- atom(W), \+ memberchk(W, ['(', ')', '{', '}', '[', ']', ',', ';', '=', '+', '-', '*', '/', '&', '|', '!', '<', '>', '?', ':', return, '&&', '||', '==', '!=', '<<', '>>']))]).
%% the words Ws with a `&' before them that takes their address
code(addressed/2, [
    (x_addressed(U, Ws) :- append(P, [leaf(_, '&', _)|R], U), \+ ( last(P, T), ( T = leaf(name, _, _) ; T = leaf(number, _, _) ; T = leaf(_, W, _), x_type_word(W) ; T = g(_, _, _) ) ), x_begins(Ws, R), !),
    (x_addressed(U, Ws) :- member(g(_, Is, _), U), x_addressed(Is, Ws), !),
    x_begins([], _),
    (x_begins([W|Ws], [leaf(_, W, _)|R]) :- x_begins(Ws, R))]).
%% ... or a decltype asks what they are, or stands before the object they make, or an index follows them
code(asked/2, [
    (x_asked(U, Ws) :- x_addressed(U, Ws), !),
    (x_asked(U, Ws) :- append(_, [leaf(_, decltype, _), g(_, Is, _)|R], U), ( x_within(Is, Ws) ; x_within(R, Ws) ), !),
    (x_asked(U, Ws) :- append(P, R, U), x_begins(Ws, R), length(Ws, K), length(Bs, K), append(Bs, [g(leaf(_, '[', _), _, _)|_], R), \+ last(P, leaf(_, '::', _)), !),
    (x_asked(U, Ws) :- member(g(_, Is, _), U), x_asked(Is, Ws), !)]).
code(within/2, [
    (x_within(Is, Ws) :- append(_, R, Is), x_begins(Ws, R), !),
    (x_within(Is, Ws) :- member(g(_, Js, _), Is), x_within(Js, Ws), !)]).
%% the namespaces the program has
code(find_spaces/1, [
    (x_find_spaces(Ns) :- findall(N, ( append(_, [leaf(_, namespace, _), leaf(name, N, _), g(leaf(_, '{', _), _, _)|_], Ns) ), Ss0), sort(Ss0, Ss), nb_setval('$x_spaces', Ss))]).
%% each N::M in U, a namespace's member; each ::M, the file's
code(path_of_space/3, [
    (x_path_of_space(U, N, M) :- \+ U = [leaf(_, using, _)|_], \+ U = [leaf(_, namespace, _)|_], nb_getval('$x_spaces', Ss), Ss \== [], x_path_at(U, Ss, N, M))]).
code(path_at/4, [
    (x_path_at(U, Ss, N, M) :- append(P, [leaf(name, N, _), leaf(_, '::', _), leaf(name, M, _)|R], U), memberchk(N, Ss), \+ ( last(P, leaf(_, Q, _)), memberchk(Q, ['::', using, namespace]) ), \+ R = [leaf(_, '::', _)|_]),
    (x_path_at(U, Ss, N, M) :- member(g(_, Is, _), U), x_path_at(Is, Ss, N, M))]).
code(path_of_file/2, [
    (x_path_of_file(U, M) :- \+ U = [leaf(_, using, _)|_], x_file_path(U, M))]).
code(file_path/2, [
    (x_file_path(U, M) :- append(P, [leaf(_, '::', _), leaf(name, M, _)|R], U), \+ ( last(P, leaf(_, Q, _)), ( x_name_word(Q) ; memberchk(Q, ['>', using, namespace]) ) ), \+ append(_, [leaf(_, decltype, _), g(_, _, _)], P), \+ R = [leaf(_, '::', _)|_]),
    (x_file_path(U, M) :- member(g(_, Is, _), U), x_file_path(Is, M))]).
%% M is a name of the file that no list, no parameter and no class of the program has too
code(only_there/2, [
    (x_only_there(M, Out) :- memberchk(M, Out), \+ memberchk(own(M), Out), nb_getval('$x_twice', Ds), \+ memberchk(M, Ds), nb_getval('$x_parameters', Ps), \+ memberchk(M, Ps))]).
code(find_parameters/1, [
    (x_find_parameters(Ns) :- findall(N, ( x_round(Ns, G), x_parameters(G, Ds), member(N, Ds) ), Ps0), sort(Ps0, Ps), nb_setval('$x_parameters', Ps)),
    (x_round(Ns, G) :- member(G1, Ns), G1 = g(leaf(_, O, _), Is, _), ( O == '(', G = G1 ; x_round(Is, G) ))]).
%% no unit says M bare
code(unused/2, [
    (x_unused(Us, M) :- nb_setval('$x_tag', M), \+ ( member(U, Us), x_says(U, [], M) ))]).
code(says/3, [
    (x_says([g(_, Is, _)|_], _, M) :- x_says(Is, [], M)),
    (x_says([leaf(_, M, _)|Ns], P, M) :- x_bare(P, M, Ns)),
    (x_says([T|Ns], P, M) :- x_nearer(T, P, P1), x_says(Ns, P1, M))]).
%% how much of a path's uses a rule takes: where an address is taken, where a type is asked too, or all
code(mode/2, [
    x_mode(K, K)]).
code(fits/3, [
    (x_fits(addressed, U, Ws) :- x_addressed(U, Ws)),
    (x_fits(asked, U, Ws) :- x_asked(U, Ws)),
    x_fits(any, _, _)]).
%% the units that fit, with the bare name; the path stays right in the others
code(off_paths/5, [
    x_off_paths([], _, _, _, []),
    (x_off_paths([U|Us], K, N, M, [V|Vs]) :- ( x_fits(K, U, [N, '::', M]) -> x_off(U, none, N, M, V) ; V = U ), x_off_paths(Us, K, N, M, Vs))]).
code(off_files/4, [
    x_off_files([], _, _, []),
    (x_off_files([U|Us], K, M, [V|Vs]) :- ( x_fits(K, U, ['::', M]) -> x_offf(U, ';', M, V) ; V = U ), x_off_files(Us, K, M, Vs))]).
code(off/5, [
    x_off([], _, _, _, []),
    (x_off([g(O, Is, C)|Ns], _, N, M, [g(O, Js, C)|Ms]) :- !, x_off(Is, none, N, M, Js), x_off(Ns, none, N, M, Ms)),
    (x_off([leaf(_, N, _), leaf(_, '::', _), T|Ns], P, N, M, [T|Ms]) :- T = leaf(_, M, _), P \== '::', \+ Ns = [leaf(_, '::', _)|_], !, x_off(Ns, M, N, M, Ms)),
    (x_off([T|Ns], _, N, M, [T|Ms]) :- T = leaf(_, W, _), x_off(Ns, W, N, M, Ms))]).
code(offf/4, [
    x_offf([], _, _, []),
    (x_offf([g(O, Is, C)|Ns], P, M, [g(O, Js, C)|Ms]) :- !, x_offf(Is, ';', M, Js), ( P == decltype -> Q = P ; Q = ')' ), x_offf(Ns, Q, M, Ms)),
    (x_offf([leaf(_, '::', _), T|Ns], P, M, [T|Ms]) :- T = leaf(_, M, _), \+ x_name_word(P), \+ P == '>', \+ Ns = [leaf(_, '::', _)|_], !, x_offf(Ns, M, M, Ms)),
    (x_offf([T|Ns], _, M, [T|Ms]) :- T = leaf(_, W, _), x_offf(Ns, W, M, Ms))]).

%% ---- classes, rows -----------------------------------------------------------------------------------

%% a class's body with a member function
code(functions/1, [
    (x_functions(g(_, Is, _)) :- append(_, [leaf(name, _, _), g(leaf(_, '(', _), _, _), X|_], Is), ( X = g(leaf(_, '{', _), _, _) ; X = leaf(_, W, _), memberchk(W, [const, noexcept, ';', override, '->']) ), !)]).
%% ... or with a class inside it that has one
code(inner_functions/1, [
    (x_inner_functions(g(_, Is, _)) :- append(_, [leaf(_, K, _)|R], Is), memberchk(K, [struct, union, class]), ( R = [G|_] ; R = [leaf(name, _, _), G|_] ), G = g(leaf(_, '{', _), _, _), ( x_functions(G) ; x_inner_functions(G) ), !)]).
%% the enumeration that U defines by a name
code(enum_tag/2, [
    (x_enum_tag(U, N) :- append(_, [leaf(_, enum, _)|R0], U), ( R0 = [leaf(_, K, _)|R1], memberchk(K, [class, struct]) -> true ; R1 = R0 ), R1 = [leaf(name, N, _)|R2], member(g(leaf(_, '{', _), _, _), R2), !)]).
%% N is `enum N' where it stands as a type: nothing that it could be an object of before it, and after it a name, a `*' or
%% its like, or the end of a cast
code(keyed/3, [
    x_keyed([], _, []),
    (x_keyed([U|Us], N, [V|Vs]) :- x_key_in(U, [], N, V), x_keyed(Us, N, Vs))]).
code(key_in/4, [
    x_key_in([], _, _, []),
    (x_key_in([T|Ns], _, N, [T|Ns]) :- T = leaf(_, using, _), x_brings(Ns, N), !),
    (x_key_in([G|Ns], P, N, [G1|Ms]) :- G = g(O, Is, C), !, ( x_has_own(G, P, N) -> G1 = G ; x_key_in(Is, [], N, Js), G1 = g(O, Js, C) ), x_key_in(Ns, [g(O, [], C)|P], N, Ms)),
    (x_key_in([T|Ns], P, N, Ms) :- T = leaf(_, W, L), ( W == N, x_bare(P, N, Ns), x_as_type(P, Ns) -> Ms = [leaf(keyword, enum, L), T|Ms1] ; Ms = [T|Ms1] ), x_nearer(T, P, P1), x_key_in(Ns, P1, N, Ms1))]).
code(as_type/2, [
    (x_as_type(P, Ns) :-
        \+ ( P = [leaf(K, W, _)|_], ( K == kind(name) ; memberchk(W, ['*', '&', '&&', '>', int, char, long, short, unsigned, signed, float, double, bool, void, auto, operator, typename, goto]) ) ),
        ( Ns == [] ; Ns = [leaf(K1, W1, _)|_], ( K1 == kind(name) ; memberchk(W1, ['*', '&', '&&', '>', ',', const, volatile]) ) ), !)]).
%% ... and none of that name
code(no_name_in/2, [
    (x_no_name_in(g(_, Is, _), N) :- \+ member(leaf(name, N, _), Is))]).
code(no_typedef/1, [
    (x_no_typedef(P) :- \+ member(leaf(_, typedef, _), P))]).
%% the arrays of arrays: a name the program declares once, with the number of its dimensions
code(find_rows/1, [
    (x_find_rows(Ns) :- findall(N-K, x_row_of(Ns, N, K), Ns1), nb_getval('$x_twice', Ts), findall(N-K, ( member(N-K, Ns1), \+ memberchk(N, Ts) ), Rs), nb_setval('$x_rows', Rs)),
    (x_row_of(Ns, N, K) :- x_units(Ns, Us), member(U, Us), U = [T|_], x_type_start(T, U), x_declarator(U, N), append(_, [leaf(name, N, _)|R], U), x_dimensions(R, 0, K), K >= 2),
    (x_row_of(Ns, N, K) :- member(g(_, Is, _), Ns), x_row_of(Is, N, K)),
    (x_dimensions([X|R], K0, K) :- ( X = g(leaf(_, '[', _), _, _) -> K1 is K0 + 1, x_dimensions(R, K1, K) ; ( X = leaf(_, W, _), memberchk(W, ['=', ';', ',']) ; X = g(leaf(_, '{', _), _, _) ) -> K = K0 ))]).
%% for (D : G) S over such an array is for (unsigned long i = 0; i < sizeof G / sizeof *G; ++i) { D = G[i]; S }, and
%% a loop in S over what D names is one over rows too while it has two dimensions still
code(loop_of_rows/2, [
    (x_loop_of_rows([F, g(O, H, C)|S0], [F, g(O, H1, C), g(leaf(mark, '{', L), B, leaf(mark, '}', L))]) :-
        F = leaf(_, for, L), append(D, [leaf(_, ':', _), leaf(K, G, _)], H), K == kind(name), nb_getval('$x_rows', Rs), memberchk(G-N, Rs), x_fresh(i, P),
        H1 = [leaf(keyword, unsigned, L), leaf(keyword, long, L), leaf(name, P, L), leaf(mark, '=', L), leaf(number, 0, L), leaf(mark, ';', L), leaf(name, P, L), leaf(mark, '<', L),
              leaf(keyword, sizeof, L), leaf(K, G, L), leaf(mark, '/', L), leaf(keyword, sizeof, L), leaf(mark, '*', L), leaf(K, G, L), leaf(mark, ';', L), leaf(mark, '++', L), leaf(name, P, L)],
        ( N > 2, last(D, leaf(_, X, _)) -> N1 is N - 1, nb_setval('$x_rows', [X-N1|Rs]) ; true ),
        append(D, [leaf(mark, '=', L), leaf(K, G, L), g(leaf(mark, '[', L), [leaf(name, P, L)], leaf(mark, ']', L)), leaf(mark, ';', L)|S0], B))]).

%% the names that each declaration of the program has as a pointer
code(find_pointers/1, [
    (x_find_pointers(Ns) :- findall(N-Y, x_star_of(Ns, N, Y), NYs0), sort(NYs0, NYs), findall(N, ( member(N-yes, NYs), \+ memberchk(N-no, NYs) ), Ps), nb_setval('$x_pointers', Ps)),
    (x_star_of(Ns, N, Y) :- x_units(Ns, Us), member(U, Us), ( U = [T|_], x_type_start(T, U) ; U = [_|_], \+ member(leaf(_, ';', _), U) ), append(_, [leaf(_, W, _), leaf(name, N, _), X|_], U), ( X = g(leaf(_, O, _), _, _), O \== '(' ; X = leaf(_, E, _), memberchk(E, [';', '=', ',', ':', ')']) ), ( W == '*' -> Y = yes ; x_typed(leaf(keyword, W, 0)), W \== ',' -> Y = no )),
    (x_star_of(Ns, N, Y) :- member(g(O, Is, C), Ns), ( O = leaf(_, '(', _) -> append(Is, [C], Js) ; Js = Is ), x_star_of(Js, N, Y))]).
code(a_pointer/1, [
    (x_a_pointer(X) :- nb_getval('$x_pointers', Ps), memberchk(X, Ps))]).
%% the names that stand after `::', `.' or `->' somewhere
code(find_members/1, [
    (x_find_members(Ns) :- findall(N, x_member_of(Ns, N), Ms0), sort(Ms0, Ms), nb_setval('$x_members', Ms)),
    (x_member_of(Ns, N) :- append(_, [leaf(_, D, _), leaf(name, N, _)|_], Ns), memberchk(D, ['::', '.', '->'])),
    (x_member_of(Ns, N) :- member(g(_, Is, _), Ns), x_member_of(Is, N))]).
code(a_member/1, [
    (x_a_member(X) :- nb_getval('$x_members', Ms), memberchk(X, Ms))]).

%% a name that no program has: one with `__' in it is the implementation's ([lex.name]/3)
code(fresh/2, [
    (x_fresh(N, M) :- ( nb_current('$x_fresh', I0) -> true ; I0 = 0 ), I is I0 + 1, nb_setval('$x_fresh', I), atomic_list_concat([N, I], '__', M1), ( nb_current('$x_taken', Ws), memberchk(M1, Ws) -> x_fresh(N, M) ; M = M1 ))]).
%% ... that stands for the program's N: whoever is told of it is told of N (written/2, shown/2)
code(other/2, [
    (x_other(N, M) :- x_fresh(N, M), ( nb_current('$x_made', L) -> true ; L = [] ), ( memberchk(N-N0, L) -> N1 = N0 ; N1 = N ), nb_setval('$x_made', [M-N1|L]))]).
%% ... the same one at each place that asks for it
code(one_name/2, [
    (x_one_name(N, M) :- atomic_list_concat([N, 0], '__', M))]).

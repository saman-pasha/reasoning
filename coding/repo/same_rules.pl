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
%% first(Name): the rule may act on a program that the compiler takes. Where its reading is deceived, what it writes is refused,
%% and the program is built as it stands: the new name that it gives is found nowhere else. A rule that takes a path away, or
%% trusts a name to be an enumerator's or a namespace's, would change what the program means there, with no word, so it acts
%% after a refusal alone.
first(apart).
%% kept(Test): no rule is made without it. It asks nothing of the program but whether this file's code can read it: programs
%% that a rule changes rightly without it say nothing of the next one.
kept(clear/1).
kept(alone_in_file/0).

%% ---- the rules ---------------------------------------------------------------------

same(typedef, [cpp], scope([body, file, space], Out, Us, [[typedef, o(K), n(T), n(T), ';']|Us]),
     [typedef, o(K, [struct, union, class, enum]), bg(B), n(T), ';'], [o(K), n(T), bg(B), ';'], [no_name_in(B, T), \+ [a_rival(T)], \+ [keyed(T)], \+ [two_types(T)], \+ [said_twice(T)], \+ [static_member(B)], \+ [inner_types(B)], \+ [one_of_bases(T)], \+ [member_path(T)], \+ [in_derived(T)], clear(T), \+ [memberchk(vague(yes), Out)]],
     'a typedef of an unnamed type is the type by that name ([dcl.typedef]/4), and stays a name of the scope: what may not have it beside a typedef may not now').
same(typedef, [cpp], scope([class], Out, Us, Us),
     [typedef, o(K, [struct, union, class, enum]), bg(B), n(T), ';'], [o(K), n(T), bg(B), ';'], [no_name_in(B, T), \+ [a_rival(T)], \+ [keyed(T)], \+ [two_types(T)], \+ [said_twice(T)], \+ [static_member(B)], \+ [inner_types(B)], \+ [one_of_bases(T)], \+ [member_path(T)], \+ [in_derived(T)], clear(T), \+ [memberchk(vague(yes), Out)]],
     '... in a class, where some compilers do not take that name twice').
same(typedef, [cpp], scope([body, file, space], Out, Us, [[typedef, o(K), n(T), n(T), ',', r(R)]|Us]),
     [typedef, o(K, [struct, union, class, enum]), bg(B), n(T), ',', r(R)], [o(K), n(T), bg(B), ';'], [no_name_in(B, T), \+ [a_rival(T)], \+ [keyed(T)], \+ [two_types(T)], \+ [said_twice(T)], \+ [static_member(B)], \+ [inner_types(B)], \+ [one_of_bases(T)], \+ [member_path(T)], \+ [in_derived(T)], clear(T), \+ [function_among(R)], \+ [memberchk(vague(yes), Out)]],
     '... and the names after it are typedefs of the named type').
same(typedef, [cpp], scope([class], Out, Us, [[typedef, o(K), n(T), r(R)]|Us]),
     [typedef, o(K, [struct, union, class, enum]), bg(B), n(T), ',', r(R)], [o(K), n(T), bg(B), ';'], [no_name_in(B, T), \+ [a_rival(T)], \+ [keyed(T)], \+ [two_types(T)], \+ [said_twice(T)], \+ [static_member(B)], \+ [inner_types(B)], \+ [one_of_bases(T)], \+ [member_path(T)], \+ [in_derived(T)], clear(T), \+ [function_among(R)], \+ [memberchk(vague(yes), Out)]],
     '... in a class, where some compilers do not take that name twice').
same(typedef, [cpp], scope([body, file, space], Out, Us, [[typedef, o(K), n(T), n(T), ';']|Us]),
     [typedef, o(K, [struct, union, class]), n(T), bg(B), n(T), ';'], [o(K), n(T), bg(B), ';'], [functions(B), \+ [two_types(T)], \+ [memberchk(vague(yes), Out)], clear(T)],
     '... and a named class has its name without one').
same(typedef, [cpp], scope([class], Out, Us, Us),
     [typedef, o(K, [struct, union, class]), n(T), bg(B), n(T), ';'], [o(K), n(T), bg(B), ';'], [functions(B), \+ [two_types(T)], \+ [memberchk(vague(yes), Out)], clear(T)],
     '... in a class, where some compilers do not take that name twice').
same(typedef, [cpp], scope([body, file, space, class], Out, Us, [[typedef, o(K), n(T), n(N), r(R)]|Us]),
     [typedef, o(K, [struct, union, class]), n(T), bg(B), n(N), r(R)], [o(K), n(T), bg(B), ';'], [functions(B), N \== T, \+ [two_types(T)], \+ [function_among([N|R])], \+ [memberchk(vague(yes), Out)], clear(T)],
     '... or is defined before its typedef').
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
     [s(P), o(K, [struct, union, class]), bg(B), x(X), r(R)], [s(P), o(K), f(T, t), bg(B), x(X), r(R)], [objects(X, R), no_typedef(P), \+ [static_member(B)], \+ [torn(B)], \+ [thrown(B)], \+ [told(type)], \+ [memberchk(vague(yes), Out)], \+ [memberchk(anonymous(yes), Out)]],
     'an unnamed type of an object may have a name where no other file sees it: in a function, in an unnamed class').
same(hoist, [c], inner([[o(K), n(N), bg(B), ';']]),
     [o(K, [enum, struct, union]), n(N), bg(B), r(R)], [o(K), n(N), r(R)], [],
     'a type defined inside an expression is defined before it (C 6.2.1/7: its scope begins there); C++ has no such expression').
same(hoist, [c], inner([[o(K), n(N), bg(B), ';']]),
     [o(K, [enum, struct, union]), bg(B), r(R)], [o(K), f(N, h), r(R)], [],
     '... with a name, where it has none').
same(apart, [c, cpp], scope([body], Out, Us, Us1),
     [r(U)], [r(U1)],
     [declares(U, Ds), member(N, Ds), either([own_path([U], N), path_in([U], N), path_in([U|Us], N), hides([U|Us], N, Out)]), own_thing(U, N, K), \+ [lost_path(N)], once_here(Us, N, Out), \+ [names_outer(U, N)], \+ [two_kinds(U, Us, N)], either_type(U, Us, N, K), \+ [shared(U, Out)], \+ [shared_type(K, Out)], \+ [told(K)], alone(U, Us, K, N), clear(N), other(N, M), renamed(U, [], K, N, M, U1), renamed_units(Us, K, N, M, Us1)],
     'a local that hides a name may have any other name ([basic.scope.block])').
same(apart, [c, cpp], scope([body], Out, Us, Us),
     [for, pg(H), r(S)], [for, pg(H1), r(S1)],
     [for_names(H, Ds), member(N, Ds), \+ [a_template_name(N)], \+ [outer_in_head(H, N)], \+ [lost_path(N)], either([own_path([[H]], N), path_in([[H]], N), path_in([[H|S]], N), hides([[H|S]], N, Out)]), alone([], [[H|S]], object, N), clear(N), other(N, M), renamed([H], [], object, N, M, [H1]), renamed(S, [], object, N, M, S1)],
     '... a for''s own name too').
same(apart, [c, cpp], scope([file, space, class], Out, Us, Us),
     [s(A), pg(P), b([r(B)])], [s(A), pg(P1), b([r(B1)])],
     [\+ [initializers(A)], \+ [gives_function(A)], parameters(P, Ds), member(N, Ds), \+ [a_template_name(N)], \+ [many([P], N)], \+ [named_before(A, N)], \+ [lost_path(N)], either([own_path([[P]], N), path_in([[P]], N), path_in([[P|B]], N), hides([[P|B]], N, Out)]), alone([], [[P], B], object, N), clear(N), other(N, M), renamed([P], [], object, N, M, [P1]), renamed(B, [], object, N, M, B1)],
     '... and a parameter').
same(enum_apart, [c, cpp], scope([body], Out, Us, Us1),
     [r(U)], [r(U1)],
     [enum_names(U, Ds), member(N, Ds), own_thing(U, N, K), K \== object, \+ [told(K)], \+ [lost_path(N)], again([U|Us], N, Out), \+ [memberchk(vague(yes), Out)], once_here(Us, N, Out), \+ [names_outer(U, N)], \+ [two_kinds(U, Us, N)], either_type(U, Us, N, K), alone(U, Us, K, N), clear(N), other(N, M), renamed(U, [], K, N, M, U1), renamed_units(Us, K, N, M, Us1)],
     'a block''s enumeration is one of its own: its name and its enumerators'' may be any others ([dcl.enum]/11, C 6.2.1)').
same(object, [cpp], scope([body], _, Us, Us1),
     [s(A), union, b([r(B)]), ';'], [s(A), union, b([r(B1)]), n(O), ';'], [\+ [has(A, const)], fresh(u, O), named_members(B, [O], B1, Ms), Ms = [_|_], \+ [captured(A, Us, Ms)], reach_units(Us, Ms, Us1)],
     'an unnamed union declares an object, whose members its names are ([class.union.anon]/1)').
same(object, [cpp], scope([file], _, Us, Us1),
     [s(A), union, b([r(B)]), ';'], [s(A), union, b([r(B1)]), n(O), ';'], [has(A, static), \+ [has(A, const)], fresh(u, O), named_members(B, [O], B1, Ms), Ms = [_|_], reach_units(Us, Ms, Us2), reach_root_units(Us2, Ms, Us1)],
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
same(defined, [cpp], scope([body, file, space], Out, Us, [[s(P), o(K), n(T), x(X), r(R)]|Us]),
     [s(P), o(K, [struct, union, class]), n(T), bg(B), x(X), r(R)], [o(K), n(T), bg(B), ';'], [objects(X, R), no_typedef(P), only_specifiers(P), \+ [shares_name(P, B)], \+ [opened_by_file(Out)], \+ [has_body(P)], \+ [mentions(P, T)], \+ [two_types(T)], \+ [function_among([X|R])], \+ [memberchk(vague(yes), Out)], \+ [barred(B, Out)], \+ [torn(B)], clear(T), either([complete(B), true])],
     'a class defined in the declaration of its objects may be defined before it, and is named after its key there, whatever else has its name ([class.pre]/1, [dcl.type.elab])').
same(function, [cpp], scope([body, file, space, class], _, Us, Us),
     [s(P), o(K, [struct, class]), n(T), b([r(B)]), r(R)], [s(P), o(K), n(T), b([static, void, n(F), p([]), ';', r(B)]), r(R)], [no_arrow(P), \+ [functions(g(none, B, none))], inner_functions(g(none, B, none)), \+ [torn(g(none, B, none))], fresh(f, F)],
     'a class may declare one static member function more, which nobody calls ([class.static.mfct])').
same(function, [cpp], scope([body, file, space, class, unnamed], _, Us, Us),
     [s(P), o(K, [struct, class]), b([r(B)]), x(X), r(R)], [s(P), o(K), b([static, void, n(F), p([]), ';', r(B)]), x(X), r(R)], [named_after(X, R), no_typedef(P), \+ [functions(g(none, B, none))], inner_functions(g(none, B, none)), \+ [torn(g(none, B, none))], fresh(f, F)],
     '... an unnamed one too').
same(key, [cpp], scope([body], Out, Us, Us1),
     [r(U)], [r(U)], [enum_tag(U, N), small_enum(U), \+ [twice_enumerator(U)], once_here(Us, N, Out), \+ [a_thing(N)], \+ [an_enumerator(N)], \+ [in_symbols(Us, Out)], alone(U, Us, type, N), \+ [new_inside(Us, type, N)], alone_in_file, own_enum(U, Us, N), keyed(Us, N, Us1)],
     'an enumeration''s name and that name after `enum'' are the same type ([dcl.type.elab])').
same(range, [cpp], scope([body], _, Us, Us),
     [r(U)], [r(U1)], [loop_of_rows(U, U1)],
     'a loop over the rows of an array is one over their numbers, and a row has its type ([stmt.ranged]/1)').

same(tag_apart, [c], scope([body, file], Out, Us, Us1),
     [r(U)], [r(U1)], [\+ [told(type)], defines(U, T), a_thing(T), \+ [is_own(T, Out)], clear(T), other(T, M), retag(U, Us, T, M, [U1|Us1])],
     'a type may have any other name than an object beside it (C 6.2.3)').
same(tag_apart, [cpp], scope([body], Out, Us, Us1),
     [r(U)], [r(U1)], [\+ [memberchk(vague(yes), Out)], \+ [told(type)], defines(U, T), a_thing(T), \+ [is_own(T, Out)], \+ [lost_path(T)], \+ [member_path(T)], clear(T), other(T, M), retag(U, Us, T, M, [U1|Us1])],
     '... in C++ in a function, where no symbol has it ([basic.scope.hiding]/2)').
same(alias, [cpp], scope([file], _, Us, Us1),
     [namespace, n(N), b([r(Is)])], [namespace, n(N), b([r(Is)])], [has_name(Is, N), clear(N), other(N, M), aliased(Us, N, M, Us1)],
     'a namespace that has a member of its own name may be called by another name, an alias''s ([namespace.alias])').
same(using, [cpp], scope([body], Out, Us, [[r(U1)]|Us1]),
     [r(U)], [using, n(N), '::', n(M), ';'], [path_of_space(U, N, M), \+ [lost_path(M)], either([mode(K, addressed), mode(K, asked), mode(K, any)]), fits(K, U, [N, '::', M]), \+ [is_own(M, Out)], \+ [is_around(M, Out)], \+ [memberchk(based(yes), Out)], \+ [memberchk(opened(yes), Out)], \+ [includes(Out)], only_by_path([U|Us], K, [N, '::', M], M), clear(N), clear(M), off_paths([U|Us], K, N, M, [U1|Us1])],
     'a using-declaration brings a namespace''s name into a block ([namespace.udecl])').
same(using, [cpp], scope([body], Out, Us, [[r(U1)]|Us1]),
     [r(U)], [using, '::', n(M), ';'], [path_of_file(U, M), \+ [lost_path(M)], either([mode(K, addressed), mode(K, asked), mode(K, any)]), fits(K, U, ['::', M]), \+ [is_own(M, Out)], \+ [is_around(M, Out)], \+ [memberchk(based(yes), Out)], \+ [memberchk(opened(yes), Out)], \+ [includes(Out)], only_by_path([U|Us], K, ['::', M], M), clear(M), off_files([U|Us], K, M, [U1|Us1])],
     '... and one of the file''s own').
same(bare, [cpp], scope([body], Out, Us, Us),
     [r(U)], [r(U1)], [path_of_file(U, M), only_there(M, Out), \+ [lost_path(M)], either([mode(K, addressed), mode(K, asked), mode(K, any)]), fits(K, U, ['::', M]), \+ [memberchk(opened(yes), Out)], alone_in_file, \+ [tied(U, ['::', M])], \+ [in_derived([U], M)], clear(M), off_files([U], K, M, [U1])],
     '`::'' and a name that nothing else in the program has is that name ([basic.lookup.unqual])').
same(ref_init, [cpp], scope([body, file, space], _, Us, Us1),
     [s(A), '&', n(R), p([e(E)]), ';'], [s(A), '&', n(R), '=', s(E), ';'], [plain_type(A), same_type(A, E), checked(A, E, Us, Us1)],
     'a reference to an object of its own type is initialized in ( ) as with = ([dcl.init.ref]/5.1)').
same(ref_init, [cpp], scope([body, file, space], _, Us, Us1),
     [s(A), '&', n(R), b([e(E)]), ';'], [s(A), '&', n(R), '=', s(E), ';'], [plain_type(A), same_type(A, E), checked(A, E, Us, Us1)],
     '... and in { } ([dcl.init.list]/3.9): of another type an object would be made there').
same(value, [cpp], scope([body], Out, Us, [[s(A), '&', n(R), '=', n(T), ';']|Us]),
     [s(A), '&', n(R), '=', x(E), ';'], [s(A), n(T), '=', x(E), ';'], [has(A, const), \+ [has(A, volatile)], plain_type(A), \+ [renamed_type(A)], a_value(E, Out), \+ [shared(A, Out)], \+ [angled(A, Us, R)], \+ [asked_constant(Us, R)], beside(R, T)],
     'a reference to const bound to a value is one to an object that has the value and lives as long ([dcl.init.ref]/5, [class.temporary]/6)').
same(value, [cpp], scope([body], Out, Us, [[s(A), '&&', n(R), '=', static_cast, '<', decltype, p([n(T)]), '&&', '>', p([n(T)]), ';']|Us]),
     [s(A), '&&', n(R), '=', x(E), ';'], [s(A), n(T), '=', x(E), ';'], [\+ [has(A, volatile)], \+ [has(A, static)], plain_type(A), \+ [renamed_type(A)], a_value(E, Out), \+ [shared(A, Out)], \+ [angled(A, Us, R)], \+ [asked_constant(Us, R)], beside(R, T)],
     '... so is one with `&&\'').

%% ---- the pass --------------------------------------------------------------------------

%% A program that the compiler takes is not touched but by the rules that act first, which are those of a wrong answer that
%% nobody is told of. All the others act when it has been refused: the same command runs again with the variable that
%% this asks for in its environment (door/1). None acts in a command that has no way back to the program as it stands
code(pass/2, [
    (x_pass(Ts0, Ts) :- ( getenv('X_OFF', _) -> Ts = Ts0 ; \+ x_way_back -> Ts = Ts0, x_keep_none(Ts0) ; getenv('X_ALL', A) -> x_asked(A, Ts0, Ts) ; nb_setval('$x_words', Ts0), x_surely(first, Ts0, Ts) ))]).
%% None acts here, and what the compiler makes of the words is another thing than what a rule would have made of them: the
%% compiler is told to keep none of it, where it can be told (aside/1), or the next command would be given it
code(keep_none/1, [
    (x_keep_none(Ts0) :- ( x_aside(_), x_surely(first, Ts0, Ts1), Ts1 \== Ts0 -> forall(( x_aside(S), atomic_list_concat([V, W], '=', S) ), setenv(V, W)) ; true ), nb_setval('$x_did', no), nb_setval('$x_made', []), nb_setval('$x_new', []))]).
%% ... the door has been passed; or whoever judges the rules asks for them in a command of many files
code(way_back/0, [
    (x_way_back :- ( nb_current('$x_way', open) ; getenv('X_FREE', _) ), !)]).
%% ... by a change of a kind that has been right (likes/3); after a refusal those of the first run are left where the whole is
%% not
code(surely/3, [
    (x_surely(M, Ts0, Ts) :- x_liked(M, Ts0, Ts1, Fs), Ts1 \== Ts0, \+ x_left(M, Ts1), ( x_seen(M, any) -> true ; \+ ( member(F, Fs), \+ x_seen(M, F) ), \+ ( x_unlike(M, Cs), \+ ( member(C, Cs), \+ memberchk(C, Fs) ) ) ), !, Ts = Ts1, nb_setval('$x_did', yes)),
    (x_surely(all, Ts0, Ts) :- !, x_surely(first, Ts0, Ts)),
    (x_surely(_, Ts, Ts) :- nb_setval('$x_did', no), nb_setval('$x_made', []), nb_setval('$x_new', []))]).
%% A program that was refused is built after a rule's change. Where a form is still in it that a rule is for which acts first,
%% so one that this compiler builds wrong with no word, that rule had no place there: the program stays refused. It is `T N =
%% ...::N': a name whose own first value a path of that name gives
code(left/2, [
    (x_left(all, Ts) :- x_rule(first, R), sub_atom(R, 0, _, _, apart), x_tree(Ts, Ns), x_list_in(Ns, L), x_own_value(L), !)]).
code(own_value/1, [
    (x_own_value(L) :- append(P, [leaf(name, N, _), X|R], L), ( X = leaf(_, '=', _), \+ R = [leaf(_, '=', _)|_] -> x_element(R, E, _) ; X = g(leaf(_, B, _), E, _), memberchk(B, ['(', '{']) ), x_path_of(E, N), last(P, Q), x_typed(Q), !)]).
%% kinds that were together where a change was wrong, and in no program that it has made right (mend.pl puts them here)
code(unlike/2, [
    (x_unlike(_, _) :- fail)]).
code(liked/4, [
    (x_liked(M, Ts0, Ts, Fs) :- x_by(M, Ts0, Ts), ( Ts == Ts0 -> Fs = [] ; catch(x_likes(Ts0, Ts, Fs), error(_, _), fail) -> true ; Fs = [far] ))]).
code(by/3, [
    (x_by(M, Ts0, Ts) :- ( catch(x_rewritten(M, Ts0, Ts1), error(_, _), fail) -> Ts = Ts1 ; Ts = Ts0 )),
    (x_rewritten(M, Ts0, Ts) :- x_wanted(M, Ts0), \+ x_spelled(Ts0), \+ x_old(Ts0), nb_setval('$x_mode', M), x_taken(Ts0), x_rounds(3, Ts0, Ts))]).
%% the rules that act now
code(rule/1, [
    (x_rule(N) :- nb_getval('$x_mode', M), x_rule(M, N))]).
%% the program's own names in the form of those made here, and the file's mark in these: two files that are linked have none in
%% common, as a compiler may put a local type's name into a symbol
code(taken/1, [
    (x_taken(Ts) :- findall(W, ( member(leaf(_, W, _), Ts), atom(W), once(sub_atom(W, _, _, _, '__')) ), Ws0), sort(Ws0, Ws), nb_setval('$x_taken', Ws), nb_setval('$x_fresh', 0), nb_setval('$x_made', []), nb_setval('$x_new', []), nb_setval('$x_beside', []), x_mark(Ts, 7, H), nb_setval('$x_mark', H))]).
code(mark/3, [
    x_mark([], H, H),
    (x_mark([leaf(_, W, _)|Ts], H0, H) :- ( atom(W), atom_codes(W, Cs), Cs = [C|_], ( C >= 0'a, C =< 0'z ; C >= 0'A, C =< 0'Z ; C =:= 0'_ ; C >= 0'0, C =< 0'9 ) -> x_mark_codes(Cs, H0, H1) ; number(W) -> atom_codes(W, Cs), x_mark_codes(Cs, H0, H1) ; H1 = H0 ), x_mark(Ts, H1, H)),
    (x_mark_codes([C|Cs], H0, H) :- !, H1 is (H0 * 31 + C) mod 999983, x_mark_codes(Cs, H1, H)),
    x_mark_codes([], H, H)]).
%% a rule may have its place only after another: again while something changes, three times at most
code(rounds/3, [
    (x_rounds(K, Ts0, Ts) :- x_tree(Ts0, Ns0), x_before(Ns0), x_walk(Ns0, file, [], Ns), x_flat(Ns, Ts1), ( ( Ts1 == Ts0 ; K =< 1 ) -> Ts = Ts1 ; K1 is K - 1, x_rounds(K1, Ts1, Ts) ))]).
%% a program that asks how a type or a function is spelled, or where a word stands in its line, keeps every name
code(spelled/1, [
    (x_spelled(Ts) :- member(leaf(_, W, _), Ts), memberchk(W, [typeid, '__PRETTY_FUNCTION__', '__FUNCSIG__', '__builtin_FUNCTION', '__builtin_COLUMN', '__builtin_dump_struct', source_location, '__cxa_current_exception_type']), !),
    (x_spelled(Ts) :- append(_, [leaf(_, D, _), leaf(_, name, _), leaf(_, '(', _), leaf(_, ')', _)|_], Ts), memberchk(D, ['.', '->']), !)]).
%% C: a word that is a name there and a key in C++, whose reading this is; and a function defined with its parameters' names
%% alone, their types behind the list (C17 6.9.1)
code(old/1, [
    (x_old(Ts) :- \+ x_cpp, ( member(leaf(_, W, _), Ts), memberchk(W, [try, catch, class, typename, template, new, delete, throw, namespace, using, operator, this, private, public, protected, virtual, friend, explicit, mutable]) ; append(_, [leaf(_, ')', _), leaf(K, W, _)|R], Ts), ( K == kind(name), R = [leaf(name, _, _)|_] ; memberchk(W, [int, char, long, short, unsigned, signed, float, double, struct, union, enum, register]) ), append(H, [leaf(_, E, _), leaf(_, '{', _)|_], R), E == ';', \+ member(leaf(_, '{', _), H), \+ member(leaf(_, '(', _), H) ), !)]).
pass_first(find_types, [a_type/1]).
pass_first(find_templated, [compared/1]).
pass_first(find_program, [places_of/2, member_path/1, renamed_type/1]).
pass_first(find_function_types, [not_begun/3, mixed_name/5]).
pass_first(find_objects, [an_object/1, may_declare/2, no_type/1, sure_object/1, compared/1]).
pass_first(twice, [again/3, find_rows/1, said_twice/1]).
pass_first(paths, [path_in/2, mixed_at/7]).
pass_first(find_rows, [loop_of_rows/2]).
pass_first(find_pointers, [a_pointer/1]).
pass_first(find_members, [a_member/1]).
pass_first(find_used, [closed/2]).
pass_first(find_spaces, [path_of_space/3, mixed_at/7]).
pass_first(find_inner, [inner/1, inner_elsewhere/1]).
pass_first(find_inlined, [inlined/1]).
pass_first(find_lines, [includes/1, alone_in_file/0]).
pass_first(find_told, [told/1]).
pass_first(find_throws, [thrown/1, told/1]).
pass_first(find_functions, [no_function/1, sure_object/1]).
pass_first(find_typed, [same_type/2]).
pass_first(find_enumerators, [a_value/2]).
pass_first(find_parameters, [a_thing/1]).
pass_first(find_things, [two_kinds/3, a_thing/1]).
pass_first(find_template_names, [a_template_name/1]).
pass_first(find_based, [by_path/1]).
pass_first(find_places, [same_type/2]).
pass_first(find_declared, [complete/1]).
pass_first(find_all_enumerators, [an_enumerator/1]).
pass_first(find_lost_paths, [lost_path/1]).
pass_first(find_generic, [in_symbols/2, angled/3]).
pass_first(find_keyed, [keyed/1]).
pass_first(find_derived, [in_derived/1, in_derived/2, one_of_bases/1]).
pass_first(find_two_types, [two_types/1, same_type/2]).
code(wanted/2, [
    (x_wanted(M, Ts) :- \+ ( x_always(M, W0), \+ memberchk(leaf(_, W0, _), Ts) ), \+ \+ x_key(M, _), member(leaf(_, W, _), Ts), x_key(M, W), !)]).
%% the words that every program has which the rules have made right (mend.pl puts them here)
code(always/2, [
    (x_always(_, _) :- fail)]).

code(tree/2, [
    (x_tree(Ts, Ns) :- nb_setval('$x_as_keys', []), x_nodes(Ts, end(file), Ns, _, _))]).
%% One reader of the language has a word for a key of it, and another for a name. In the tree each of these is a key; written
%% again it is what it was
code(as_key/2, [
    (x_as_key(leaf(name, W, L), leaf(keyword, W, L)) :- x_key(W), !, nb_getval('$x_as_keys', Ks), ( memberchk(W, Ks) -> true ; nb_setval('$x_as_keys', [W|Ks]) )),
    x_as_key(T, T)]).
code(as_read/2, [
    (x_as_read(leaf(_, W, L), leaf(name, W, L)) :- nb_getval('$x_as_keys', Ks), memberchk(W, Ks), !),
    x_as_read(T, T)]).
code(key/1, [
    (x_key(W) :- memberchk(W, [alignas, alignof, asm, auto, bool, break, case, catch, char, char8_t, char16_t, char32_t, class, concept, const, consteval, constexpr, constinit, const_cast, continue, co_await, co_return, co_yield, decltype, default, delete, do, double, dynamic_cast, else, enum, explicit, export, extern, false, float, for, friend, goto, if, inline, int, long, mutable, namespace, new, noexcept, nullptr, operator, private, protected, public, register, reinterpret_cast, requires, return, short, signed, sizeof, static, static_assert, static_cast, struct, switch, template, this, thread_local, throw, true, try, typedef, typeid, typename, union, unsigned, using, virtual, void, volatile, wchar_t, while, final, override, import, module,
        '__attribute__', '__attribute', '__declspec', '__asm__', '__asm', '__extension__', '__typeof__', '__typeof', typeof, '__alignof__', '__alignof', '_Alignas', '_Alignof', '_Atomic', '_Bool', '_Complex', '_Generic', '_Imaginary', '_Noreturn', '_Static_assert', '_Thread_local', '__thread', '__inline', '__inline__', '__forceinline', '__restrict', '__restrict__', restrict, '__const', '__const__', '__volatile__', '__volatile', '__signed__', '__signed', '__int128', '__real__', '__imag__', '__label__', '__auto_type', '_BitInt', '__float128', '_Float16', '__underlying_type']), !)]).
code(nodes/5, [
    x_nodes([], _, [], none, []),
    (x_nodes([leaf(K, W, L)|Ts], C, Ns, E, R) :-
        (   W == C -> Ns = [], E = leaf(K, W, L), R = Ts
        ;   x_bracket(W, C1) -> x_nodes(Ts, C1, Is, E1, R1), Ns = [g(leaf(K, W, L), Is, E1)|Ns1], x_nodes(R1, C, Ns1, E, R)
        ;   x_as_key(leaf(K, W, L), T), Ns = [T|Ns1], x_nodes(Ts, C, Ns1, E, R) ))]).
code(bracket/2, [
    x_bracket('(', ')'), x_bracket('{', '}'), x_bracket('[', ']')]).
code(flat/2, [
    x_flat([], []),
    (x_flat([g(O, Is, C)|Ns], [O|Ts]) :- !, x_flat(Is, T1), x_flat(Ns, T2), ( C == none -> append(T1, T2, Ts) ; append(T1, [C|T2], Ts) )),
    (x_flat([T|Ns], [T1|Ts]) :- x_as_read(T, T1), x_flat(Ns, Ts))]).

%% each list of nodes, from the outside in: its units by the rules of a scope, its places by the others
code(walk/4, [
    (x_walk(Ns0, Kind, Out, Ns) :-
        (   Kind == group -> Ns1 = Ns0, Out1 = Out
        ;   x_units(Ns0, Us0), x_unit_rules(Us0, Kind, Out, Us), append(Us, Ns1), findall(N, ( member(U, Us), ( x_declared_in(U, N) ; member(leaf(_, enum, _), U), x_declared(U, N0), N = sees(N0) ; x_unled(U, [leaf(_, using, _), leaf(_, W, _)|_]), memberchk(W, [namespace, enum]), N = opened(yes) ) ), Ds), append(Ds, Out, Out2), ( Kind == class -> Out1 = [vague(yes)|Out2] ; Kind == file -> Out1 = [mark(file)|Out2] ; Out1 = Out2 ) ),
        x_tails(Ns1, Ns2), x_inside(Ns2, [], Kind, Out1, Ns))]).
code(inside/5, [
    x_inside([], _, _, _, []),
    (x_inside([g(O, Is, C)|Ns], P0, W, Out, [g(O, Js, C)|Ms]) :- !,
        %% a row of a table is one of values, whatever stands before the rows
        (   ( O \= leaf(_, '{', _) ; W == group, ( P0 == [] ; P0 = [leaf(_, ',', _)|_] ), x_no_statement(Is) ) -> K = group, Out1 = Out
        ;   x_head_part(P0, P), ( W == group, P == [], x_no_statement(Is) -> K = group ; x_kind(O, P, K) ), ( K == body -> x_own_of(P, Out, Out1) ; memberchk(K, [class, unnamed]), x_has_base(P) -> Out1 = [based(yes)|Out] ; K == unnamed, Ns = [leaf(_, ';', _)|_] -> Out1 = [anonymous(yes)|Out] ; K == space -> Out1 = [spaced(yes)|Out] ; Out1 = Out ) ), x_walk(Is, K, Out1, Js), x_inside(Ns, [g(O, Is, C)|P0], W, Out, Ms)),
    (x_inside([T|Ns], P, W, Out, [T|Ms]) :- ( T = leaf(_, ';', _), Ns = [leaf(_, else, _)|_] -> P1 = [T|P] ; x_nearer(T, P, P1) ), x_inside(Ns, P1, W, Out, Ms))]).
%% values in braces have no `;' among them, as the statements of `({ ... })' do
code(no_statement/1, [
    (x_no_statement(Is) :- \+ member(leaf(_, ';', _), Is))]).
%% own(N): the list itself has an N already, as a parameter or by a unit before (unit_rules). sees(N): an enumerator of a list
%% around. based(yes): inside a class that has a base, whose members the names may be. opened(yes): behind a `using namespace'
%% or a `using enum'. anonymous(yes): in a class with no name and no object, which declares no type. spaced(yes): in a
%% namespace, of which a header may have more. vague(yes): other units may have the function too, and its local types and static
%% objects have one name in all of them ([basic.def.odr]/15); one with an auto parameter is a template, and a lambda outside of
%% every function is one that a compiler may take for such a function
code(own_of/3, [
    (x_own_of(P0, Out, Out1) :- x_head_part(P0, P),
        ( \+ memberchk(vague(yes), Out), ( member(leaf(_, W, _), P), memberchk(W, [inline, '__inline', '__inline__', '__forceinline', constexpr, consteval, template, operator, '~']) ; member(leaf(name, F, _), P), x_inlined(F) ; member(g(leaf(_, '(', _), Ps, _), P), x_list_in(Ps, L), member(leaf(_, auto, _), L) ; \+ memberchk(mark(body), Out), member(g(leaf(_, '[', _), Is9, _), P), \+ Is9 = [g(leaf(_, '[', _), _, _)|_] ) -> Out0 = [vague(yes)|Out] ; Out0 = Out ),
        findall(N, ( member(G, P), x_head_name(G, N) ; member(leaf(_, '<', _), P), !, reverse(P, F1), x_template_name(F1, N) ), Ds), findall(own(N), member(N, Ds), Os), ( x_by_path(P) -> Out3 = [based(yes)|Out0] ; Out3 = Out0 ), append(Ds, Out3, Out2), append(Os, [mark(body)|Out2], Out1))]).
%% a head, the nearest first, whose declarator is a path, `S::f(int)' or `S::~S()': the names of S are found before the file's,
%% and nobody sees them all here where the program does not define an S, or where one of its classes has a base
code(by_path/1, [
    (x_by_path(P) :- append(_, [g(leaf(_, '(', _), _, _), g(leaf(_, '(', _), Is, _)|_], P), member(leaf(_, '::', _), Is), !),
    (x_by_path(P) :- x_path_head(P, X), ( X = leaf(name, N, _), x_a_type(leaf(name, N, 0)) -> nb_getval('$x_based', yes) ; true ))]).
code(path_head/2, [
    (x_path_head(P, X) :- append(_, [g(leaf(_, '(', _), _, _)|R], P), append(H, [leaf(_, '::', _), X|_], R), ( H = [leaf(name, _, _)] ; member(leaf(_, W, _), H), memberchk(W, [operator, '~']) ), !)]).
code(find_based/1, [
    (x_find_based(Ns) :- ( x_list_in(Ns, L), append(P, [leaf(_, K, _)|R], L), memberchk(K, [struct, class]), once(( append(H, [T|_], R), ( T = g(leaf(_, '{', _), _, _) ; T = leaf(_, ';', _) ) )), T = g(_, _, _), member(leaf(_, ':', _), H), \+ last(P, leaf(_, enum, _)) -> Y = yes ; Y = no ), nb_setval('$x_based', Y))]).
%% (the marks of the lists around stand behind the one of this body: they are read up to there, and nothing is copied)
%% ... and a list around has an N, the file's own aside
code(is_around/2, [
    (x_is_around(N, [X|Out]) :- X \== mark(file), ( X == N -> true ; x_is_around(N, Out) ))]).
code(is_own/2, [
    (x_is_own(N, [X|Out]) :- X \== mark(body), ( X == own(N) -> true ; x_is_own(N, Out) ))]).
%% a function of this name is inline by some declaration of it
code(inlined/1, [
    (x_inlined(F) :- nb_getval('$x_inlined', Fs), memberchk(F, Fs))]).
code(find_inlined/1, [
    (x_find_inlined(Ns) :- findall(F, ( x_list_in(Ns, L), x_units(L, Us), member(U, Us), x_declaration(U, T, Ds), member(leaf(_, W, _), T), memberchk(W, [inline, '__inline', '__inline__', constexpr, consteval]), member(d(F, function, _), Ds) ; x_list_in(Ns, L), x_units(L, Us), member(U, Us), append(H, [leaf(name, F, _), g(leaf(_, '(', _), _, _)|_], U), \+ member(leaf(name, _, _), H), member(leaf(_, W, _), H), memberchk(W, [inline, constexpr, consteval]) ), Fs0), sort(Fs0, Fs), nb_setval('$x_inlined', Fs))]).
%% what a group in a body's head names: a function's or a handler's parameters, what an `if' declares, a lambda's own copies
code(head_name/2, [
    (x_head_name(G, N) :- G = g(leaf(_, '(', _), _, _), x_parameters(G, Ds), member(N, Ds)),
    (x_head_name(g(leaf(_, '(', _), Is, _), N) :- x_stars(Is, [_|_], [leaf(name, _, _), G|_]), G = g(leaf(_, '(', _), _, _), x_head_name(G, N)),
    (x_head_name(g(leaf(_, '(', _), Is, _), N) :- x_part_of(Is, E), x_perhaps(E, N)),
    (x_head_name(g(leaf(_, '(', _), Is, _), N) :- x_first_part(Is, I), x_declaration(I, _, Ds), member(d(N, How, _), Ds), How \== path),
    (x_head_name(g(leaf(_, '[', _), Is, _), N) :- append(_, [leaf(name, N, _), leaf(_, '=', _)|_], Is))]).
%% a function that is a try block has its parameters in its handlers too: none declares one of them again
code(named_before/2, [
    (x_named_before(A, N) :- member(G, A), x_head_name(G, N), !)]).
%% `int (* f(int a))(int b) { }': the last list is no list of f's
code(gives_function/1, [
    (x_gives_function(A) :- last(A, T), ( T = g(leaf(_, '(', _), _, _), \+ append(_, [leaf(_, operator, _), T], A) ; T = leaf(_, W, _), ( memberchk(W, [noexcept, requires]) ; x_takes_words(W) ) ), !)]).
%% a constructor's initializers stand between its parameters and its body: `F() : f_(T(twice)) { }' declares no `twice'
code(initializers/1, [
    (x_initializers(A) :- append(_, [g(leaf(_, '(', _), _, _)|R], A), member(leaf(_, ':', _), R), !)]).
%% ... the same of a group with what stands before it, the nearest first, and behind it
code(initializing/2, [
    (x_initializing(P, Ns) :- ( P = [leaf(name, _, _)|_] ; P = [leaf(_, '>', _)|_] ), ( Ns = [g(leaf(_, '{', _), _, _)|_] ; Ns = [leaf(_, ',', _)|_] ), append(_, [leaf(_, ':', _)|R], P), member(g(leaf(_, '(', _), _, _), R), !)]).
%% the nodes of a body's head, the nearest first: back to the body before it, but where an `else', a handler or a value of a
%% constructor's stands between
code(head_part/2, [
    x_head_part([], []),
    (x_head_part([T|P], [T|H]) :- ( P = [g(leaf(_, '{', _), _, _)|P2], \+ ( T = leaf(_, W, _), memberchk(W, [else, catch, ',']) ), \+ x_requires_body(P2) -> H = [] ; x_head_part(P, H) ))]).

%% what a brace opens, by the words before it. A class's key stands before it with a name, attributes and a base clause at
%% most; `struct S s {' is a value, and so is what follows a requires
code(kind/3, [
    (x_kind(leaf(_, O, _), P0, K) :- x_no_attribute(P0, P),
        (   O \== '{' -> K = group
        ;   x_keyed_brace(P, K1) -> K = K1
        ;   append(_, [leaf(_, requires, _)|R], P), x_parameters_end(R) -> K = body
        ;   ( P = [leaf(_, requires, _)|_] ; P = [g(leaf(_, '(', _), _, _), leaf(_, requires, _)|_] ) -> K = group
        ;   P = [g(leaf(_, '(', _), _, _)|_] -> K = body
        ;   ( member(leaf(_, namespace, _), P) ; P = [leaf(K8, _, _), leaf(_, extern, _)|_], \+ memberchk(K8, [kind(name), kind(keyword), kind(mark)]) ) -> K = space
        ;   P = [leaf(_, W, _)|_], memberchk(W, ['=', ',', return]) -> K = group
        ;   x_valued(P) -> K = group
        ;   K = body ))]).
%% a function's parameters end there, so a `requires' behind them is a clause of its head, and what it asks stands before the
%% body
code(parameters_end/1, [
    (x_parameters_end([leaf(_, W, _)|R]) :- memberchk(W, [const, volatile, mutable, noexcept, constexpr, '&', '&&']), !, x_parameters_end(R)),
    (x_parameters_end(R) :- ( R = [g(leaf(_, '(', _), _, _)|_] ; append(_, [leaf(_, '->', _), g(leaf(_, '(', _), _, _)|_], R) ), !)]).
code(keyed_brace/2, [
    (x_keyed_brace(P, K) :- x_class_key(P, 0, H, W, R), !, \+ ( R = [leaf(_, X, _)|_], memberchk(X, ['->', new]) ), reverse(H, F), ( append(F0, [leaf(_, ':', _)|_], F) -> true ; F0 = F ), x_no_angles(F0, F1), reverse(F1, H1), x_plain_head(H1), x_own_words(F1, Ns), ( Ns == [], W \== enum, \+ R = [leaf(_, enum, _)|_], \+ member(leaf(_, typedef, _), R), \+ R = [leaf(_, '=', _)|_] -> K = unnamed ; ( Ns = [_] ; Ns == [] ) -> K = class ; K = group ))]).
%% the key that begins a class's head, with what stands behind it and before it, the nearest first: none between < and > does,
%% as in `struct D : B<struct Q>'
code(class_key/5, [
    (x_class_key([leaf(_, W, _)|R], 0, [], W, R) :- memberchk(W, [struct, class, union, enum]), !),
    (x_class_key([T|P], D, [T|H], W, R) :- ( T = leaf(_, '>', _) -> E is D + 1 ; T = leaf(_, '>>', _) -> E is D + 2 ; T = leaf(_, '<', _), D > 0 -> E is D - 1 ; E = D ), x_class_key(P, E, H, W, R))]).
%% the arguments of a template between < and > are no part of a class's name
code(no_angles/2, [
    x_no_angles([], []),
    (x_no_angles([leaf(_, '<', _)|R], Q) :- x_angle(R, 1, _, R1), !, x_no_angles(R1, Q)),
    (x_no_angles([T|R], [T|Q]) :- x_no_angles(R, Q))]).
%% ... an enumeration's list, and a class's with a base
code(enum_brace/1, [
    (x_enum_brace(P) :- x_class_key(P, 0, H, W, R), !, ( W == enum -> true ; R = [leaf(_, enum, _)|_] ), x_name_part(H, H1), x_plain_head(H1))]).
%% of a head, the nearest first, what stands before its `:'. Any word may stand behind that, with a list in ( ) too
code(name_part/2, [
    (x_name_part(H, H1) :- ( append(B, [leaf(_, ':', _)|H2], H), \+ member(leaf(_, ':', _), H2) -> \+ ( member(T, B), ( T = leaf(_, W, _), memberchk(W, ['=', ';', return]) ; T = g(leaf(_, '{', _), _, _) ) ), H1 = H2 ; H1 = H ))]).
code(has_base/1, [
    (x_has_base(P) :- x_class_key(P, 0, H, W, R), W \== enum, \+ R = [leaf(_, enum, _)|_], member(leaf(_, C, _), H), memberchk(C, [':', '::']), !),
    %% a `<' among the words may be no bracket: a `:' behind any class's key is taken for a base clause's
    (x_has_base(P) :- append(_, [leaf(_, ':', _)|R], P), append(_, [leaf(_, K, _)|R2], R), memberchk(K, [struct, class]), \+ R2 = [leaf(_, enum, _)|_], !)]).
%% attributes, and no list of parameters
code(plain_head/1, [
    x_plain_head([]),
    (x_plain_head([g(leaf(_, B, _), _, _)|H]) :- !, ( B == '(' -> H = [leaf(_, W, _)|H1], x_takes_words(W) ; B == '[', H1 = H ), x_plain_head(H1)),
    (x_plain_head([leaf(_, W, _)|H]) :- \+ memberchk(W, ['=', ';', return]), x_plain_head(H))]).
code(takes_words/1, [
    (x_takes_words(W) :- memberchk(W, [alignas, '_Alignas', decltype, '__attribute__', '__attribute', '__declspec', '__typeof__', '__typeof', typeof, '_Atomic', '_BitInt', '__extension__']))]).
%% the names among them that no `::' follows and that no attribute has
code(own_words/2, [
    (x_own_words(F, Ns) :- findall(N, ( append(_, [leaf(name, N, _)|R], F), \+ R = [leaf(_, '::', _)|_], \+ x_takes_words(N), N \== final ), Ns))]).
%% ... values: after a name, a type or an array's brackets, where no function's `->' stands before
code(valued/1, [
    (x_valued([T|R]) :- ( T = leaf(name, _, _) ; T = leaf(_, W, _), memberchk(W, ['>', int, char, short, long, double, float, unsigned, signed, bool]) ; T = g(leaf(_, '[', _), _, _), R = [leaf(name, _, _)|_] ), \+ member(leaf(_, '->', _), R), !)]).
code(tails/2, [
    x_tails([], []),
    (x_tails(Ns0, Ns) :- x_rule(N), x_tail(N, Ns0, Ns1), Ns1 \== Ns0, !, x_tails(Ns1, Ns)),
    (x_tails([T|Ns0], [T|Ns]) :- x_tails(Ns0, Ns))]).
code(unit_rules/4, [
    x_unit_rules([], _, _, []),
    (x_unit_rules([U|Us], K, Out, Vs) :- ( x_rule(N), x_unit(N, K, Out, U, Us, V, Us1), \+ ( V == [U], Us1 == Us ) -> append(V, Us1, Ws), x_unit_rules(Ws, K, Out, Vs) ; Vs = [U|Vs1], ( K == body -> findall(own(N), ( x_declared(U, N) ; x_perhaps(U, N) ; x_list_in(U, L8), append(_, [leaf(_, K8, _), leaf(name, N, _)|_], L8), memberchk(K8, [struct, union, class]) ), Os), append(Os, Out, Out2) ; findall(own(N), ( append(_, [leaf(_, K9, _), leaf(name, N, _), X9|_], U), memberchk(K9, [struct, union, class, enum]), X9 \= g(leaf(_, '{', _), _, _) ), Os), append(Os, Out, Out2) ), ( x_unled(U, [leaf(_, using, _), leaf(_, W, _)|_]), memberchk(W, [namespace, enum]) -> ( W == enum -> Out1 = [own(enum), opened(yes)|Out2] ; Out1 = [opened(yes)|Out2] ) ; Out1 = Out2 ), x_unit_rules(Us, K, Out1, Vs1) ))]).
%% a rule inside a unit's brackets, those of a body aside, and the head of a statement that is a scope of its own
code(inner_at/4, [
    (x_inner_at(N, U, V, Bs) :- append(P, [g(O, Is, C)|Q], U), O \= leaf(_, '{', _), \+ ( last(P, leaf(_, W, _)), memberchk(W, [for, while, if, switch]) ), ( append(P1, R, Is), x_inner(N, R, R1, Bs), append(P1, R1, Js) ; x_inner_at(N, Is, Js, Bs) ), !, append(P, [g(O, Js, C)|Q], V))]).

%% the line of a list's first word
code(first_line/2, [
    (x_first_line([N|_], L) :- ( N = leaf(_, _, L) ; N = g(leaf(_, _, L), _, _) ), !)]).

%% ---- what the command says -----------------------------------------------------------------------

%% The translator's command over one file goes through here once (mend.pl puts the call before the command's own predicate).
%% A program that is refused, and whose words the rules that did not act would change, is asked for once more, by the same
%% command with them; where that takes it, its answer is the answer. Else the program is told of as it stands: where a rule
%% has acted first, by the same command with none. So a refused program has the messages it had, and any other answer says
%% the program's names, not those made here.
code(door/1, [
    (x_door(P) :- \+ nb_current('$x_in', _), nb_setval('$x_in', yes), current_prolog_flag(os_argv, As), last(As, Q), atom_concat(P, '(', C), sub_atom(Q, _, _, _, C), !, nb_setval('$x_way', open))]).
%% one program among what the command is given; objects and libraries go to the link. It is a file that can be read once more:
%% what comes by a pipe is gone, and the second run would take nothing for a program. Of several nobody could say which one a
%% refusal is about
code(one/1, [
    (x_one(Fs) :- is_list(Fs), findall(F, ( member(F, Fs), \+ ( atom(F), member(E, ['.o', '.a', '.so', '.dylib']), sub_atom(F, _, _, 0, E) ) ), [G]), \+ ( atom(G), ( \+ exists_file(G) ; sub_atom(G, 0, _, _, '/dev/'), \+ sub_atom(G, 0, _, _, '/dev/shm/') ; sub_atom(G, 0, _, _, '/proc/') ) ), nb_setval('$x_file', G))]).
code(command/1, [
    %% what a command says is held back in a file: where there can be none it runs as it always did, and no rule acts
    (x_command(G) :- \+ x_can_hold, !, nb_setval('$x_way', shut), call(G)),
    (x_command(G) :-
        with_output_to(atom(T0), x_held(G, R)), x_written(T0, T1), ( nb_current('$x_did', yes) -> D = yes ; D = no ),
        (   ( getenv('X_ALL', _) ; getenv('X_OFF', _) ; getenv('X_AGAIN', _) ; \+ x_refused(R, T0) ) -> write(T1), x_ended(R)
        ;   x_would(V), x_anew(V, T, S), ( S == 0, \+ x_refused(yes, T) ; x_unlinked(T) ) -> write(T), flush_output, halt(S)
        %% a refusal that names no place of the program may come from what is around it, as a directory that cannot be written: the
        %% changed words are asked about once more as the other runs are, before the program is taken as it stands
        ;   D == yes, \+ x_placed(T0), x_anew('X_AGAIN=1', T, 0), \+ x_refused(yes, T) -> write(T), flush_output, halt(0)
        ;   D == yes, x_anew('X_OFF=1', T, S) -> write(T), flush_output, halt(S)
        ;   write(T1), x_ended(R) ))]).
code(can_hold/0, [
    (x_can_hold :- catch(with_output_to(atom(A), write(x)), _, fail), A == x, !)]).
%% an error with the number of a line before it
code(placed/1, [
    (x_placed(T) :- atomic_list_concat(Ls, '\n', T), member(L, Ls), x_error_said(L), sub_atom(L, B, _, _, 'error: '), sub_atom(L, 0, B, _, H), atomic_list_concat(Ps, ':', H), member(P, Ps), atom_number(P, _), !)]).
code(held/2, [
    (x_held(G, R) :- catch(( G -> R = yes ; R = no ), E, R = threw(E)))]).
%% it said an error, or ended without a word: a command may end well that has said one. A warning that its user made an error is
%% no refusal of the program, and one that has the word in it is none either: what a line is stands at its beginning or behind
%% the place, FILE:LINE: or the command's name. The file's name is no part of what is said
code(refused/2, [
    (x_refused(R, T0) :-
        ( nb_current('$x_file', F), atom(F), F \== '' -> atomic_list_concat(Ps, F, T0), atomic_list_concat(Ps, T) ; T = T0 ),
        atomic_list_concat(Ls, '\n', T), findall(L, ( member(L, Ls), x_error_said(L) ), Es),
        ( Es == [] -> R = threw(_) ; member(E, Es), \+ sub_atom(E, _, _, _, '[-Werror') ), !)]).
code(error_said/1, [
    (x_error_said(L) :- findall(B-W, ( member(W, ['error: ', 'warning: ', 'note: ', 'remark: ']), sub_atom(L, B, _, _, W), x_kind_at(L, B) ), Ks), msort(Ks, [_-'error: '|_]))]).
code(kind_at/2, [
    (x_kind_at(_, 0) :- !),
    (x_kind_at(L, B) :- B1 is B - 1, sub_atom(L, 0, B1, _, H), member(E, [':', fatal]), sub_atom(H, _, _, 0, E), !),
    (x_kind_at(L, B) :- B > 1, B1 is B - 1, sub_atom(L, B1, 1, _, m), sub_atom(L, 0, B1, _, H), char_code(E, 27), sub_atom(H, _, 1, _, E), !)]).
code(ended/1, [
    (x_ended(R) :- ( R = threw(E) -> throw(E) ; R == yes ))]).
%% the rules that did not act change this program: V is what the other run has in its environment. Here that is asked at the
%% cost of a small program; of any other that run asks it itself, with the most that it may cost: some times what the refused
%% run did. The words of the refusal are this process's, and what ends a process that asks for too much would take them along
code(would/1, [
    (x_would(V) :- nb_current('$x_words', Ts0), statistics(inferences, I), catch(call_with_inference_limit(x_changed_by_all(Ts0, _), 10000000, R), _, fail), ( R == inference_limit_exceeded -> Most is max(100000000, 8 * I), atomic_list_concat(['X_ALL', Most], '=', V) ; V = 'X_ALL=1' ), !)]).
code(changed_by_all/2, [
    (x_changed_by_all(Ts0, Ts) :- x_surely(first, Ts0, Ts1), x_surely(all, Ts0, Ts), Ts \== Ts1, !)]).
code(asked/3, [
    (x_asked(A, Ts0, Ts) :- atom_number(A, Most), Most > 1, !, ( catch(call_with_inference_limit(x_changed_by_all(Ts0, Ts), Most, R), _, fail), R \== inference_limit_exceeded -> true ; halt(3) )),
    (x_asked(_, Ts0, Ts) :- x_surely(all, Ts0, Ts))]).
%% a program is taken after the change and its link fails: what the linker says is the answer, as it is for a program that was
%% taken at once
code(unlinked/1, [
    (x_unlinked(T) :- member(W, ['undefined reference to', 'Undefined symbols for architecture', 'undefined symbol: ', 'ld returned ', 'linker command failed', 'multiple definition of', 'duplicate symbol']), sub_atom(T, _, _, _, W), !)]).
%% the same command as another process, with V in its environment: what it says and what it ends with. It is one of this
%% command's group, so what stops this one from a terminal stops it too, and then this one ends
code(anew/3, [
    (x_anew(V, T, S) :-
        \+ getenv('X_OFF', _), current_prolog_flag(os_argv, As0), x_storeless(As0, As), findall(Q, ( member(A, As), x_quoted(A, Q) ), Qs), findall(S1, x_aside(S1), Ss),
        append([V|Ss], Qs, Ws), atomic_list_concat(Ws, ' ', C0), atom_concat(C0, ' 2>&1', C),
        catch(with_output_to(atom(T), shell(C, S)), E, ( E = error(shell(signal(N), _), _) -> K is 128 + N, halt(K) ; fail )))]).
%% ... without the store that this process has open: a store is one process's, and the other would wait for it for ever, as this
%% one waits for the other. What a translator keeps there it can make again
code(storeless/2, [
    x_storeless([], []),
    (x_storeless([E|As], Bs) :- E == '--embed', !, ( As = [D|Cs], \+ memberchk(D, [query, run, step, consult, list]), exists_directory(D) -> x_storeless(Cs, Bs) ; x_storeless(As, Bs) )),
    (x_storeless([A|As], [A|Bs]) :- x_storeless(As, Bs))]).
%% ... and with what the translator asks for in its environment to leave aside what it has kept of the program: that is of the
%% first run's words (mend.pl puts it here where a run has shown that it is so)
code(aside/1, [
    (x_aside(_) :- fail)]).
code(quoted/2, [
    (x_quoted(A, Q) :- atomic_list_concat(Ps, '\'', A), atomic_list_concat(Ps, '\'\\\'\'', A1), atomic_list_concat(['\'', A1, '\''], Q))]).
%% each name made here that stands for one of the program's, where it stands as a whole word; one of a thing that has no name
%% there is told so
code(written/2, [
    (x_written(T0, T) :- ( nb_current('$x_made', L) -> true ; L = [] ), ( nb_current('$x_new', Ms) -> true ; Ms = [] ), findall(M-'(unnamed)', ( member(M, Ms), \+ memberchk(M-_, L) ), L1), append(L, L1, L2), x_written_(L2, T0, T)),
    x_written_([], T, T),
    (x_written_([M-N|L], T0, T) :- atomic_list_concat(Ps, M, T0), ( Ps = [P|Qs], Qs \== [] -> x_put_back(Qs, P, M, N, Rs), atomic_list_concat([P|Rs], T1) ; T1 = T0 ), x_written_(L, T1, T))]).
code(put_back/5, [
    x_put_back([], _, _, _, []),
    (x_put_back([Q|Qs], P, M, N, [W, Q|Rs]) :- ( ( sub_atom(P, _, 1, 0, A), x_word_char(A) ; sub_atom(Q, 0, 1, _, B), x_word_char(B) ) -> W = M ; W = N ), x_put_back(Qs, Q, M, N, Rs))]).
code(word_char/1, [
    (x_word_char(A) :- ( A == '_' ; A @>= a, A @=< z ; A @>= 'A', A @=< 'Z' ; A @>= '0', A @=< '9' ), !)]).
%% N is what the program calls M: where a name goes out by itself, as to a debugger. It may be a part of a longer one
code(shown/2, [
    (x_shown(M, N) :- atom(M), ( nb_current('$x_new', [_|_]) -> true ; nb_current('$x_made', [_|_]) ), sub_atom(M, _, _, _, '__'), ( nb_current('$x_beside', Bs) -> true ; Bs = [] ), ( nb_current('$x_made', L) -> true ; L = [] ), findall(B-V, ( member(B, Bs), memberchk(B-N0, L), atom_concat(N0, '.value', V) ), BVs), x_written_(BVs, M, M1), x_written(M1, N), N \== M, !)]).

%% ---- what a change is like ------------------------------------------------------------------

%% A rule's conditions say where it is wrong, as far as somebody has thought of it. This says where a change has been right:
%% what stands around each word that it touches, and around every other place of the names in it, on the way in from the file.
%% The loop keeps these of the programs that the rules have made right (seen/2, facts that mend.pl writes from its own runs),
%% and a program is changed only where all of its own are among them: a form that nobody has seen stays as it is.
%%   b(H, B), a(H, A)   the word before and behind; H: c a word that is away or another, p one before which others are put,
%%                      k another place of a name that is among those: in the same declaration, or in what stands in no function;
%%                      o one in any other function, where a declaration outside of them is written otherwise
%%   bb(H, A, B)        ... and the one before that, where the first says little
%%   ba(H, B, A)        ... and both, where the one behind hangs on the one before
%%   in(H, S)           a list around it, by what stands before its bracket
%%   w(H, W)            a word of its statement, out to the body it stands in; angled(H) between < and > there
%%   of(H, S)           the declaration whose own word it is, outside of a function
%%   around(S)          a list around a place of the change that says the name itself, by what stands before its bracket
%%   put(W), out(W)     what the change puts in and takes out
%% A name of the change is N, any other what the program has it for: type, space, call, thing, or ? where it does not say
code(likes/3, [
    (x_likes(Ts0, Ts1, Fs) :-
        x_tree(Ts0, Tr0), x_leaves(Tr0, Ws, []), x_tree(Ts1, Tr1), x_leaves(Tr1, Ts, []),
        x_numbered(Ws, 1, Ns0), ( nb_current('$x_made', L) -> true ; L = [] ), x_edits(Ns0, Ts, L, Es), Es \== [],
        %% (a change at more places than that is none that anybody has looked at: liked/4 says `far')
        length(Es, NE), ( NE > 400 -> throw(error(many_places, _)) ; true ),
        findall(N, x_touched(Es, Ns0, L, N), Cs0), sort(Cs0, Cs), nb_setval('$x_touched', Cs), findall(I-H, x_changed(Es, I, H), Hs0), nb_setval('$x_changed', Hs0),
        x_tree(Ns0, Tr), x_find_types(Tr), x_find_objects(Tr), x_find_functions(Tr), x_find_all_spaces(Tr),
        %% the changed places: what their lists are, whose declaration they are in, and the brackets around them
        findall(K-T, ( x_spot(Tr, [], outer, [], 0, S), S = spot(_, _, _, K, _, T), x_how(S, H), H \== k ), KTs), findall(T, member(_-T, KTs), Tops), findall(I, ( x_spot(Tr, [], outer, [], 0, S), x_how(S, H), H \== k, S = spot(_, _, _, _, Hs, _), member(h(leaf(_, _, I), _, _), Hs) ), Is0), sort(Is0, Around),
        findall(E, ( member(E, Es), E \= e(_, _, renamed) ), Es1), findall(N, x_touched(Es1, Ns0, L, N), Os), ( member(K0-_, KTs), K0 \== inner -> Wide = [head, inner] ; Wide = [head] ),
        findall(F, ( x_spot(Tr, [], outer, [], 0, S), x_how(S, H1), ( H1 == k -> S = spot(leaf(_, W, _), _, _, K, _, T), ( ( K == outer ; memberchk(T, Tops) ) -> H = k ; memberchk(K, Wide), memberchk(W, Os), ( K == inner -> H = o ; H = k ) ) ; H = H1 ), x_like(H, S, F) ), Fs1),
        findall(F, x_moved(Es, Ns0, F), Fs2),
        %% a place of a name stands in a list that is around a changed one
        findall(around(Sh), ( x_spot(Tr, [], outer, [], 0, S), x_how(S, k), S = spot(_, _, _, _, Hk, _), KTs \== [], ( Hk = [h(O, P, _)|_] -> O = leaf(_, _, I), memberchk(I, Around), x_shape(O, P, Sh) ; Sh = file ) ), Fs3), append([Fs1, Fs2, Fs3], Fs4), sort(Fs4, Fs))]).
%% the words one after the other as the tree has them: a mark that is two of the compiler's words is one there
code(leaves/3, [
    x_leaves([], R, R),
    (x_leaves([g(O, Is, C)|Ns], [O|Ws], R) :- !, x_leaves(Is, Ws, R1), ( C == none -> R1 = R2 ; R1 = [C|R2] ), x_leaves(Ns, R2, R)),
    (x_leaves([T|Ns], [T|Ws], R) :- x_leaves(Ns, Ws, R))]).
code(numbered/3, [
    x_numbered([], _, []),
    (x_numbered([leaf(K, W, _)|Ts], I, [leaf(K, W, I)|Ns]) :- I1 is I + 1, x_numbered(Ts, I1, Ns))]).
%% the least that makes one list of words the other: e(I, 1, renamed), or e(I, D, Words), the D words from the I-th on away and
%% these in their place
code(edits/4, [
    x_edits([], [], _, []),
    (x_edits([leaf(_, W, I)|As], [leaf(_, V, _)|Bs], L, Es) :- ( V == W -> Es = Es1 ; atom(V), memberchk(V-W, L) -> Es = [e(I, 1, renamed)|Es1] ), !, x_edits(As, Bs, L, Es1)),
    (x_edits(As, Bs, L, [e(I, D, Vs)|Es]) :- x_shift(As, Bs, L, D, J), !, ( As = [leaf(_, _, I)|_] -> true ; I = 0 ), x_dropped(D, As, _, As1), x_dropped(J, Bs, Vs, Bs1), x_edits(As1, Bs1, L, Es))]).
code(shift/5, [
    (x_shift(As, Bs, L, D, J) :- between(1, 40, S), between(0, S, D), J is S - D, x_dropped(D, As, _, As1), x_dropped(J, Bs, _, Bs1), x_agree(4, As1, Bs1, L), !),
    (x_shift(As, Bs, L, 0, J) :- x_agree_at(Bs, 0, J, As, L, new), !),
    (x_shift(As, Bs, L, D, 0) :- x_agree_at(As, 0, D, Bs, L, old))]).
code(agree_at/6, [
    (x_agree_at(Xs, J, J, Ys, L, W) :- ( W == new -> x_agree(4, Ys, Xs, L) ; x_agree(4, Xs, Ys, L) ), !),
    (x_agree_at([_|Xs], J0, J, Ys, L, W) :- J1 is J0 + 1, x_agree_at(Xs, J1, J, Ys, L, W))]).
code(agree/4, [
    (x_agree(0, _, _, _) :- !),
    (x_agree(_, [], [], _) :- !),
    (x_agree(K, [leaf(_, W, _)|As], [leaf(_, V, _)|Bs], L) :- ( V == W ; atom(V), memberchk(V-W, L) ), !, K1 is K - 1, x_agree(K1, As, Bs, L))]).
code(dropped/4, [
    (x_dropped(0, R, [], R) :- !),
    (x_dropped(N, [T|Ts], [T|Ds], R) :- N1 is N - 1, x_dropped(N1, Ts, Ds, R))]).
%% the names of a change: those that are renamed, away or put in, and the one right before and behind
code(touched/4, [
    (x_touched(Es, Ns, L, N) :- member(e(I, D, Vs), Es), x_touched_by(Vs, I, D, Ns, L, N0), x_spoken(N0), \+ x_keyword(N0), N = N0)]).
code(touched_by/6, [
    (x_touched_by(_, I, D, Ns, _, N) :- D > 0, E is I + D - 1, between(I, E, J), x_word_at(J, Ns, N)),
    (x_touched_by(Vs, _, _, _, L, N) :- Vs \== renamed, member(leaf(_, V, _), Vs), atom(V), ( memberchk(V-N, L) -> true ; N = V )),
    (x_touched_by(Vs, I, _, Ns, _, N) :- Vs \== renamed, J is I - 1, x_word_at(J, Ns, N)),
    (x_touched_by(Vs, I, D, Ns, _, N) :- Vs \== renamed, J is I + D, ( last(Vs, leaf(_, Z, _)) -> true ; K is J - 1, x_word_at(K, Ns, Z) ), \+ memberchk(Z, [';', '{', '}']), x_word_at(J, Ns, N))]).
%% the I-th word of the program
code(word_at/3, [
    (x_word_at(I, Ns, W) :- I >= 1, nth1(I, Ns, leaf(_, W, _)), !)]).
%% the numbers of the words that the change touches: c is a word that goes or gets another name, p the one that new ones stand
%% before
code(changed/3, [
    (x_changed(Es, I, H) :- member(e(J, D, _), Es), ( D =:= 0 -> I = J, H = p ; E is J + D - 1, between(J, E, I), H = c ))]).
%% what the change puts in and takes out, by its marks and its keywords
code(moved/3, [
    (x_moved(Es, Ns, F) :- member(e(I, D, Vs), Es), Vs \== renamed, ( member(leaf(_, W, _), Vs), F = put(S) ; D > 0, E is I + D - 1, between(I, E, J), x_word_at(J, Ns, W), F = out(S) ), x_sort_of(W, S))]).
%% each word, a bracket too, with what stands before it in its list, the nearest first, and behind it; outer where it is a
%% declaration's own, head where it stands in brackets of one, as a parameter does, inner in a body; the lists around it; and
%% the number of the first word of its declaration
code(spot/6, [
    (x_spot([T|R], P, K, Hs, T0, S) :- ( K \== outer -> T1 = T0 ; x_since(P, [T], T1) ),
        (   T = g(O, Is, C) -> ( K \== outer -> K1 = K ; x_since(P, P1), x_kind(O, P1, K2), ( memberchk(K2, [space, class, unnamed]) -> K1 = outer ; K2 == body -> K1 = inner ; K1 = head ) ), 
            (   S = spot(O, P, R, K, Hs, T1) ; x_spot(Is, [], K1, [h(O, P, R)|Hs], T1, S) ; C \== none, reverse(Is, P2), S = spot(C, P2, [], K1, [h(O, P, R)|Hs], T1) )
        ;   S = spot(T, P, R, K, Hs, T1) )),
    (x_spot([T|R], P, K, Hs, T0, S) :- x_spot(R, [T|P], K, Hs, T0, S))]).
%% back to the mark or the body before it; ... and the number of the first word from there
code(since/2, [
    x_since([], []),
    (x_since([T|Ts], P) :- ( ( T = leaf(_, ';', _) ; T = g(leaf(_, '{', _), _, _), \+ x_requires_body(Ts) ) -> P = [] ; P = [T|P1], x_since(Ts, P1) ))]).
code(since/3, [
    (x_since(P0, Q, I) :- x_since(P0, P), append(Q, P, Ns), last(Ns, F), ( F = leaf(_, _, I) ; F = g(leaf(_, _, I), _, _) ), !)]).
%% what the change is to the word of a spot: p, c (changed/3), or k, another place of one of its names
code(how/2, [
    (x_how(spot(leaf(_, W, I), _, _, _, _, _), H) :- nb_getval('$x_changed', Hs), ( memberchk(I-H0, Hs) -> H = H0 ; atom(W), nb_getval('$x_touched', Cs), memberchk(W, Cs), H = k ))]).
code(like/3, [
    (x_like(H, spot(_, P, _, _, _, _), b(H, B)) :- x_word_before(P, B)),
    (x_like(H, spot(_, [T|P], _, _, _, _), bb(H, A, B)) :- x_word_before([T], B), memberchk(B, ['::', '.', '->', '~', '&', '&&', '*', '...', template, ')']), x_word_before(P, A)),
    (x_like(H, spot(T, _, R, _, _, _), a(H, A)) :- ( H == p -> R1 = [T] ; R1 = R ), x_word_behind(R1, A)),
    (x_like(H, spot(T, P, R, _, _, _), ba(H, B, A)) :- ( H == p -> R1 = [T] ; R1 = R ), x_word_behind(R1, A), memberchk(A, [':', '(', '{', '<', '?', stop]), x_word_before(P, B)),
    (x_like(H, spot(_, _, _, _, Hs, _), in(H, S)) :- member(h(O, P, _), Hs), x_shape(O, P, S)),
    (x_like(H, spot(_, P, R, _, Hs, _), w(H, W)) :- x_statement_of(P, R, Hs, A, B), ( member(leaf(_, W, _), A) ; member(leaf(_, W, _), B) ), x_keyword(W), \+ x_common_type(W)),
    (x_like(H, spot(T, P, R, outer, _, _), of(H, S)) :- H \== k, x_since(P, P1), reverse(P1, Q), ( append(R1, [E|_], R), ( E = leaf(_, ';', _) ; E = g(leaf(_, '{', _), _, _) ) -> append(R1, [E], R2) ; R2 = R ), append(Q, [T|R2], Ns), ( x_no_template(Ns, Ns1) -> x_sorts(Ns1, S) ; S = [unread] )),
    (x_like(H, spot(_, P, R, _, Hs, _), angled(H)) :- x_statement_of(P, R, Hs, A, B), append(A1, [leaf(_, '<', _)|_], A), \+ member(leaf(_, '>', _), A1), member(leaf(_, G, _), B), memberchk(G, ['>', '>>']), !)]).
%% what stands before it in its statement, the nearest first, and behind it; then the same of the brackets it is in, out to a
%% body
code(statement_of/5, [
    (x_statement_of(P, R, _, A, B) :- x_since(P, A), ( append(R1, [leaf(_, ';', _)|_], R) -> B = R1 ; B = R )),
    (x_statement_of(_, _, [h(leaf(_, O, _), P, R)|Hs], A, B) :- O \== '{', x_statement_of(P, R, Hs, A, B))]).
code(word_before/2, [
    x_word_before([], start),
    (x_word_before([leaf(_, W, _)|_], S) :- x_sort_of(W, S)),
    (x_word_before([g(leaf(_, O, _), Is, _)|_], S) :- ( O == '(', x_cast(Is) -> S = cast ; x_bracket(O, S) ))]).
code(word_behind/2, [
    x_word_behind([], stop),
    (x_word_behind([leaf(_, W, _)|_], S) :- x_sort_of(W, S)),
    (x_word_behind([g(leaf(_, O, _), _, _)|_], O))]).
%% a type stands alone in the brackets
code(cast/1, [
    (x_cast(Is) :- Is = [_|_], \+ ( member(T, Is), \+ ( T = leaf(_, W, _), ( memberchk(W, ['*', '&', '&&', '::', const, volatile, struct, union, enum]) ; x_common_type(W) ; x_sort_of(W, S), memberchk(S, [type, '?']) ) ) ))]).
%% what a bracket is, by what stands before it: a body or a class by its whole head, templates' parameters and types' words
%% short
code(shape/3, [
    (x_shape(leaf(_, O, _), P, O-S) :- O \== '{', !, x_word_before(P, S0), ( S0 == '?', O == '(' -> S = call ; S = S0 )),
    (x_shape(_, P, '{'-S) :- x_since(P, P1), reverse(P1, Ns), ( x_no_template(Ns, Ns1) -> ( Ns1 == Ns -> S = S1 ; S = [template|S1] ), x_sorts(Ns1, S1) ; S = [unread] ))]).
code(sorts/2, [
    x_sorts([], []),
    (x_sorts([T|Ts], Ss) :- ( T = leaf(_, W, _) -> x_sort_of(W, S) ; T = g(leaf(_, S, _), _, _) ), x_sorts(Ts, Ss1), ( S == int, Ss1 = [int|_] -> Ss = Ss1 ; Ss = [S|Ss1] ))]).
code(sort_of/2, [
    (x_sort_of(W, S) :-
        (   \+ atom(W) -> S = 1
        ;   x_spoken(W) -> ( nb_getval('$x_touched', Cs), memberchk(W, Cs) -> S = 'N' ; x_common_type(W) -> S = int ; x_keyword(W) -> S = W ; x_has_for(W, S) )
        ;   sub_atom(W, 0, 1, _, C), ( ( C @>= '0', C @=< '9' ; memberchk(C, ['"', '\'']) ) -> S = 1 ; S = W ) ), !)]).
code(spoken/1, [
    (x_spoken(W) :- atom(W), sub_atom(W, 0, 1, B, C), x_word_char(C), \+ ( C @>= '0', C @=< '9' ), ( B =:= 0 -> true ; sub_atom(W, _, 1, 0, E), x_word_char(E) ), !)]).
code(has_for/2, [
    (x_has_for(W, S) :- findall(K, ( member(K-G, [space-'$x_all_spaces', type-'$x_types', call-'$x_functions', thing-'$x_objects']), nb_current(G, L), memberchk(W, L) ), Ks0), ( append(H, [call, thing], Ks0) -> append(H, [call], Ks) ; Ks = Ks0 ), ( Ks == [] -> S = '?' ; atomic_list_concat(Ks, '+', S) ))]).
code(find_all_spaces/1, [
    (x_find_all_spaces(Ns) :- findall(N, ( x_list_in(Ns, L), append(_, [leaf(_, namespace, _), leaf(_, N, _)|_], L), x_spoken(N) ), Ss0), sort(Ss0, Ss), nb_setval('$x_all_spaces', Ss))]).
code(common_type/1, [
    (x_common_type(W) :- memberchk(W, [int, char, short, long, unsigned, signed, float, double, bool, void, '_Bool', wchar_t, char8_t, char16_t, char32_t]))]).
%% a word of the language, whatever its kind is to a compiler: some are a name to one reader and none to another
code(keyword/1, [
    (x_keyword(W) :- ( x_common_type(W) ; memberchk(W, [auto, break, case, catch, class, const, const_cast, consteval, constexpr, constinit, continue, co_await, co_return, co_yield, concept, decltype, default, delete, do, dynamic_cast, else, enum, explicit, export, extern, false, for, friend, goto, if, inline, mutable, namespace, new, noexcept, nullptr, operator, private, protected, public, register, reinterpret_cast, requires, restrict, return, sizeof, static, static_assert, static_cast, struct, switch, template, this, thread_local, throw, true, try, typedef, typeid, typename, union, using, virtual, volatile, while, final, override, import, module, asm, typeof, alignas, alignof]) ; x_reserved(W) ), !)]).

%% ---- units ---------------------------------------------------------------------------------

%% a declaration, a definition or a statement: up to its `;', or up to a body that nothing follows. A statement that has others
%% in it is one unit with them
code(units/2, [
    x_units([], []),
    (x_units(Ns, [U|Us]) :- Ns = [T|Q], ( x_a_line(T) -> U = [T], R = Q ; x_led_by(Ns, U, R) -> true ; x_unled(Ns, [leaf(_, W, _)|_]), memberchk(W, [for, while, switch, if, do]), x_statement(Ns, U, R) -> true ; x_one_unit(Ns, [], U, R) ), x_units(R, Us))]).
%% a directive that the compiler reads later: an include brings words that nobody here sees
code(a_line/1, [
    x_a_line(leaf(pragma, _, _)),
    (x_a_line(leaf(_, W, _)) :- atom(W), sub_atom(W, 0, 1, _, '#'), atom_length(W, K), K > 2)]).
%% a label, a case or `public:' before a declaration or a statement is a unit by itself; `E : 0;' is a member with no name
code(led_by/3, [
    (x_led_by([A, B|R], [A, B], R) :- A = leaf(K, W, _), B = leaf(_, ':', _), ( K == kind(name) ; memberchk(W, [default, public, private, protected]) ), R = [_|_], \+ ( R = [leaf(number, _, _), leaf(_, E9, _)|_], memberchk(E9, [';', ',']) ), !),
    (x_led_by([A|Ns], U, R) :- A = leaf(_, case, _), append(H, [B|R], Ns), ( B = leaf(_, W, _), memberchk(W, [':', ';', '?']) ; B = g(leaf(_, '{', _), _, _) ), !, W == ':', append([A|H], [B], U))]).
%% ... without the attributes before it
code(unled/2, [
    (x_unled([g(leaf(_, '[', _), [g(leaf(_, '[', _), _, _)|_], _)|R], V) :- !, x_unled(R, V)),
    (x_unled([leaf(_, W, _), g(leaf(_, '(', _), _, _)|R], V) :- memberchk(W, ['__attribute__', '__attribute', '__declspec', alignas, '_Alignas']), !, x_unled(R, V)),
    (x_unled([leaf(_, '__extension__', _)|R], V) :- !, x_unled(R, V)),
    x_unled(U, U)]).
code(one_unit/4, [
    (x_one_unit([], A, U, []) :- reverse(A, U)),
    (x_one_unit([N|R], A, U, R1) :-
        (   A \== [], x_a_line(N) -> reverse(A, U), R1 = [N|R]
        ;   ( N = leaf(_, ';', _) ; N = g(leaf(_, '{', _), _, _), x_body_ends(A, R) ) -> reverse([N|A], U), R1 = R
        ;   x_one_unit(R, [N|A], U, R1) ))]).
%% A the nodes before the brace, the nearest first, R those after it. What a class's or an enumeration's body, a value, a lambda
%% or a member's value before a constructor's body stands in goes on
code(body_ends/2, [
    (x_body_ends(A, R) :-
        \+ ( R = [leaf(_, N, _)|_], memberchk(N, [else, catch, ';', ',', ')', '=', '.', '->']) ), \+ x_keyed_brace(A, _),
        \+ ( last(A, F), ( F = leaf(_, W, _), memberchk(W, [typedef, return, using]) ; F = g(leaf(_, '[', _), Is, _), \+ Is = [g(leaf(_, '[', _), _, _)|_] ) ),
        \+ ( append(_, [leaf(_, '=', _)|B], A), \+ B = [leaf(_, operator, _)|_] ),
        \+ ( A = [leaf(name, _, _)|A2], append(H, [leaf(_, ':', _)|B2], A2), \+ member(leaf(_, '?', _), H), member(g(leaf(_, '(', _), _, _), B2) ),
        \+ x_requires_body(A),
        (   A == [] -> true
        ;   x_past_qualifiers(A, [g(leaf(_, B1, _), _, _)|A1]), ( B1 == '(' ; B1 == '{', member(leaf(_, ':', _), A1) ) -> true
        ;   append(_, [leaf(_, '->', _), g(leaf(_, '(', _), _, _)|_], A) -> true
        ;   member(leaf(_, W1, _), A), memberchk(W1, [namespace, extern, else, do, try, const, noexcept, override, final, volatile, requires]) -> true ))]).

%% A stands before the braces of a `requires (T t) { ... }', which asks and is no body: no function's parameters end before its
%% word
code(requires_body/1, [
    (x_requires_body(A) :- ( A = [leaf(_, requires, _)|R] ; A = [g(leaf(_, '(', _), _, _), leaf(_, requires, _)|R] ), \+ x_parameters_end(R), !)]).
%% back past what may stand between a function's parameters and its body
code(past_qualifiers/2, [
    (x_past_qualifiers([leaf(_, W, _)|A], Q) :- memberchk(W, ['&', '&&', const, volatile, noexcept, mutable, override, final, try]), !, x_past_qualifiers(A, Q)),
    (x_past_qualifiers(A, Q) :- x_no_attribute(A, A1), A1 \== A, !, x_past_qualifiers(A1, Q)),
    x_past_qualifiers(A, A)]).

%% ---- statements, elements ----------------------------------------------------------------------

code(statement/3, [
    (x_statement(Ns, S, Q) :- x_led_by(Ns, L, R), !, x_statement(R, S1, Q), append(L, S1, S)),
    (x_statement([G|R], [G|S], Q) :- G = g(leaf(_, '[', _), [g(leaf(_, '[', _), _, _)|_], _), !, x_statement(R, S, Q)),
    (x_statement([G|R], [G], R) :- G = g(leaf(_, '{', _), _, _), !),
    (x_statement([T|R0], [T|S], Q) :- T = leaf(_, W, _), memberchk(W, [for, while, switch, if]), !, x_head(R0, H, R), x_statement(R, S0, Q0),
        ( W == if, Q0 = [E|Q1], E = leaf(_, else, _) -> x_statement(Q1, S1, Q), append(S0, [E|S1], S2) ; S2 = S0, Q = Q0 ), append(H, S2, S)),
    (x_statement([T|R], [T|S], Q) :- T = leaf(_, do, _), !, x_statement(R, S0, [W, G, E|Q]), append(S0, [W, G, E], S)),
    (x_statement([T, B|R], [T, B|S], Q) :- T = leaf(_, try, _), !, x_handlers(R, S, Q)),
    (x_statement(Ns, S, Q) :- append(S0, [E|Q], Ns), E = leaf(_, ';', _), !, append(S0, [E], S))]).
%% what stands between `if' or its like and the statement
code(head/3, [
    (x_head([G|R], [G], R) :- G = g(leaf(_, '(', _), _, _), !),
    (x_head([G|R], [], [G|R]) :- G = g(leaf(_, '{', _), _, _), !),
    (x_head([T|R], [T|H], Q) :- T = leaf(_, W, _), memberchk(W, [constexpr, consteval, '!', co_await]), x_head(R, H, Q))]).
code(handlers/3, [
    (x_handlers([C, G, B|R], [C, G, B|S], Q) :- C = leaf(_, catch, _), !, x_handlers(R, S, Q)),
    x_handlers(R, [], R)]).
code(element/3, [
    (x_element([T|R], [T|E], Q) :- \+ ( T = leaf(_, W, _), memberchk(W, [',', ';']) ), x_element_(R, E, Q)),
    (x_element_([T|R], [T|E], Q) :- \+ ( T = leaf(_, W, _), memberchk(W, [',', ';']) ), !, x_element_(R, E, Q)),
    x_element_(R, [], R)]).
code(no_block/1, [
    (x_no_block([T|_]) :- T \= g(leaf(_, '{', _), _, _), T \= leaf(_, ';', _))]).
code(no_word/2, [
    (x_no_word(T, W) :- T \= leaf(_, W, _))]).
%% something is declared behind a class's body, its attributes aside
code(named_after/2, [
    (x_named_after(X, R) :- x_unled([X|R], [T|_]), T \= leaf(_, ';', _))]).
code(objects/2, [
    (x_objects(X, R) :- ( X = leaf(name, W0, _) -> \+ x_reserved(W0), \+ R = [leaf(name, _, _)|_], \+ ( R = [g(leaf(_, '(', _), Ps, _)|_], \+ x_value_list(Ps, values) ) ; X = leaf(_, W, _) -> memberchk(W, ['*', '&', '&&']), \+ ( append(_, [leaf(name, _, _), G|_], R), G = g(leaf(_, '(', _), _, _) ) ; X = g(leaf(_, '(', _), _, _), \+ R = [g(leaf(_, '(', _), _, _)|_] ), last([X|R], leaf(_, ';', _)), \+ append(_, [g(leaf(_, '(', _), _, _), g(leaf(_, '(', _), _, _)|_], [X|R]))]).
%% a function's declarator among those of a list
code(function_among/1, [
    (x_function_among([N|R]) :- atom(N), !, x_function_among([leaf(name, N, 0)|R])),
    (x_function_among(Ns) :- append(_, [leaf(name, _, _), g(leaf(_, '(', _), Ps, _)|_], Ns), \+ x_value_list(Ps, values), !)]).
%% a body stands in what is before a class's key: it is another declaration
%% a `using namespace' stands before, and a file is read that may have put a class into that namespace
code(opened_by_file/1, [
    (x_opened_by_file(Out) :- memberchk(opened(yes), Out), \+ x_alone_in_file)]).
code(only_specifiers/1, [
    (x_only_specifiers(P0) :- x_unled(P0, P), \+ ( member(T, P), \+ ( T = leaf(_, W, _), memberchk(W, [static, const, volatile, constexpr, constinit, inline, extern, register, thread_local, '__thread', '_Thread_local', '__extension__']) ) ))]).
%% a name stands before the key and in the body: there it may be said first, as a type's
code(shares_name/2, [
    (x_shares_name(P, g(_, Is, _)) :- x_mentions(P, N), x_mentions(Is, N), !)]).
code(has_body/1, [
    (x_has_body(P) :- member(g(leaf(_, '{', _), _, _), P), !)]).
code(no_arrow/1, [
    (x_no_arrow(P) :- \+ ( member(leaf(_, W, _), P), memberchk(W, ['->', new, typedef, enum]) ))]).
%% a class has a static data member, or one inside it has: an unnamed one and one of a function have none
%% ([class.static.data]/2)
code(static_member/1, [
    (x_static_member(g(_, Is, _)) :- x_units(Is, Us), member(U, Us), ( x_declaration(U, T, Ds), member(leaf(_, static, _), T), member(d(_, How, _), Ds), memberchk(How, [object, open]) ; member(G, U), G = g(leaf(_, '{', _), _, _), member(leaf(_, K, _), U), memberchk(K, [struct, union, class]), x_static_member(G) ), !)]).
%% ... and what a class of a function has not beside: a template, a friend that is a function
code(barred/2, [
    (x_barred(B, Out) :- memberchk(mark(body), Out), ( x_static_member(B) ; B = g(_, Is, _), member(leaf(_, W, _), Is), memberchk(W, [template, friend]) ), !)]).
%% `struct T' somewhere, or a declaration of it: a typedef's name stands behind no key ([dcl.type.elab]/2)
code(keyed/1, [
    (x_keyed(N) :- nb_getval('$x_keyed', Ks), memberchk(N, Ks))]).
code(find_keyed/1, [
    (x_find_keyed(Ns) :- findall(N, ( x_list_in(Ns, L), append(_, [leaf(_, K, _)|R0], L), memberchk(K, [struct, class, union, enum]), x_unled(R0, R), x_path_end(R, N) ), Ks0), sort(Ks0, Ks), nb_setval('$x_keyed', Ks))]).
%% the last name of the path that these words begin with
code(path_end/2, [
    (x_path_end([leaf(_, '::', _)|R], N) :- !, x_path_end(R, N)),
    (x_path_end([leaf(name, _, _), leaf(_, '::', _)|R], N) :- !, x_path_end(R, N)),
    (x_path_end([leaf(name, _, _), leaf(_, '<', _)|R], N) :- x_arguments(R, [leaf(_, '::', _)|R1]), !, x_path_end(R1, N)),
    x_path_end([leaf(name, N, _)|_], N)]).
%% a type, a template or a namespace of this name stands at two places of the program: which of them is meant hangs on the place
code(two_types/1, [
    (x_two_types(N) :- nb_getval('$x_two_types', Ts), memberchk(N, Ts))]).
code(find_two_types/1, [
    (x_find_two_types(Ns) :- findall(N, ( x_list_in(Ns, L), x_type_at(L, N) ), L0), msort(L0, L1), findall(N, append(_, [N, N|_], L1), L2), sort(L2, Ts), nb_setval('$x_two_types', Ts))]).
code(type_at/2, [
    (x_type_at(L, N) :- append(_, [leaf(_, K, _)|R0], L),
        (   memberchk(K, [struct, class, union, enum]) -> x_unled(R0, R1), R1 = [leaf(name, N, _), X|_], ( X = g(leaf(_, '{', _), _, _) ; X = leaf(_, W, _), memberchk(W, [':', final, ',', '>', '=']) )
        ;   K == typename -> R0 = [leaf(name, N, _), leaf(_, W, _)|_], memberchk(W, [',', '>', '='])
        ;   K == namespace -> R0 = [leaf(name, N, _)|_]
        ;   K == using -> R0 = [leaf(name, N, _), leaf(_, '=', _)|_]
        ;   K == typedef, once(( append(H, [E|_], R0), E = leaf(_, ';', _) )), append(H, [E], H1), append(_, [leaf(name, N, _), leaf(_, W, _)|_], H1), memberchk(W, [',', ';']) ))]).
%% what is thrown somewhere in the program, or is virtual, has its type's name told where nobody catches it
code(thrown/1, [
    (x_thrown(g(_, Is, _)) :- ( nb_getval('$x_throws', yes) -> true ; x_says_here(Is, virtual) ), !)]).
code(find_throws/1, [
    (x_find_throws(Ns) :- ( member(W, [throw, make_exception_ptr, throw_with_nested, set_exception, set_exception_at_thread_exit, unexpected]), x_says_here(Ns, W) -> Y = yes ; Y = no ), nb_setval('$x_throws', Y))]).
%% a class that has one name for an object and for a function, or for two objects, is none ([class.mem.general]/5): the compiler
%% may have a word for it only by the form it stands in
code(torn/1, [
    (x_torn(g(_, Is, _)) :- x_units(Is, Us), findall(N-K, ( member(U, Us), x_member_as(U, N, K) ), NKs), append(_, [N-object|R], NKs), ( memberchk(N-function, NKs) ; memberchk(N-object, R) ), !),
    (x_torn(g(_, Is, _)) :- append(_, [leaf(_, K, _)|R], Is), memberchk(K, [struct, union, class]), ( R = [G|_] ; R = [leaf(name, _, _), G|_] ), G = g(leaf(_, '{', _), _, _), x_torn(G), !)]).
code(member_as/3, [
    (x_member_as(U, N, K) :- x_declaration(U, T, Ds), \+ member(leaf(_, typedef, _), T), member(d(N, How, _), Ds), ( How == function -> K = function ; How == object, K = object ))]).
%% a class that has a member of a class which the program only declares is refused, and the compiler's words for it may be those
%% of the form it stands in
code(complete/1, [
    (x_complete(B) :- nb_getval('$x_declared', Ds), \+ ( member(D, Ds), \+ x_no_name_in(B, D) ))]).
code(find_declared/1, [
    (x_find_declared(Ns) :- findall(D, ( x_list_in(Ns, L), append(_, [leaf(_, K, _), leaf(name, D, _), leaf(_, ';', _)|_], L), memberchk(K, [struct, union, class]) ), Ds0), sort(Ds0, Ds1), findall(D, ( member(D, Ds1), \+ ( x_list_in(Ns, L), append(_, [leaf(_, K, _), leaf(name, D, _), g(leaf(_, '{', _), _, _)|_], L), memberchk(K, [struct, union, class]) ) ), Ds), nb_setval('$x_declared', Ds))]).
code(list_in/2, [
    x_list_in(Ns, Ns),
    (x_list_in(Ns, L) :- member(g(_, Is, _), Ns), x_list_in(Is, L))]).

%% ---- declarations ----------------------------------------------------------------------------------

%% A unit that declares things by their type: T the nodes of the type, Ds one d(Name, How, Shape) for each thing: How is object,
%% function, or open where the words leave it open, or path where a path names it; Shape plain for a name alone behind the type
code(declaration/3, [
    (x_declaration(U0, T, Ds) :- x_unled(U0, U1), x_no_template(U1, U), x_specifiers(U, no, T, R), x_declarators(R, T, Ds), !)]).
code(no_template/2, [
    (x_no_template([leaf(_, template, _), leaf(_, '<', _)|R], U) :- !, x_angle(R, 1, _, R1), x_no_template(R1, U)),
    x_no_template(U, U)]).
%% a type may stand once among the words before the declarators
code(specifiers/4, [
    (x_specifiers([G|R], S, T, Q) :- G = g(leaf(_, '[', _), [g(leaf(_, '[', _), _, _)|_], _), !, x_specifiers(R, S, T, Q)),
    (x_specifiers([A, G|R], S, [A, G|T], Q) :- A = leaf(_, W, _), G = g(leaf(_, '(', _), _, _), x_takes_words(W), !, ( memberchk(W, [decltype, typeof, '__typeof__', '__typeof', '_BitInt', '_Atomic']) -> S1 = yes ; S1 = S ), x_specifiers(R, S1, T, Q)),
    (x_specifiers([A, leaf(K, _, _)|R], S, [A|T], Q) :- A = leaf(_, extern, _), \+ memberchk(K, [kind(name), kind(keyword), kind(mark)]), !, x_specifiers(R, S, T, Q)),
    (x_specifiers([A|R], S, [A|T], Q) :- A = leaf(_, W, _), memberchk(W, [const, volatile, static, extern, inline, constexpr, consteval, constinit, register, thread_local, mutable, virtual, explicit, friend, typedef, '__extension__', '__inline', '__inline__', '_Thread_local', '__thread', '__const', '__volatile__']), !, x_specifiers(R, S, T, Q)),
    (x_specifiers([A|R], _, [A|T], Q) :- A = leaf(_, W, _), memberchk(W, [int, char, long, short, unsigned, signed, float, double, bool, void, auto, wchar_t, char8_t, char16_t, char32_t, '_Bool', '__int128', '__auto_type', '_Complex']), !, x_specifiers(R, yes, T, Q)),
    (x_specifiers([A|R], no, [A|T], Q) :- A = leaf(_, W, _), memberchk(W, [struct, class, union, enum]), !, x_elaborated(R, E, R1), append(E, T1, T), x_specifiers(R1, yes, T1, Q)),
    (x_specifiers([A|R], no, [A|T], Q) :- A = leaf(_, typename, _), !, x_type_path(R, P, R1), append(P, T1, T), x_specifiers(R1, yes, T1, Q)),
    (x_specifiers(R, no, T, Q) :- x_type_path(R, P, [A|R1]), A = leaf(_, auto, _), !, append(P, [A|T1], T), x_specifiers(R1, yes, T1, Q)),
    (x_specifiers(R, no, T, Q) :- x_type_path(R, P, R1), x_may_declare(P, R1), !, append(P, T1, T), x_specifiers(R1, yes, T1, Q)),
    x_specifiers(R, yes, [], R)]).
%% what follows a class's key: its name, a base clause or a type and a body, where they stand there
code(elaborated/3, [
    (x_elaborated([G|R], E, Q) :- G = g(leaf(_, '[', _), [g(leaf(_, '[', _), _, _)|_], _), !, x_elaborated(R, E, Q)),
    (x_elaborated([A, G|R], [A, G|E], Q) :- A = leaf(_, W, _), G = g(leaf(_, '(', _), _, _), x_takes_words(W), !, x_elaborated(R, E, Q)),
    (x_elaborated([A|R], [A|E], Q) :- A = leaf(_, W, _), memberchk(W, [class, struct]), !, x_elaborated(R, E, Q)),
    (x_elaborated([G|R], [G], R) :- G = g(leaf(_, '{', _), _, _), !),
    (x_elaborated(R, E, Q) :- x_type_path(R, P, R1), ( append(H, [G|R2], R1), G = g(leaf(_, '{', _), _, _) -> true ; H = none ), ( H \== none, ( H == [] ; H = [leaf(_, ':', _)|_] ; H = [leaf(_, final, _)|_] ), \+ member(leaf(_, ';', _), H), \+ member(leaf(_, '=', _), H) -> append(P, H, P1), append(P1, [G], E), Q = R2 ; E = P, Q = R1 ))]).
%% a type's name: a path, with the arguments of its templates
code(type_path/3, [
    (x_type_path([C|R], [C|P], Q) :- C = leaf(_, '::', _), !, x_type_path_(R, P, Q)),
    (x_type_path(R, P, Q) :- x_type_path_(R, P, Q)),
    (x_type_path_([N|R], [N|P], Q) :- N = leaf(name, W, _), \+ x_no_type_word(W), ( R = [L|R1], L = leaf(_, '<', _), x_angle(R1, 1, _, R2), x_cut_off(As, R2, R1) -> append([L|As], P1, P) ; R2 = R, P = P1 ),
        ( R2 = [C, M|R3], C = leaf(_, '::', _), M = leaf(name, _, _) -> P1 = [C|P2], x_type_path_([M|R3], P2, Q) ; R2 = [C, D, M|R3], C = leaf(_, '::', _), D = leaf(_, template, _), M = leaf(name, _, _) -> P1 = [C, D|P2], x_type_path_([M|R3], P2, Q) ; P1 = [], Q = R2 ))]).
%% a word of the compiler's own that no type begins with; any other may be a type's
code(no_type_word/1, [
    (x_no_type_word(W) :- ( x_takes_words(W) ; memberchk(W, ['__asm__', '__asm', '__func__', '__FUNCTION__', '__restrict', '__restrict__', '__volatile__', '__volatile', '__inline', '__inline__', '__forceinline', '__thread', '_Thread_local', '__label__', '__real__', '__imag__', '__alignof__', '__alignof', '_Alignof', '_Static_assert', '_Generic', '_Noreturn', '__const', '__const__']) ), !)]).
%% the path P is a type there, and what follows begins a declarator
code(may_declare/2, [
    (x_may_declare(P, R0) :- x_unled(R0, R), R \== R0, !, x_may_declare(P, R)),
    (x_may_declare(_, [leaf(name, _, _)|_]) :- !),
    (x_may_declare(_, [leaf(_, W, _)|_]) :- memberchk(W, [const, volatile, static, inline, constexpr, '...', operator]), !),
    (x_may_declare(P, [leaf(_, W, _)|R]) :- memberchk(W, ['*', '&', '&&']), !, x_stars(R, _, R1), ( R1 = [leaf(name, _, _)|_] ; R1 = [g(leaf(_, '(', _), _, _)|_] ), !, \+ ( last(P, leaf(name, X, _)), x_no_type(X) )),
    (x_may_declare(P, [g(leaf(_, '(', _), Is, _)|_]) :- last(P, L), ( L = leaf(_, '>', _) ; x_a_type(L) ), !, ( x_core_in(Is, _, _, _) ; Is = [leaf(name, _, _), leaf(_, '::', _), leaf(_, '*', _)|_] ), !)]).
%% the name that a declarator in ( ) is about, inside any more brackets and behind any stars: S these, R what stands behind the
%% name
code(core_in/4, [
    (x_core_in(Is0, S, N, R) :- x_unled(Is0, Is1), x_stars(Is1, S0, Is2), x_unled(Is2, Is), ( Is = [leaf(name, N, _)|R], ( R == [] ; R = [g(_, _, _)|_] ), S = S0 ; Is = [g(leaf(_, '(', _), Js, _)|_], x_core_in(Js, S1, N, R), append(S0, S1, S) ), !)]).
%% `*' and its like, with the words between them
code(stars/3, [
    (x_stars([A, g(leaf(_, '[', _), [g(leaf(_, '[', _), _, _)|_], _)|R], [A|S], Q) :- A = leaf(_, W, _), memberchk(W, ['*', '&', '&&']), !, x_stars(R, S, Q)),
    (x_stars([A|R], [A|S], Q) :- A = leaf(_, W, _), memberchk(W, ['*', '&', '&&', const, volatile, '__restrict', '__restrict__', restrict]), !, x_stars(R, S, Q)),
    (x_stars([A, B, C|R], [A, B, C|S], Q) :- A = leaf(name, _, _), B = leaf(_, '::', _), C = leaf(_, '*', _), !, x_stars(R, S, Q)),
    (x_stars([A, G|R], S, Q) :- A = leaf(_, W, _), memberchk(W, ['__attribute__', '__attribute']), G = g(_, _, _), !, x_stars(R, S, Q)),
    x_stars(R, [], R)]).
code(declarators/3, [
    (x_declarators([], _, []) :- !),
    (x_declarators([leaf(_, W, _)|_], _, []) :- memberchk(W, [';', ')']), !),
    (x_declarators(R, T, Ds) :- member(leaf(_, auto, _), T), x_stars(R, _, [G|_]), G = g(leaf(_, '[', _), Is, _), !, findall(d(N, object, other), member(leaf(name, N, _), Is), Ds)),
    (x_declarators(R, T, [D|Ds]) :- x_a_declarator(R, T, D, Q), ( Q = [leaf(_, ',', _)|Q1], x_declarators(Q1, T, Ds) -> true ; Ds = [] ))]).
%% one declarator, up to the `,' or the `;' behind it
code(a_declarator/4, [
    (x_a_declarator(R0, T, D, Q) :- x_stars(R0, S, R1), ( R1 = [leaf(_, '...', _)|R2] -> true ; R2 = R1 ), x_declarator_core(R2, S, T, D, Q))]).
code(declarator_core/5, [
    (x_declarator_core([leaf(name, _, _), C|R], S, T, d(N, path, other), Q) :- C = leaf(_, '::', _), !, x_declarator_core(R, S, T, d(N, _, _), Q)),
    (x_declarator_core([leaf(name, N, _)|R], S, T, d(N, How, Shape), Q) :- \+ x_reserved(N), !, x_declared_end(R, S, T, How, K, Q), ( S == [], K == plain -> Shape = plain ; Shape = other )),
    (x_declarator_core([leaf(_, operator, _)|R], _, _, d(operator, function, other), Q) :- !, x_to_comma(R, Q)),
    (x_declarator_core([g(leaf(_, '(', _), [G], _)|R], S, T, D, Q) :- G = g(leaf(_, '(', _), _, _), !, x_declarator_core([G|R], S, T, D, Q)),
    (x_declarator_core([g(leaf(_, '(', _), Is, _)|R], S, T, d(N, How, other), Q) :- x_core_in(Is, S1, N, I1), !, x_declared_end(R, S, T, How0, _, Q), ( I1 = [g(leaf(_, '(', _), _, _)|_] -> How = function ; S1 == [] -> How = How0 ; How = object ))]).
%% what follows a declarator's name, and what the name is then
code(declared_end/6, [
    (x_declared_end([], S, T, How, plain, []) :- !, x_not_begun(S, T, How)),
    (x_declared_end([leaf(_, W, _)|R], S, T, How, plain, [leaf(mark, W, 0)|R]) :- memberchk(W, [';', ',', ')', '>']), !, x_not_begun(S, T, How)),
    (x_declared_end([leaf(_, '=', _)|R], _, _, object, plain, Q) :- !, x_to_comma(R, Q)),
    (x_declared_end([leaf(_, ':', _)|R], _, _, object, other, Q) :- !, x_to_comma(R, Q)),
    (x_declared_end([g(leaf(_, '{', _), _, _)|R], _, _, object, plain, R) :- !),
    (x_declared_end([g(leaf(_, '[', _), Is, _)|R], S, T, How, other, Q) :- !, ( Is = [g(leaf(_, '[', _), _, _)|_] -> x_declared_end(R, S, T, How, _, Q) ; x_declared_end(R, [leaf(mark, '*', 0)|S], T, How, _, Q) )),
    (x_declared_end([g(leaf(_, '(', _), Ps, _)|R], _, _, How, K, Q) :- !, ( x_value_list(Ps, Y), ( Y == values -> How = object, K = plain, Q = R ; Y == open -> How = open, K = plain, x_to_comma(R, Q) ; How = function, K = other, x_to_comma(R, Q) ) )),
    (x_declared_end([leaf(_, W, _), g(leaf(_, '(', _), _, _)|R], S, T, How, K, Q) :- memberchk(W, ['__attribute__', '__attribute', asm, '__asm__', '__asm', alignas]), !, x_declared_end(R, S, T, How, K, Q))]).
%% no value: an object of its type, but a typedef may be a function's type, and what a decltype asks a function
code(not_begun/3, [
    (x_not_begun(S, T, How) :- ( S == [], ( member(leaf(_, W, _), T), memberchk(W, [decltype, typeof, '__typeof__', '__typeof']) ; last(T, leaf(name, F, _)), nb_current('$x_function_types', Fs), memberchk(F, Fs) ) -> How = open ; How = object ))]).
%% What stands in ( ) behind a declared name: values, then the name is an object; parameters, then it is a function; or open,
%% where a word that the program does not say may be a type of a header. By the first of them: a parameter begins with a type
code(value_list/2, [
    (x_value_list([], Y) :- !, Y = parameters),
    (x_value_list([G|_], Y) :- G = g(leaf(_, B, _), Is, _), !, ( B == '[', Is = [g(leaf(_, '[', _), _, _)|_] -> Y = open ; Y = values )),
    (x_value_list([leaf(K, T, _)|_], Y) :- ( \+ memberchk(K, [kind(name), kind(keyword), kind(mark)]) ; memberchk(T, ['*', '&', '+', '-', '!', '~', '++', '--', this, true, false, nullptr, sizeof, alignof, new, static_cast, dynamic_cast, reinterpret_cast, const_cast, typeid, co_await, noexcept, throw]) ), !, Y = values),
    (x_value_list([leaf(_, T, _)|R], Y) :- memberchk(T, [int, char, long, short, unsigned, signed, float, double, bool, wchar_t, char8_t, char16_t, char32_t, '_Bool']), !, ( R = [g(leaf(_, B, _), Is, _)|_], ( B == '{' ; B == '(' ) -> ( ( B == '{' ; x_surely_values(Is) ) -> Y = values ; Y = open ) ; Y = parameters )),
    (x_value_list(Ps, Y) :- x_type_path(Ps, P, Q), !, last(P, L), ( L = leaf(name, X, _) -> true ; X = '>' ),
        (   ( X == '>' ; x_a_type(L) ) -> ( Q = [g(leaf(_, B, _), Is, _)|_] -> ( ( B == '{' ; B == '(', x_surely_values(Is) ) -> Y = values ; Y = open ) ; Y = parameters )
        ;   Q = [leaf(name, _, _)|_] -> Y = parameters
        ;   x_no_type(X) -> Y = values
        ;   Q = [leaf(_, O, _)|_], \+ memberchk(O, ['*', '&', '&&', '<', '...', ',', '=', const, volatile]) -> ( x_no_declarator(leaf(mark, O, 0)) -> Y = values ; Y = open )
        ;   Q = [g(leaf(_, B, _), Is, _)|_], ( B == '{' ; x_surely_values(Is) ) -> Y = values
        ;   Q = [leaf(_, O, _)|_], memberchk(O, [const, volatile]) -> Y = parameters
        ;   Y = open )),
    (x_value_list(_, parameters))]).
%% ... values for certain, inside a type's or a function's ( )
code(surely_values/1, [
    (x_surely_values(Is) :- Is \== [], x_value_list(Is, values), \+ Is = [leaf(_, '*', _)|_], \+ Is = [leaf(_, '&', _)|_], \+ Is = [g(leaf(_, '(', _), _, _)], !)]).
%% behind a value: the `,' before the next declarator, the `;', or the end
code(to_comma/2, [
    x_to_comma([], []),
    (x_to_comma([C|R], [C|R]) :- C = leaf(_, E, _), ( E == ';' ; E == ',', x_begins_declarator(R) ), !),
    (x_to_comma([leaf(name, X, _), leaf(_, '<', _)|R], Q) :- \+ x_compared(X), x_arguments(R, R1), !, x_to_comma(R1, Q)),
    (x_to_comma([_|R], Q) :- x_to_comma(R, Q))]).
code(begins_declarator/1, [
    (x_begins_declarator(R0) :- x_stars(R0, _, R1), x_unled(R1, R2), ( R2 = [leaf(name, _, _), X|_], ( X = g(_, _, _) ; X = leaf(_, W, _), memberchk(W, ['=', ',', ';', ':', asm, '__asm__', '__asm', '__attribute__', '__attribute', alignas, '_Alignas']) ) ; R2 = [g(leaf(_, '(', _), Is, _)|_], x_core_in(Is, _, _, _) ), !)]).
%% an object of the program that is no template: `x < y' is a comparison
code(compared/1, [
    (x_compared(X) :- nb_current('$x_objects', Os), memberchk(X, Os), nb_current('$x_templated', Ts), \+ memberchk(X, Ts), \+ x_a_type(leaf(name, X, 0)), !)]).
code(find_templated/1, [
    (x_find_templated(Ns) :- findall(N, ( x_list_in(Ns, L), append(_, [leaf(_, template, _)|R], L), x_to_body(R, H), member(leaf(name, N, _), H) ), Ts0), sort(Ts0, Ts), nb_setval('$x_templated', Ts))]).
%% the words up to a `;' or a body
code(to_body/2, [
    (x_to_body([T|_], H) :- ( T = leaf(_, ';', _) ; T = g(leaf(_, '{', _), _, _) ), !, H = []),
    (x_to_body([T|R], [T|H]) :- !, x_to_body(R, H)),
    x_to_body([], [])]).

%% ---- names ---------------------------------------------------------------------------------------

%% the names that a unit of a body declares: its objects, a tag it defines, its enumerators; a for's own
code(declares/2, [
    (x_declares(U, Ns) :- findall(N, x_declared(U, N), Ns0), sort(Ns0, Ns))]).
code(declared/2, [
    (x_declared(U0, N) :- x_unled(U0, U), \+ ( U = [leaf(_, W, _)|_], memberchk(W, [if, for, while, switch, do]) ), x_declared_by(U, N))]).
code(declared_by/2, [
    (x_declared_by(U, N) :- x_declaration(U, _, Ds), member(d(N, How, _), Ds), How \== path),
    (x_declared_by(U, N) :- x_tag_of(U, N)),
    (x_declared_by(U, N) :- append(_, [leaf(_, enum, _)|R], U), \+ R = [leaf(_, class, _)|_], \+ R = [leaf(_, struct, _)|_], x_enum_list(R, Is), !, x_enumerator(Is, N)),
    (x_declared_by(U, N) :- append(_, [leaf(_, union, _), g(leaf(_, '{', _), Is, _), leaf(_, ';', _)], U), x_member_name(Is, N)),
    (x_declared_by(U, N) :- x_an_alias(U, N, _)),
    (x_declared_by([leaf(_, namespace, _), leaf(name, N, _), leaf(_, '=', _)|_], N)),
    (x_declared_by([leaf(_, using, _)|R], N) :- \+ member(leaf(_, '=', _), R), append(_, [leaf(_, '::', _), leaf(name, N, _), leaf(_, X, _)|_], R), memberchk(X, [';', ',']))]).
%% `using N = T', attributes before the `=' or not
code(an_alias/3, [
    (x_an_alias([leaf(_, using, _), leaf(name, N, _)|R0], N, R) :- x_unled(R0, [leaf(_, '=', _)|R]))]).
%% a class or an enumeration that U defines or declares by a name
code(tag_of/2, [
    (x_tag_of(U, N) :- append(H, [leaf(_, K, _)|R0], U), memberchk(K, [enum, struct, union, class]), \+ ( member(leaf(_, X, _), H), memberchk(X, [friend, '->', new, '=', return, ',', '?', ':', '(', if, for, while, switch, do, else]) ), \+ last(H, leaf(_, enum, _)), ( R0 = [leaf(_, K1, _)|R9], memberchk(K1, [class, struct]) -> true ; R9 = R0 ), x_unled(R9, R), R = [leaf(name, N, _)|R1],
        ( R1 = [G|_] ; R1 = [leaf(_, final, _)|R2], ( R2 = [G|_] ; R2 = [leaf(_, ':', _)|_], append(_, [G|_], R2) ) ; R1 = [leaf(_, ':', _)|R2], append(_, [G|_], R2) ; H == [], ( R1 = [G] ; R1 = [leaf(_, ':', _)|R3], \+ member(g(leaf(_, '{', _), _, _), R3), last(R3, G) ) ), ( G = g(leaf(_, '{', _), _, _) ; H == [], G = leaf(_, ';', _) ), !)]).
%% `T & a = b;' where the program has a type and an object by the name T: a declaration of an a, or none
code(perhaps/2, [
    (x_perhaps(U0, N) :- x_unled(U0, U1), x_past_words(U1, U), x_type_path(U, _, [leaf(_, W, _)|R]), memberchk(W, ['*', '&', '&&', const]), x_stars(R, _, [leaf(name, N, _)|_]))]).
code(past_words/2, [
    (x_past_words([leaf(_, W, _)|R], Q) :- memberchk(W, [const, volatile, static, register, constexpr, inline, constinit, thread_local]), !, x_past_words(R, Q)),
    x_past_words(R, R)]).
%% each part of a list between its marks
code(part_of/2, [
    (x_part_of(Is, E) :- ( append(E0, [leaf(_, S, _)|R], Is), memberchk(S, [',', ';', ':']) -> ( E = E0 ; x_part_of(R, E) ) ; E = Is ))]).
%% ... and what a namespace has, which a using may bring out
code(declared_in/2, [
    (x_declared_in(U, N) :- x_declared(U, N)),
    (x_declared_in([leaf(_, namespace, _), leaf(name, _, _), g(_, Is, _)|_], N) :- x_units(Is, Us), member(U, Us), x_declared_in(U, N))]).
code(enum_names/2, [
    (x_enum_names(U, Ds) :- member(leaf(_, enum, _), U), x_declares(U, Ds)) ]).
code(for_names/2, [
    (x_for_names(g(_, H, _), Ds) :- x_first_part(H, I), \+ I == H, \+ member(leaf(_, typedef, _), I), \+ I = [leaf(_, using, _)|_], findall(N, ( x_params(I, Ps), member(N, Ps) ; x_declaration(I, _, Es), member(d(N, How, _), Es), How \== path ), Ds0), sort(Ds0, Ds))]).
%% up to its first `;' or `:'
code(first_part/2, [
    (x_first_part(H, I) :- ( append(I0, [leaf(_, S, _)|_], H), memberchk(S, [';', ':']) -> I = I0 ; I = H ))]).
%% the names of a parameter list, of a handler's or of what a statement declares in its ( )
code(parameters/2, [
    (x_parameters(g(_, Ps, _), Ds) :- x_params(Ps, Ds0), sort(Ds0, Ds))]).
code(params/2, [
    (x_params(Ps, Ds) :- findall(N, ( ( P = Ps ; append(_, [leaf(_, S, _)|P], Ps), memberchk(S, [',', ';']) ), x_param(P, N) ), Ds)),
    (x_param(P, N) :- x_unled(P, P1), x_specifiers(P1, no, T, R), ( x_a_declarator(R, T, d(N1, How, _), _), How \== path -> N = N1 ; x_stars(R, _, [G|_]), G = g(leaf(_, '[', _), Is, _), member(leaf(_, auto, _), T), member(leaf(name, N, _), Is) ))]).

code(type_word/1, [
    (x_type_word(W) :- memberchk(W, [int, char, short, long, double, float, unsigned, signed, bool, void, auto, const, volatile, static, constexpr, struct, class, union, enum, wchar_t, char8_t, char16_t, char32_t, '_Bool', register, thread_local, typename,
                                      extern, inline, typedef, mutable, virtual, friend, template, '_Complex', '_Imaginary', '_Float16', '_Float32', '_Float64', '_Float128', '__float128', '__int128', '_Atomic', '_Thread_local', '__thread', '_Noreturn', restrict, '__restrict', '__restrict__']))]).
code(type_start/2, [
    (x_type_start(leaf(_, W, _), _) :- ( memberchk(W, [decltype, '__typeof__', typeof, '__typeof', '_BitInt', '__int128', '__auto_type']) ; x_type_word(W) ), !),
    (x_type_start(leaf(_, '::', _), [_, leaf(name, _, _)|R]) :- append(P, [T|_], R), \+ ( member(X, P), \+ X = leaf(name, _, _), \+ X = leaf(_, '::', _) ), last([leaf(name, x, 0)|P], leaf(name, _, _)), ( T = leaf(name, _, _) ; T = leaf(_, W, _), memberchk(W, ['<', '*', '&', '&&', const]) ), !),
    (x_type_start(leaf(name, _, _), [_, T|_]) :- ( T = leaf(name, _, _) ; T = leaf(_, W, _), memberchk(W, ['::', '<', '*', '&', '&&', const]) ), !)]).

%% what an unnamed union's body names, what is unnamed inside it too
code(member_name/2, [
    (x_member_name(Is, N) :- append(_, [leaf(name, N, _), X|_], Is), x_ends_member(X)),
    (x_member_name(Is, N) :- append(_, [leaf(_, K, _), g(leaf(_, '{', _), Js, _), leaf(_, ';', _)|_], Is), memberchk(K, [struct, union]), x_member_name(Js, N))]).
%% what U declares as N is a thing of its own, and which: an object, a type or an enumerator; no function, no name of another
%% place, no unnamed union's member
code(own_thing/3, [
    (x_own_thing(U0, N, K) :- N \== '_', x_unled(U0, U), \+ ( U = [leaf(_, W, _)|_], memberchk(W, [extern, friend, if, for, while, switch, do]) ),
        (   x_tag_of(U, N) -> K = type
        ;   x_an_alias(U, N, _) -> K = type
        ;   x_declaration(U, T, Ds), member(d(N, How, _), Ds) -> \+ x_doubtful(U), \+ member(leaf(_, extern, _), T), ( member(leaf(_, typedef, _), T) -> K = type ; How == object, K = object )
        ;   append(_, [leaf(_, enum, _)|R], U), \+ ( R = [leaf(_, C, _)|_], memberchk(C, [class, struct]) ), x_enum_list(R, Is), x_enumerator(Is, N) -> K = enumerator ))]).
%% `X * N', `X & N' and `X && N' may be an expression where the program does not say that X is a type, or has an object X too.
%% `X & N = ...' is none where it has no object X: nothing is given to what an operator makes
code(doubtful/1, [
    (x_doubtful([leaf(name, X, _), leaf(_, S, _)|R]) :- memberchk(S, ['*', '&', '&&']), ( x_a_type(leaf(name, X, 0)) -> x_a_thing(X) ; \+ ( R = [leaf(name, _, _), leaf(_, '=', _)|_], \+ x_a_thing(X) ) ), !)]).
%% N stands where the language asks for a constant expression: no reference that a function has is one
code(asked_constant/2, [
    (x_asked_constant(Us, N) :- member(U, Us), x_list_in(U, L),
        (   append(_, [leaf(_, enum, _)|Q], L), append(H, [g(leaf(_, '{', _), Is, _)|_], Q), \+ member(leaf(_, ';', _), H)
        ;   append(_, [leaf(_, W, _), g(leaf(_, '(', _), Is, _)|_], L), memberchk(W, [static_assert, '_Static_assert', alignas, '_Alignas', noexcept, explicit])
        ;   append(_, [leaf(_, W, _)|Q], L), memberchk(W-E, [case-':', constexpr-';', constinit-';']), append(Is, [leaf(_, E, _)|_], Q) ),
        x_mentions(Is, N), !)]).
%% a static reference stands between < and >: an argument of a template may name an object, no temporary one
%% ([temp.arg.nontype]/6)
code(angled/3, [
    (x_angled(A, _, _) :- member(leaf(_, W, _), A), memberchk(W, [static, thread_local]), nb_getval('$x_generic', yes), !),
    (x_angled(A, Us, R) :- member(leaf(_, static, _), A), member(U, Us), x_list_in(U, L), append(_, [leaf(_, '<', _)|Q], L), append(H, [leaf(_, W, _)|_], Q), memberchk(W, ['>', '>>']), \+ member(leaf(_, ';', _), H), x_mentions(H, R), !)]).
%% an object of U is one with other units' in a function that they may have too, and so is a type; a file that is read may say
%% so of any function
code(shared/2, [
    (x_shared(U, Out) :- member(leaf(_, W, _), U), memberchk(W, [static, thread_local]), ( memberchk(vague(yes), Out) ; \+ x_alone_in_file ), !)]).
code(shared_type/2, [
    (x_shared_type(K, Out) :- memberchk(K, [type, enumerator]), memberchk(vague(yes), Out))]).
%% ---- what a name is where it stands ----------------------------------------------------------------

%% A rule that gives a name another one, or writes a path without its beginning, asks of every place where the name stands what
%% it is there, by the words around it. Where these leave it open the answer is the one that keeps the rule away: a program that
%% is not changed is told of as it stands.

%% what a list is: an attribute's, a round or a square one, an enumeration's, a class's, a body's, a file's or a namespace's, or
%% values in braces. P the nodes before it, the nearest first, W the kind of the list that it stands in
code(listed/5, [
    (x_listed(leaf(_, O, _), Is, P, W, K) :-
        (   O == '(' -> ( P = [leaf(_, T, _)|_], memberchk(T, ['__attribute__', '__attribute', '__declspec', asm, '__asm__', '__asm', volatile, '__volatile__', '__volatile', inline, '__inline__', '__inline', goto, offsetof, '__builtin_offsetof']) -> K = attribute ; K = round )
        ;   O == '[' -> ( Is = [g(leaf(_, '[', _), _, _)|_] -> K = attribute ; K = square )
        ;   memberchk(W, [round, square, values]), ( P == [] ; P = [leaf(_, ',', _)|_] ), x_no_statement(Is) -> K = values
        ;   x_head_part(P, P1), ( x_enum_brace(P1) -> K = enum ; memberchk(W, [round, square, values]), P1 == [], x_no_statement(Is) -> K = values ; x_kind(leaf(mark, O, 0), P1, K1), ( K1 == unnamed -> K = class ; K1 == group -> ( x_no_statement(Is) -> K = values ; K = class ) ; K = K1 ) ) ))]).
%% it does not stand behind `::', `.' or `->'
code(by_no_path/1, [
    (x_by_no_path(P0) :- ( P0 = [leaf(_, T, _)|P1], memberchk(T, [template, '~']) -> P = P1 ; P = P0 ), \+ ( P = [leaf(_, D, _)|_], memberchk(D, ['::', '.', '->']) ))]).
%% N, with P before it and Ns after it in a list that is a W and has B before it, may be the name of something that is declared
%% there. K is what the name is elsewhere: before a type's name stand words that a declaration begins with
code(new_at/5, [
    (x_new_at(P0, Ns, W, B, K) :- \+ Ns = [leaf(_, '::', _)|_], x_no_attribute(P0, P), x_new_by(P, Ns, W, B, K), !)]).
code(no_attribute/2, [
    (x_no_attribute([g(leaf(_, '[', _), [g(leaf(_, '[', _), _, _)|_], _)|P], Q) :- !, x_no_attribute(P, Q)),
    (x_no_attribute([g(leaf(_, '(', _), _, _), leaf(_, A, _)|P], Q) :- memberchk(A, ['__attribute__', '__attribute', '__declspec', alignas, '_Alignas']), !, x_no_attribute(P, Q)),
    x_no_attribute(P, P)]).
code(new_by/5, [
    (x_new_by(_, _, attribute, _, _)),
    (x_new_by([], Ns, W, B, _) :- !, ( W == enum ; W == square, ( \+ x_subscript(B) ; Ns = [leaf(_, '=', _)|_] ; Ns = [g(leaf(_, '{', _), _, _)|_] ) ; W == round, \+ ( member(X, Ns), \+ X = g(_, _, _) ), ( B == [] ; x_type_before(B) ) ; W == body, Ns = [leaf(_, ':', _)|_] ), !),
    (x_new_by([leaf(_, ',', _)|P], Ns, W, B, _) :- !, ( W == enum ; W == square, ( Ns = [leaf(_, '=', _)|_] ; \+ x_subscript(B) ) ; W \== square, \+ x_used_by_comma(P, Ns, W, B) ), !),
    (x_new_by([leaf(_, ':', _)|P], Ns, body, _, _) :- !, Ns = [leaf(_, ':', _)|_], \+ member(leaf(_, '?', _), P)),
    (x_new_by([leaf(_, '&', _)|P], Ns, square, _, _) :- ( P == [] ; P = [leaf(_, ',', _)|_] ), Ns = [X|_], ( X = leaf(_, '=', _) ; X = g(_, _, _) ), !),
    (x_new_by([leaf(_, '...', _)|_], _, square, _, _) :- !),
    (x_new_by([leaf(_, S, _)|P], Ns, W, B, _) :- memberchk(S, ['*', '&', '&&']), !, x_behind_stars(P, P1), x_starred(P1, Ns, W, B)),
    (x_new_by([leaf(_, S, _)|P], _, _, _, _) :- memberchk(S, ['>', '>>']), !, member(leaf(_, '<', _), P), !),
    (x_new_by([leaf(_, T, _)|_], Ns, _, _, K) :- memberchk(T, [struct, class, union, enum]), !, ( K \== type ; Ns = [X|_], ( X = g(leaf(_, '{', _), _, _) ; X = leaf(_, E, _), memberchk(E, [':', ';', final, '>', ',', '=']) ) ), !),
    (x_new_by([leaf(_, T, _)|_], Ns, _, _, K) :- memberchk(T, [const, volatile, static, extern, inline, constexpr, consteval, constinit, register, thread_local, mutable, virtual, explicit, friend, typedef]), !, ( K \== type ; x_ends_declarator(Ns) ), !),
    (x_new_by([leaf(name, _, _)|_], _, _, _, _) :- !),
    (x_new_by([leaf(_, T, _)|_], _, _, _, _) :- memberchk(T, [typename, namespace, using, goto, concept, '...', '~']), !),
    (x_new_by([leaf(_, T, _)|_], _, _, _, _) :- x_type_word(T), !),
    (x_new_by([g(leaf(_, '(', _), _, _), leaf(K9, D, _)|_], _, _, _, _) :- ( K9 == kind(name) ; memberchk(D, [decltype, '__typeof__', typeof, '__typeof', '_BitInt', '_Atomic']) ), !),
    (x_new_by([g(leaf(_, '{', _), _, _)|P], _, _, _, _) :- x_keyed_brace(P, _), !)]).
code(ends_declarator/1, [
    (x_ends_declarator(Ns) :- ( Ns == [] ; Ns = [g(_, _, _)|_] ; Ns = [leaf(_, E, _)|_], memberchk(E, [';', '=', ',', ':', ')']) ), !)]).
%% a list in [ ] behind an object is an index; any other is a lambda's or names the parts of an object
code(subscript/1, [
    (x_subscript([T|_]) :- ( T = leaf(name, _, _) ; T = g(leaf(_, B, _), _, _), memberchk(B, ['(', '[']) ; T = leaf(string, _, _) ), !)]).
%% a type may stand before a list in ( ): a name that is no object of the program, or stands before another name somewhere, as a
%% header's type of that name does; the `,' behind a declarator; a word that asks for a type
code(type_before/1, [
    (x_type_before([T|P]) :- ( T = leaf(name, N, _) -> \+ x_no_type(N) ; T = leaf(_, W, _) -> ( memberchk(W, ['>', '*', '&', '&&']), P = [_|_] ; W == ',', \+ x_sure_expression(P) ; x_type_word(W) ) ; T = g(leaf(_, '(', _), _, _), P = [leaf(K9, D, _)|_], ( K9 == kind(name), \+ x_no_type(D) ; memberchk(D, [decltype, '__typeof__', typeof, '__typeof', '_BitInt', '_Atomic']) ) ), !)]).
code(no_type/1, [
    (x_no_type(N) :- nb_current('$x_objects', Os), memberchk(N, Os), \+ x_a_type(leaf(name, N, 0)), \+ ( nb_current('$x_before_names', Bs), memberchk(N, Bs) ))]).
code(behind_stars/2, [
    (x_behind_stars([leaf(_, W, _)|P], Q) :- memberchk(W, ['*', '&', '&&', const, volatile, '__restrict', '__restrict__', restrict]), !, x_behind_stars(P, Q)),
    (x_behind_stars(P, Q) :- x_no_attribute(P, P1), P1 \== P, !, x_behind_stars(P1, Q)),
    x_behind_stars(P, P)]).
%% `T * N' declares, `a * N' does not, and `* N' alone does in `int (* N)[2]'
code(starred/4, [
    (x_starred([], _, W, B) :- !, W == round, x_type_before(B)),
    (x_starred([leaf(name, X, _)|P], _, W, _) :- !, \+ ( P = [leaf(_, D, _)|_], memberchk(D, ['.', '->']) ), ( W == class -> true ; W == round, ( P == [] ; P = [leaf(_, ',', _)|_] ) -> \+ x_no_type(X) ; \+ x_no_type(X) )),
    (x_starred([leaf(_, S, _)|P], _, _, _) :- memberchk(S, ['>', '>>']), !, member(leaf(_, '<', _), P), !),
    (x_starred([leaf(_, '::', _)|_], _, _, _) :- !),
    (x_starred([leaf(_, ',', _)|P], Ns, W, B) :- !, \+ x_used_by_comma(P, Ns, W, B), !),
    (x_starred([leaf(_, W, _)|_], _, _, _) :- !, x_type_word(W)),
    (x_starred([G|P], _, _, _) :- G = g(leaf(_, B, _), _, _), ( B == '(' -> P = [leaf(K9, D, _)|_], ( K9 == kind(name), \+ x_no_type(D) ; memberchk(D, [decltype, '__typeof__', typeof, '__typeof', '_BitInt', '_Atomic']) ) ; B == '{', x_keyed_brace(P, _) ), !)]).

%% some N of the list, at any depth, may be declared there, or a using brings one
code(new_in/6, [
    (x_new_in([G|Ns], P, W, B, K, N) :- G = g(O, Is, _), !, ( x_listed(O, Is, P, W, W1), x_outside(P, W, B, Q), x_new_in(Is, [], W1, Q, K, N) -> true ; x_new_in(Ns, [G|P], W, B, K, N) )),
    (x_new_in([T|Ns], P, W, B, K, N) :- ( ( T = leaf(name, N, _), x_by_no_path(P), x_new_at(P, Ns, W, B, K) ; T = leaf(_, using, _), x_brings(Ns, N) ; x_a_line(T) ) -> true ; x_nearer(T, P, P1), x_new_in(Ns, P1, W, B, K, N) ))]).
code(new_inside/3, [
    (x_new_inside(Us, K, N) :- member(U, Us), x_new_in(U, [], body, [], K, N), !)]).
%% a `using namespace' or a `using enum' at any depth: it may bring any name
code(opens_space/1, [
    (x_opens_space(Us) :- member(U, Us), x_list_in(U, L), append(_, [leaf(_, using, _), leaf(_, W, _)|_], L), memberchk(W, [namespace, enum]), !)]).
%% a class with a base inside says N, by a path too: it may be the base's member ([class.member.lookup]). Of a scope that ends
%% before the program does the whole program is asked: what stands behind an inline namespace sees its names as well
code(in_derived/1, [
    (x_in_derived(N) :- nb_getval('$x_derived', Ds), memberchk(N, Ds), !)]).
code(in_derived/2, [
    (x_in_derived(Us, N) :- nb_getval('$x_derived', Ds), memberchk(N, Ds), member(U, Us), x_list_in(U, L), append(P, [g(leaf(_, '{', _), Is, _)|_], L), reverse(P, P1), x_has_base(P1), x_list_in(Is, L1), member(leaf(name, N, _), L1), !)]).

code(inner/1, [
    (x_inner(N) :- nb_getval('$x_inner', Is), ( memberchk(N, Is) ; memberchk(in(N), Is) ; memberchk('#', Is) ), !)]).
%% ... elsewhere than as a member of the namespace N
code(inner_elsewhere/1, [
    (x_inner_elsewhere(N) :- nb_getval('$x_inner', Is), ( memberchk(N, Is) ; memberchk('#', Is) ), !)]).
code(find_inner/1, [
    (x_find_inner(Ns) :- findall(N, x_inner_new(Ns, [], file, [], no, N), Is0), sort(Is0, Is), nb_setval('$x_inner', Is))]).
code(inner_new/6, [
    (x_inner_new([G|Ns], P, W, B, D, N) :- G = g(O, Is, _), !, ( x_listed(O, Is, P, W, W1), ( W1 == space, x_no_attribute(P, P1), P1 = [leaf(name, S, _)|_] -> D1 = in(S) ; W1 == space, D == no, P = [_, leaf(_, extern, _)|_] -> D1 = no ; D1 = yes ), x_outside(P, W, B, Q), x_inner_new(Is, [], W1, Q, D1, N) ; O = leaf(_, '[', _), Ns = [leaf(_, '<', _)|R], \+ x_subscript(P), x_angle(R, 1, _, R1), append(As, R1, R), x_inner_new(As, [], round, [], yes, N) ; x_inner_new(Ns, [G|P], W, B, D, N) )),
    (x_inner_new([leaf(_, template, _), leaf(_, '<', _)|R], _, _, _, _, N) :- x_angle(R, 1, _, R1), x_cut_off(As, R1, R), x_inner_new(As, [], round, [], yes, N)),
    (x_inner_new([T|Ns], P, W, B, D, N) :- ( D \== no, ( T = leaf(name, N0, _), x_by_no_path(P), x_new_at(P, Ns, W, B, object) ; T = leaf(_, using, _), append(H, [leaf(_, ';', _)|_], Ns), \+ member(leaf(_, '=', _), H), append(_, [leaf(_, '::', _), leaf(name, N0, _)|R], H), \+ R = [leaf(_, '::', _)|_] ; x_a_line(T), N0 = '#' ), ( D == in(N0) -> N = in(N0) ; N = N0 ) ; x_nearer(T, P, P1), x_inner_new(Ns, P1, W, B, D, N) ))]).
%% a header that asks how a type is called, or one of the program's own, of which nobody here knows what it asks; and a throw,
%% as whoever catches nothing is told the type's name
code(told/1, [
    (x_told(K) :- K == type, ( nb_getval('$x_told', yes) ; nb_getval('$x_throws', yes) ), !)]).
code(find_told/1, [
    (x_find_told(Ns) :- ( member(T, Ns), x_a_line(T), T = leaf(_, W, _), member(H, ['"', any, functional, typeindex, typeinfo, source_location, cxxabi, 'boost/']), sub_atom(W, _, _, _, H) -> Y = yes ; member(T, Ns), x_a_line(T), T = leaf(_, W, _), atom(W), \+ x_known_header(W) -> Y = yes ; append(_, [leaf(_, import, _), leaf(name, _, _)|_], Ns) -> Y = yes ; Y = no ), nb_setval('$x_told', Y))]).
%% ... a header of the language's library; any other may be the program's own, whatever brackets it stands in
code(known_header/1, [
    (x_known_header(W) :- \+ sub_atom(W, _, _, _, include), !),
    (x_known_header(W) :- sub_atom(W, B, 1, _, '<'), sub_atom(W, E, 1, _, '>'), !, B1 is B + 1, N is E - B1, sub_atom(W, B1, N, _, H), ( \+ sub_atom(H, _, _, _, '.'), \+ sub_atom(H, _, _, _, '/') -> true ; memberchk(H, ['assert.h', 'ctype.h', 'errno.h', 'fenv.h', 'float.h', 'inttypes.h', 'iso646.h', 'limits.h', 'locale.h', 'math.h', 'setjmp.h', 'signal.h', 'stdalign.h', 'stdarg.h', 'stdatomic.h', 'stdbool.h', 'stddef.h', 'stdint.h', 'stdio.h', 'stdlib.h', 'stdnoreturn.h', 'string.h', 'strings.h', 'tgmath.h', 'threads.h', 'time.h', 'uchar.h', 'unistd.h', 'wchar.h', 'wctype.h', 'fcntl.h', 'pthread.h', 'sys/types.h', 'sys/stat.h', 'sys/time.h']) ), !)]).
%% the program reads other files
code(includes/1, [
    (x_includes(Out) :- memberchk(spaced(yes), Out), nb_getval('$x_lines', yes))]).
code(find_lines/1, [
    (x_find_lines(Ns) :- ( member(T, Ns), x_a_line(T) -> Y = yes ; Y = no ), nb_setval('$x_lines', Y))]).

%% What U declares as N may have another name, M, where every N that stands bare in its scope gets it, and each of these is U's
%% or one that a block, a list or a statement inside declares for itself. So no rule renames where an N in the scope may be
%% something that has its name elsewhere:
%%   a member of a class, an enumerator of another list, a label, a word of an attribute, a namespace, a literal's suffix
%%   an N that a using, an extern or a function's declaration brings, or that a class's base has
%%   a type, where U's N is none; and where it is one, a member behind `->' and what is thrown, whose type's name is told
%%   an enumerator that a path names by something else than a namespace
code(alone/4, [
    (x_alone(U, Us, K, N) :- \+ x_mixed_own(U, K, N), \+ ( member(V, Us), x_mixed(V, [], body, [], K, N) ))]).
code(mixed_own/3, [
    (x_mixed_own(U, K, N) :- append(R, [T|Ns], U), reverse(R, P),
        (   T = g(O, Is, _) -> x_listed(O, Is, P, body, W), ( W == enum, K == type, x_enumerator(Is, N) -> true ; W == enum, memberchk(K, [type, enumerator]) -> x_mixed(Is, [], own, P, K, N) ; W == class, K == type, x_defines(U, N) -> x_mixed(Is, [], own_class, P, K, N) ; x_mixed_list(W, Is, P, K, N) )
        ;   T = leaf(_, W, _), ( memberchk(W, [throw, '__func__', '__FUNCTION__']) ; W == N, P = [leaf(_, D, _)|_], memberchk(D, ['::', '->']) ), x_mixed_at(T, P, Ns, own, [], K, N) ), !)]).
code(mixed/6, [
    (x_mixed([G|Ns], P, W, B, K, N) :- G = g(O, Is, _), !, ( ( x_listed(O, Is, P, W, W1), x_outside(P, W, B, Q), x_mixed_list(W1, Is, Q, K, N) ; memberchk(W, [class, own_class]), x_core_name(G, P, N) ) -> true ; x_mixed(Ns, [G|P], W, B, K, N) )),
    (x_mixed([T|Ns], P, W, B, K, N) :- ( x_mixed_at(T, P, Ns, W, B, K, N) -> true ; x_nearer(T, P, P1), x_mixed(Ns, P1, W, B, K, N) ))]).
%% the declarator's name that stands in ( ), as in `int (* N)(int)'
code(core_name/3, [
    (x_core_name(g(leaf(_, '(', _), Is, _), P, N) :- x_stars(Is, S, [leaf(name, N, _)|I1]), ( I1 == [] ; I1 = [g(_, _, _)|_] ), ( S \== [] -> true ; x_type_before(P) ), !)]).
code(mixed_list/5, [
    (x_mixed_list(attribute, Is, _, _, N) :- !, x_mentions(Is, N), !),
    (x_mixed_list(class, Is, P, _, N) :- x_has_base(P), x_mentions(Is, N), !),
    (x_mixed_list(W, Is, P, K, N) :- x_mixed(Is, [], W, P, K, N))]).
code(mixed_at/7, [
    (x_mixed_at(leaf(_, using, _), _, Ns, W, _, K, N) :- ( Ns = [leaf(_, X, _)|_], memberchk(X, [namespace, enum]) ; x_brings(Ns, N) ; x_an_alias([leaf(keyword, using, 0)|Ns], N, _), ( K \== type ; W == class ) ), !),
    (x_mixed_at(leaf(_, W, _), _, Ns, _, _, _, N) :- memberchk(W, [static, thread_local, '__thread', '_Thread_local']), append(H, [leaf(_, E, _)|_], Ns), memberchk(E, [';', '=']), !, x_mentions(H, N), !),
    (x_mixed_at(leaf(_, extern, _), _, Ns, _, _, _, N) :- append(H, [leaf(_, ';', _)|_], Ns), !, x_mentions(H, N), !),
    (x_mixed_at(leaf(_, W, _), _, _, _, _, type, _) :- memberchk(W, [throw, '__func__', '__FUNCTION__'])),
    (x_mixed_at(T, _, _, _, _, _, _) :- x_a_line(T)),
    (x_mixed_at(leaf(name, N, _), [leaf(_, D, _)|_], [leaf(_, '::', _)|_], _, _, type, N) :- memberchk(D, ['.', '->']), !),
    (x_mixed_at(leaf(name, N, _), [leaf(_, '::', _)|P], _, _, _, enumerator, N) :- !, \+ ( P == [] ; P = [leaf(name, S, _)|_] -> nb_getval('$x_spaces', Ss), memberchk(S, Ss) ; P = [leaf(_, S1, _)|_], S1 \== '>' )),
    (x_mixed_at(leaf(name, N, _), [leaf(_, '~', _), leaf(_, D, _)|_], _, _, _, type, N) :- memberchk(D, ['.', '->', '::']), !),
    (x_mixed_at(leaf(name, N, _), [leaf(_, '->', _)|P], _, _, _, K, N) :- ( K == type ; x_trailing(P) ), !),
    (x_mixed_at(leaf(name, N, _), P, _, _, _, type, N) :- x_class_key(P, 0, H, _, _), member(leaf(_, ':', _), H), nb_getval('$x_paths', Ps), memberchk(N, Ps), !),
    (x_mixed_at(leaf(name, N, _), P, Ns, W, B, K, N) :- x_by_no_path(P), x_no_attribute(P, P1), x_mixed_name(P1, Ns, W, B, K), !)]).
%% what stands before a `->' is a list of parameters, so a type follows
code(trailing/1, [
    (x_trailing([T|P]) :- T = leaf(_, W, _), memberchk(W, [const, volatile, mutable, noexcept, constexpr, consteval, static, '&', '&&', override, final]), !, x_trailing(P)),
    (x_trailing([g(leaf(_, B, _), _, _)|P]) :- ( P = [leaf(_, W, _)|P1], ( W == noexcept ; x_takes_words(W) ) -> x_trailing(P1) ; B == '[' -> \+ x_subscript(P) ; B == '(', ( P = [g(leaf(_, '[', _), _, _)|P2], \+ x_subscript(P2) ; append(H, [leaf(_, auto, _)|_], P), \+ member(leaf(_, '=', _), H) ) ), !)]).
code(mixed_name/5, [
    (x_mixed_name(P, Ns, own_class, B, K) :- !, x_new_at(P, Ns, class, B, K), \+ ( Ns = [g(leaf(_, '(', _), _, _)|_], ( P == [] ; P = [G|_], G = g(_, _, _) ; P = [leaf(_, W, _)|_], memberchk(W, [explicit, constexpr, inline, consteval, '~', ':', virtual]) ) )),
    (x_mixed_name(P, Ns, W, B, K) :- memberchk(W, [class, enum]), x_new_at(P, Ns, W, B, K)),
    (x_mixed_name(P, [leaf(_, ':', _)|_], W, _, _) :- ( W == body -> \+ member(leaf(_, '?', _), P), \+ P = [leaf(_, case, _)|_] ; W == values, ( P == [] ; P = [leaf(_, ',', _)|_] ) ), !),
    (x_mixed_name([leaf(_, T, _)|_], _, _, _, _) :- memberchk(T, [goto, namespace])),
    (x_mixed_name([leaf(_, '&&', _)|P], _, _, _, _) :- \+ P = [g(_, _, _)|_], \+ ( P = [leaf(K, W, _)|_], ( \+ memberchk(K, [kind(keyword), kind(mark)]) ; memberchk(W, [this, true, false, nullptr]) ; x_type_word(W) ) )),
    (x_mixed_name([leaf(_, '&&', _), g(leaf(_, '(', _), Is, _)|_], _, _, _, _) :- last(Is, L), ( L = leaf(_, '*', _) ; x_a_type(L) )),
    (x_mixed_name([leaf(name, F, _)|_], _, _, _, _) :- nb_current('$x_function_types', Fs), memberchk(F, Fs)),
    (x_mixed_name(P, _, _, _, K) :- K \== type, x_has_base(P)),
    (x_mixed_name([leaf(K0, _, _)|_], _, _, _, _) :- \+ memberchk(K0, [kind(name), kind(keyword), kind(mark)])),
    (x_mixed_name([leaf(_, T, _)|_], Ns, _, _, K) :- K \== type, memberchk(T, [struct, class, union, enum, typename]), ( Ns == [] ; Ns = [X|_], ( X = g(leaf(_, '{', _), _, _) ; X = leaf(_, E, _), memberchk(E, [':', ';', final, ',', '>', '=']) ) )),
    (x_mixed_name(P, Ns, W, B, K) :- K \== type, ( member(leaf(_, typedef, _), P) ; W == round, member(leaf(_, typedef, _), B) ), x_new_at(P, Ns, W, B, K)),
    (x_mixed_name(P, [g(leaf(_, '(', _), Ps, _)|_], W, B, K) :- W \== own, x_new_at(P, [g(leaf(mark, '(', 0), [], none)], W, B, K), \+ x_value_list(Ps, values))]).

%% where a rule has its place, what its variables hold (same_learn.pl asks its tests there); in no compiler's code
code(note/2, [
    (x_note(E, Xs) :- nb_getval('$x_noted', L), nb_setval('$x_noted', [note(E, Xs)|L]))]).
%% the program declares an N at two places at least
code(said_twice/1, [
    (x_said_twice(N) :- nb_getval('$x_twice', Ds), memberchk(N, Ds))]).
%% the units have this word, or these words have it
code(says/2, [
    (x_says(Us, W) :- member(U, Us), x_says_here(U, W), !)]).
code(says_here/2, [
    (x_says_here(Ns, W) :- x_list_in(Ns, L), ( member(leaf(_, W, _), L) ; member(g(leaf(_, W, _), _, _), L) ), !)]).

%% a function that other units may have too, in a program that can put a local type's name into a symbol: a template or a lambda
%% may take it, or a local class's function. There `enum E' counts as one more E, and the symbols of the types after it have
%% another number
code(in_symbols/2, [
    (x_in_symbols(Us, Out) :- memberchk(vague(yes), Out), ( nb_getval('$x_generic', yes) -> true ; member(U, Us), x_list_in(U, L), append(_, [leaf(_, K, _)|R], L), memberchk(K, [struct, class, union]), member(g(leaf(_, '{', _), _, _), R) ), !)]).
code(find_generic/1, [
    (x_find_generic(Ns) :- ( ( x_list_in(Ns, L), member(leaf(_, template, _), L) ; x_lambda_in(Ns, _) ) -> G = yes ; G = no ), nb_setval('$x_generic', G))]).
%% no other unit of the list declares an N, as a type or as an object, and no `using enum' may bring one (own(enum))
code(once_here/3, [
    (x_once_here(Us, N, Out) :- \+ x_is_own(N, Out), \+ x_is_own(enum, Out), \+ ( member(V0, Us), x_unled(V0, [leaf(_, using, _), leaf(_, enum, _)|_]) ), \+ x_a_template_name(N), \+ ( member(V, Us), x_declared(V, N) ))]).
%% a name's scope begins after its declarator, an enumerator's after its value: an N there is the one outside, and so is the
%% type of `N N;'
code(names_outer/2, [
    (x_names_outer(U, N) :- x_before_own(U, N), !),
    (x_names_outer(U, N) :- ( append(H, [leaf(name, N, _)|_], U) -> \+ member(leaf(_, '=', _), H), x_mentions(H, N) ), !),
    (x_names_outer(U, N) :- ( append(H, [leaf(_, E, _)|_], U), memberchk(E, ['=', ';', ',']) -> true ; H = U ), append(_, [leaf(name, N, _)|R], H), member(leaf(name, N, _), R)),
    (x_names_outer(U, N) :- append(_, [leaf(name, N, _)|R], U), x_in_dimensions(R, N)),
    (x_names_outer(U0, N) :- x_unled(U0, U), x_an_alias(U, N, R), x_mentions(R, N)),
    (x_names_outer(U, N) :- ( append(H, [leaf(_, E, _)|_], U), memberchk(E, ['=', ';']) -> true ; H = U ), member(g(leaf(_, '(', _), Is, _), H), x_stars(Is, _, [leaf(name, N, _)|_]), x_many(H, N), !),
    (x_names_outer(U, N) :- append(_, [leaf(_, enum, _)|R], U), member(g(leaf(_, '{', _), Is, _), R), append(P, [leaf(name, N, _)|Q], Is), ( x_mentions(P, N) ; Q = [leaf(_, '=', _)|V], x_element(V, E, _), x_mentions(E, N) ))]).
code(before_own/2, [
    (x_before_own(U0, N) :- x_unled(U0, U1), x_no_template(U1, U), x_specifiers(U, no, T, R), x_declarators(R, T, Ds), memberchk(d(N, _, _), Ds), ( x_bare_in(T, N) -> true ; x_before_own_(R, T, N) ), !),
    (x_before_own_(R, T, N) :- x_a_declarator(R, T, d(N1, _, _), Q), N1 \== N, Q = [leaf(_, ',', _)|Q1], append(E, [_|Q1], R), ( x_bare_in(E, N) -> true ; x_before_own_(Q1, T, N) ))]).
%% an N at any depth that no path names
code(bare_in/2, [
    (x_bare_in(Ns, N) :- append(P, [leaf(name, N, _)|_], Ns), \+ last(P, leaf(_, '::', _))),
    (x_bare_in(Ns, N) :- member(g(_, Is, _), Ns), x_bare_in(Is, N))]).
code(many/2, [
    (x_many(Ns, N) :- findall(x, x_bare_in(Ns, N), [_, _|_]))]).
%% an N in a loop's head that is not the loop's own: beside it in its declaration, or behind the `:'
code(outer_in_head/2, [
    (x_outer_in_head(g(_, H, _), N) :- append(I, [leaf(_, S, _)|R], H), memberchk(S, [';', ':']), !, ( x_many(I, N) ; S == ':', x_bare_in(R, N) ), !)]).
code(in_dimensions/2, [
    (x_in_dimensions([g(leaf(_, '[', _), Is, _)|R], N) :- ( x_mentions(Is, N) ; x_in_dimensions(R, N) ), !)]).
code(mentions/2, [
    (x_mentions(Is, N) :- member(leaf(name, N, _), Is)),
    (x_mentions(Is, N) :- member(g(_, Js, _), Is), x_mentions(Js, N))]).

%% U defines a type N, some object is an N too, and an N stands bare in the units after: which of the two it is, C and C++
%% do not agree (C 6.2.3)
code(two_kinds/3, [
    (x_two_kinds(U, Us, N) :- append(_, [leaf(_, K, _), leaf(name, N, _)|R], U), memberchk(K, [enum, struct, union, class]), member(g(leaf(_, '{', _), _, _), R), nb_getval('$x_things', Ts), memberchk(N, Ts), nb_setval('$x_tag', none), member(V, Us), x_says(V, [], N), !)]).
%% ... in C a tag is one name and a typedef another: where U makes one of them, the other is not U's
code(two_sorts/3, [
    (x_two_sorts(U, Us, N) :- \+ x_cpp, ( x_tag_of(U, N) -> Y = yes ; Y = no ), member(V, [U|Us]), x_list_in(V, L), append(H, [leaf(name, N, _)|_], L), reverse(H, P0), x_by_no_path(P0), x_no_attribute(P0, P), ( P = [leaf(_, K, _)|_], memberchk(K, [struct, union, enum]) -> Z = yes ; Z = no ), Y \== Z, !)]).
code(either_type/4, [
    (x_either_type(U, Us, N, K) :- \+ ( K == type, x_two_sorts(U, Us, N) ))]).
code(cpp/0, [
    x_cpp]).
%% an object, a function or a parameter of the program is an N, a template's parameter or a lambda's capture too
code(a_thing/1, [
    (x_a_thing(N) :- ( nb_getval('$x_things', Ts), memberchk(N, Ts) ; nb_getval('$x_parameters', Ps), memberchk(N, Ps) ), !)]).
%% ... or an enumerator: a type by that name is said after its key there
code(a_rival/1, [
    (x_a_rival(N) :- ( x_a_thing(N) ; x_an_enumerator(N) ), !)]).
code(find_things/1, [
    (x_find_things(Ns) :- findall(N, x_thing_of(Ns, N), Ts0), sort(Ts0, Ts), nb_setval('$x_things', Ts))]).
code(thing_of/2, [
    (x_thing_of(Ns, N) :- x_units(Ns, Us), member(U, Us), x_declaration(U, T, Ds), \+ member(leaf(_, typedef, _), T), member(d(N, How, _), Ds), How \== path),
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
    (x_declarator_([T|R], P, N) :- T = leaf(K, W, _), K == kind(name), \+ x_reserved(W), x_typed(P), R = [X|_], ( X = g(_, _, _) ; X = leaf(_, E, _), memberchk(E, [';', '=', ',', ':', '__attribute__', '__attribute', '__asm__', asm]) ), N = W),
    (x_declarator_([g(leaf(_, '(', _), [leaf(name, N, _)], _), X|_], P, N) :- x_typed(P), X = leaf(_, E, _), memberchk(E, [';', '=', ',']), \+ x_reserved(N)),
    (x_declarator_([G, X|_], P, N) :- G = g(leaf(_, '(', _), [leaf(_, A, _)|Is], _), memberchk(A, ['&', '&&', '*']), x_typed(P), X = g(_, _, _), last(Is, leaf(name, N, _))),
    (x_declarator_([T|R], _, N) :- x_declarator_(R, T, N))]).
%% a word of the compiler's own, `__attribute__' or `_BitInt': no name that a program declares ([lex.name]/3, C 7.1.3)
code(reserved/1, [
    (x_reserved(W) :- atom(W), ( sub_atom(W, 0, 2, _, '__') ; sub_atom(W, 0, 1, _, '_'), sub_atom(W, 1, 1, _, C), C @>= 'A', C @=< 'Z' ), !)]).
%% As and then R1 are R, where R1 is known for its end
code(cut_off/3, [
    (x_cut_off(As, R1, R) :- append(As, R1, R), !)]).
%% to the end of a template's arguments
code(angle/4, [
    (x_angle([T, leaf(_, '<', _)|R], D, G, R1) :- ( T = leaf(K, W, _), ( \+ memberchk(K, [kind(name), kind(keyword), kind(mark)]) ; K == kind(name), x_compared(W) ) ; T = g(leaf(_, '(', _), _, _) ), !, x_angle(R, D, G, R1)),
    (x_angle([leaf(_, operator, _), leaf(_, O, _)|R], D, G, R1) :- memberchk(O, ['<', '>', '<<', '>>', '<=', '>=', '<=>']), !, x_angle(R, D, G, R1)),
    (x_angle([T|R], D, G, R1) :- \+ T = leaf(_, ';', _), ( T = leaf(_, '<', _) -> E is D + 1 ; T = leaf(_, '>', _) -> E is D - 1 ; T = leaf(_, '>>', _) -> E is D - 2 ; E = D ), ( E =< 0 -> G = T, R1 = R ; x_angle(R, E, G, R1) ))]).
code(typed/1, [
    x_typed(g(leaf(_, '{', _), _, _)),
    (x_typed(leaf(K, P, _)) :- ( K == kind(keyword), \+ memberchk(P, [return, goto, new, delete, throw, case, sizeof, enum, struct, union, class, namespace, using]) ; K == kind(name) ; memberchk(P, ['*', '&', '&&', '>', ',']) ), !)]).
%% what stands after the word `enum' up to its list: a name or a path, attributes, a type after `:'
code(enum_list/2, [
    (x_enum_list(R, Is) :- append(H, [g(leaf(_, '{', _), Is, _)|_], R), !, reverse(H, H0), x_name_part(H0, H1), x_plain_head(H1), \+ member(leaf(_, ',', _), H), ( append(H2, [leaf(_, ':', _)|_], H) -> true ; H2 = H ), x_own_words(H2, Ns), ( Ns == [] ; Ns = [_] ), !)]).
code(enumerator/2, [
    (x_enumerator([leaf(name, N0, _)|R], N) :- ( N = N0 ; x_past_value(R, Q), x_enumerator(Q, N) ))]).
%% what follows a value's `,': one between a template's < and > is none
code(past_value/2, [
    (x_past_value([leaf(_, ',', _)|R], R) :- !),
    (x_past_value([leaf(name, X, _), leaf(_, '<', _)|R], Q) :- \+ x_compared(X), x_arguments(R, R1), !, x_past_value(R1, Q)),
    (x_past_value([_|R], Q) :- x_past_value(R, Q))]).
%% in a value, a template's arguments up to their `>': no name and no number follows that, as one does in `a < b, c > d'
code(arguments/2, [
    (x_arguments(R, R1) :- x_angle(R, 1, _, R1), \+ R1 = [leaf(name, _, _)|_], \+ R1 = [leaf(number, _, _)|_])]).

%% a name hides another: a path names it in the units after; or a list around declares it; or the program declares it
%% at two places
code(hides/3, [
    (x_hides(Us, N, Out) :- ( x_path_in(Us, N) ; memberchk(N, Out) ), !)]).
%% a reference that is declared as N and bound to what a path names by N: `T & v = n::v;'
code(own_path/2, [
    (x_own_path(Us, N) :- member(U, Us), ( x_own_path_in(U, N) ; member(g(leaf(_, '(', _), Is, _), U), x_own_path_in(Is, N) ), !)]).
code(own_path_in/2, [
    (x_own_path_in(U, N) :- append(_, [leaf(_, A, _), leaf(name, N, _), X|R], U), memberchk(A, ['&', '&&']), ( X = leaf(_, '=', _) -> x_element(R, E, _) ; X = g(leaf(_, B, _), E, _), memberchk(B, ['(', '{']) ), x_path_of(E, N)),
    (x_own_path_in(U, N) :- append(_, [g(leaf(_, '(', _), [leaf(_, A, _), leaf(name, N, _)], _), _, leaf(_, '=', _)|R], U), memberchk(A, ['&', '&&']), x_element(R, E, _), x_path_of(E, N))]).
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
%% namespace A has none. Such a text is no program, or the name is a header's, which is not read here: what it names stays as it
%% is
code(lost_path/1, [
    (x_lost_path(N) :- nb_getval('$x_lost', Ls), memberchk(N, Ls))]).
code(find_lost_paths/1, [
    (x_find_lost_paths(Ns) :-
        findall(A-N, x_path_to(Ns, none, A, N), Ps0), sort(Ps0, Ps),
        ( Ps == [] -> Ls = [] ; findall(A, member(A-_, Ps), As0), sort(As0, As), findall(D, ( member(A, As), x_scope_name(Ns, A, D) ), Ds0), sort(Ds0, Ds), findall(N, ( member(A-N, Ps), memberchk(space(A), Ds), \+ memberchk(A-N, Ds) ), Ls) ),
        nb_setval('$x_lost', Ls))]).
%% N stands behind the name of something that is no namespace of the program the names inside of classes with a base, and those
%% of bases that are not alone: asked of the program once, before a walk for one name
code(find_derived/1, [
    (x_find_derived(Ns) :- findall(N, ( x_list_in(Ns, L), x_braced(L, [], P, Is), x_has_base(P), x_list_in(Is, L1), member(leaf(name, N, _), L1) ), Ds0), sort(Ds0, Ds), nb_setval('$x_derived', Ds),
        findall(T, ( x_list_in(Ns, L), x_braced(L, [], P, _), reverse(P, H), append(_, [leaf(_, ':', _)|Bs], H), \+ \+ member(leaf(_, ',', _), Bs), member(leaf(name, T, _), Bs) ), Ts0), sort(Ts0, Ts), nb_setval('$x_some_bases', Ts))]).
%% each list in { } of a list, with what stands before it since the last `;' or `}', the nearest first
code(braced/4, [
    (x_braced([T|R], P, Q, Is) :-
        (   T = g(leaf(_, '{', _), Js, _) -> ( Q = P, Is = Js ; x_braced(R, [], Q, Is) )
        ;   T = leaf(_, ';', _) -> x_braced(R, [], Q, Is)
        ;   x_braced(R, [T|P], Q, Is) ))]).
%% T is one of several bases of a class, wherever that stands: some compilers do not run the other ones' constructors where the
%% first has none
code(one_of_bases/1, [
    (x_one_of_bases(T) :- nb_getval('$x_some_bases', Ts), memberchk(T, Ts), !)]).
code(member_path/1, [
    (x_member_path(N) :- nb_getval('$x_program', Ns), x_list_in(Ns, L), append(_, [leaf(_, '::', _), leaf(_, '~', _), leaf(name, N, _)|_], L), !),
    (x_member_path(N) :- nb_getval('$x_program', Ns), x_list_in(Ns, L), append(P, [leaf(_, '::', _), leaf(name, N, _)|_], L), last(P, Q), ( Q = leaf(name, A, _) -> \+ ( x_list_in(Ns, L2), append(_, [leaf(_, namespace, _), leaf(name, A, _)|_], L2) ) ; Q = g(_, _, _) ; Q = leaf(_, W, _), memberchk(W, ['>', '>>']) ), !)]).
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

%% N is M wherever it stands bare; behind a class's key, and before `::', only where it is a type
code(renamed/6, [
    x_renamed([], _, _, _, _, []),
    (x_renamed([G|Ns], P, K, N, M, [g(O, Js, C)|Ms]) :- G = g(O, Is, C), !, x_renamed(Is, [], K, N, M, Js), x_renamed(Ns, [G|P], K, N, M, Ms)),
    (x_renamed([T|Ns], P, K, N, M, [T1|Ms]) :- T = leaf(K0, W, L), ( W == N, x_by_no_path(P), ( K == type -> true ; x_no_attribute(P, P1), \+ ( P1 = [leaf(_, W1, _)|_], memberchk(W1, [struct, class, union, enum]) ), \+ Ns = [leaf(_, '::', _)|_] ) -> T1 = leaf(K0, M, L) ; T1 = T ), x_renamed(Ns, [T|P], K, N, M, Ms))]).
%% a using-declaration, from behind its word: it names an N by a path
code(brings/2, [
    (x_brings(Ns, N) :- append(H, [leaf(_, ';', _)|_], Ns), !, \+ member(leaf(_, '=', _), H), append(_, [leaf(_, '::', _), leaf(name, N, _)|R], H), ( R == [] ; R = [leaf(_, W, _)|_], memberchk(W, [',', '...']) ), !)]).
code(renamed_units/5, [
    x_renamed_units([], _, _, _, []),
    (x_renamed_units([U|Us], K, N, M, [V|Vs]) :- x_renamed(U, [], K, N, M, V), x_renamed_units(Us, K, N, M, Vs))]).
code(nearer/3, [
    (x_nearer(T, P, P1) :- ( T = leaf(_, ';', _) -> P1 = [] ; P1 = [T|P] ))]).
%% no member, no label; after struct and its like, and before `::', only where N is a type
code(bare/3, [
    (x_bare(P, N, Ns) :- \+ ( P = [leaf(_, W, _)|_], ( memberchk(W, ['::', '.', '->', goto]) ; memberchk(W, [struct, class, union, enum]), \+ nb_getval('$x_tag', N) ) ), \+ ( Ns = [leaf(_, '::', _)|_], \+ nb_getval('$x_tag', N) ), \+ ( P == [], Ns = [leaf(_, ':', _)|_] ))]).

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
    (x_holds(P, G, Ns, Ds, S, Q) :- G = g(leaf(_, '(', _), Is, _), x_parameters(G, Ds), Ds \== [], \+ x_initializing(P, Ns), ( x_to_body(Ns, S, Q) -> true ; S = [], Q = Ns, ( Is = [leaf(keyword, _, _)|_] ; P = [leaf(name, _, _), T|_], x_typed(T), \+ member(leaf(_, '=', _), P) ) ), !),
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
    (x_object_in(Is, Js, Ms) :- x_units(Is, Us), append(P, [U|Q], Us), append(A, [leaf(K, union, L), g(O, B, C), E], U), O = leaf(_, '{', _), E = leaf(_, ';', _), x_has(A, static), \+ x_has(A, const), !,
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

%% ---- is each place of a name read? --------------------------------------------------------------------

%% The reading above says where a name is declared. Of a declaration that it does not understand it says nothing, and a rule
%% would act on that silence. So each rule that goes by a name asks this too, of every N of the program: the words right beside
%% it leave no doubt that it is only used there, or the reading has it as declared there. The second is asked by putting another
%% word in its place: what the reading says of that word it says of the place. A name with one place of neither kind is left
%% alone. This knows nothing of the rest of the reading: it says `used' where it is sure, and doubt is no use
code(clear/1, [
    (x_clear(N) :- x_places_of(N, Ys), \+ memberchk(dim, Ys))]).
%% ... and it is declared at one of them, and at no other
code(once_new/1, [
    (x_once_new(N) :- x_places_of(N, Ys), Ys == [read])]).
code(places_of/2, [
    (x_places_of(N, Ys) :- nb_getval('$x_clear', L), ( memberchk(N-Ys0, L) -> Ys = Ys0 ; nb_getval('$x_program', Ns), findall(Y, x_place(Ns, [], [], file, [], none, N, Y), Ys), nb_setval('$x_clear', [N-Ys|L]) ))]).
%% ... with the names that stand right before another name somewhere, as a type does, and the classes and enumerations by their
%% names
code(find_program/1, [
    (x_find_program(Ns) :- nb_setval('$x_program', Ns), nb_setval('$x_clear', []),
        findall(X, ( x_list_in(Ns, L1), append(_, [leaf(name, X, _), leaf(name, _, _)|_], L1) ), Xs0), sort(Xs0, Xs), nb_setval('$x_before_names', Xs),
        findall(T, ( x_list_in(Ns, L2), append(_, [leaf(_, K, _)|R0], L2), memberchk(K, [struct, union, class, enum]), x_unled(R0, R1), ( R1 = [leaf(_, K1, _)|R2], memberchk(K1, [class, struct]) -> true ; R2 = R1 ), R2 = [leaf(name, T, _), E|_], ( E = g(leaf(_, '{', _), _, _) ; E = leaf(_, W, _), memberchk(W, [';', ':', final]) ) ), Ts0), sort(Ts0, Ts), nb_setval('$x_tags', Ts))]).
%% each place of N in the list that is not surely a use: read, where the reading has it as declared, or dim. H the nodes before
%% it, the nearest first, P those since the last `;', W what the list is, B what stands before its bracket, and Up the list that
%% it stands in
code(place/8, [
    (x_place([T|_Ns], H, P, W, B, Up, N, Y) :- T = g(O, Is, C), \+ \+ x_mentions(Is, N), ( x_listed(O, Is, P, W, W0), \+ ( W0 == values, \+ x_no_statement(Is) ) -> W1 = W0 ; W1 = class ), x_outside(P, W, B, Q), x_place(Is, [], [], W1, Q, up(H, O, C, _Ns, W, B, Up), N, Y)),
    (x_place([T|Ns], H, P, W, B, Up, N, Y) :- T = leaf(name, N, _), \+ x_only_used(N, P, Ns, W, B), ( x_read_there(H, Ns, W, B, Up) -> Y = read ; Y = dim )),
    (x_place([T|Ns], H, P, W, B, Up, N, Y) :- ( x_nearer(T, P, P1) -> x_place(Ns, [T|H], P1, W, B, Up, N, Y) ))]).
%% what stands before a list in ( ), where nothing stands before it in another: `T ((n))' is `T (n)'
code(outside/4, [
    (x_outside(P, W, B, Q) :- ( P == [], W == round -> Q = B ; Q = P ))]).
code(read_there/5, [
    %% an enumerator of `enum class' is declared as well, though no name around its list finds it
    (x_read_there(H, _, enum, _, _) :- ( H == [] ; H = [leaf(_, ',', _)|_] ), !),
    (x_read_there(H, Ns, W, _, Up) :- reverse(H, F), append(F, [leaf(name, '#', 0)|Ns], L), x_read_in(L, W, Up, 4), !)]).
code(read_in/4, [
    (x_read_in(L, W, _, _) :- x_says_new(L, W)),
    (x_read_in(L, W, up(H, O, C, Ns, W1, _, Up), K) :- K > 0, memberchk(W, [round, square, enum]), K1 is K - 1, reverse(H, F), append(F, [g(O, L, C)|Ns], L1), x_read_in(L1, W1, Up, K1))]).
code(says_new/2, [
    (x_says_new(L, W) :-
        (   W == round -> ( x_params(L, Ds), memberchk('#', Ds) ; x_for_names(g(none, L, none), Ds1), memberchk('#', Ds1) )
        ;   W == square -> append(_, [leaf(name, '#', _), leaf(_, '=', _)|_], L)
        ;   x_units(L, Us), member(U, Us), x_mentions(U, '#'), ( x_declared(U, '#') ; x_unit_name(U, '#') ; x_template_name(U, '#') ) ), !)]).
%% N, with P before it, the nearest first, and Ns behind it, is surely no name that is declared there
code(only_used/5, [
    (x_only_used(_, _, _, W, _) :- memberchk(W, [values, attribute]), !),
    (x_only_used(_, _, [leaf(_, '::', _)|_], _, _) :- !),
    (x_only_used(N, P0, Ns, W, B) :- x_no_attribute(P0, P), x_used_by(P, N, Ns, W, B), !)]).
code(used_by/5, [
    (x_used_by([], _, Ns, W, B) :- !,
        (   W == round -> ( \+ ( Ns == [] ; Ns = [g(_, _, _)|_] ) -> true ; x_value_before(B) -> true ; Ns == [], x_behind_declarator(B) )
        ;   W == square -> ( Ns = [X|_], ( X = leaf(_, '=', _) ; X = g(_, _, _) ) -> B = [leaf(name, _, _)|_] ; x_subscript(B) -> true ; \+ x_binding(B) )
        ;   W == body -> \+ Ns = [leaf(_, ':', _)|_]
        ;   W \== enum )),
    %% behind an operator, a word that a value follows, a literal
    (x_used_by([leaf(K, T, _)|_], _, _, _, _) :- ( x_value_follows(T) ; \+ memberchk(K, [kind(name), kind(keyword), kind(mark)]) ), !),
    %% before what stands behind no name that is declared
    (x_used_by(P, _, [X|_], _, _) :- \+ ( P = [leaf(_, K, _)|_], memberchk(K, [struct, class, union, enum, typename, namespace, concept, using, goto]) ), x_no_declarator(X), !),
    (x_used_by([leaf(_, ',', _)|P], _, Ns, W, B) :- !, x_used_by_comma(P, Ns, W, B)),
    (x_used_by([leaf(_, S, _)|P0], _, Ns, W, B) :- memberchk(S, ['*', '&', '&&']), !, x_behind_stars(P0, P), x_used_star(P, Ns, W, B)),
    (x_used_by([g(leaf(_, '(', _), _, _)|P], _, _, _, _) :- !, x_value_bracket(P)),
    %% `struct N x', where the program has a struct N
    (x_used_by([leaf(_, K, _)|_], N, [X|_], _, _) :- memberchk(K, [struct, class, union, enum]), nb_getval('$x_tags', Ts), memberchk(N, Ts), \+ X = g(leaf(_, '{', _), _, _), \+ ( X = leaf(_, E, _), memberchk(E, [':', ';', ',', '>', '=', final, '...']) ))]).
%% `T (*f)(N)': behind a declarator in ( ) stands a list of types, or a value
code(behind_declarator/1, [
    (x_behind_declarator([g(leaf(_, '(', _), [leaf(_, S, _)|_], _), X|_]) :- memberchk(S, ['*', '&', '&&']), X = leaf(_, W, _), ( memberchk(W, ['*', '&', '>', const, volatile]) -> true ; x_a_type(X) ), !)]).
code(value_follows/1, [
    (x_value_follows(T) :- memberchk(T, ['::', '.', '->', '~', '=', '+', '-', '/', '%', '^', '|', '!', '==', '!=', '<=', '>=', '<=>', '<<', '+=', '-=', '*=', '/=', '%=', '&=', '|=', '^=', '<<=', '>>=', '||', '++', '--', '?', ':', '<', return, throw, sizeof, alignof, '_Alignof', '__alignof__', new, delete, case, else, do, co_return, co_await, co_yield, not, operator]))]).
%% behind a declarator's name stands one of `= , ; : ( ) [ { >', an attribute, the end, and nothing else
code(no_declarator/1, [
    (x_no_declarator(leaf(K, E, _)) :- ( K == kind(mark) -> memberchk(E, ['+', '-', '*', '/', '%', '&', '&&', '|', '||', '^', '.', '->', '++', '--', '?', '==', '!=', '<=', '>=', '<=>', '<<', '+=', '-=', '*=', '/=', '%=', '&=', '|=', '^=', '<<=', '>>=', '<', '...', '!', '~']) ; \+ memberchk(E, [asm, '__asm__', '__asm', '__attribute__', '__attribute', '__declspec', alignas, '_Alignas', final, override, requires, '=', ',', ';', ':', ')', '>', '>>', ']', '}', '#']) ))]).
code(used_by_comma/4, [
    (x_used_by_comma(P, Ns, W, B) :-
        (   ( W == values ; Ns = [leaf(_, '>', _)|_] ) -> true
        ;   W == round, \+ x_statement_head(B) -> true
        ;   W == square -> B = [leaf(name, _, _)|_], \+ Ns = [leaf(_, '=', _)|_]
        ;   W \== enum, x_among_arguments(P, Ns) -> true
        ;   memberchk(W, [body, round]), x_sure_expression(P) ))]).
code(statement_head/1, [
    (x_statement_head([leaf(_, K, _)|_]) :- memberchk(K, [for, if, while, switch, constexpr]))]).
%% ... behind a `*' or its like, with P before that
code(used_star/4, [
    (x_used_star([], Ns, W, B) :- !, ( W == body -> true ; W == round -> x_value_before(B) ; W == square, \+ ( Ns = [X|_], ( X = leaf(_, '=', _) ; X = g(_, _, _) ) ) )),
    (x_used_star([leaf(K, T, _)|P], Ns, W, B) :- !,
        (   T \== '::', x_value_follows(T) -> true
        ;   \+ memberchk(K, [kind(name), kind(keyword), kind(mark)]) -> true
        ;   T == ',' -> x_used_by_comma(P, Ns, W, B)
        ;   K == kind(name), ( P = [leaf(_, D, _)|_], memberchk(D, ['.', '->']) -> true ; x_sure_object(T) ) )),
    (x_used_star([g(leaf(_, '(', _), _, _)|P], _, _, _) :- !, ( P = [leaf(name, F, _)|_] -> x_sure_object(F) ; x_value_bracket(P) )),
    (x_used_star([g(leaf(_, '[', _), _, _), leaf(name, _, _)|_], _, _, _))]).
%% P stands before a list in ( ) behind which a value follows: a cast, or the head of a statement
code(value_bracket/1, [
    x_value_bracket([]),
    (x_value_bracket([g(leaf(_, '(', _), _, _)|P]) :- !, x_value_bracket(P)),
    (x_value_bracket([leaf(K, T, _)|P]) :- ( x_value_follows(T) ; memberchk(T, [if, while, for, switch, ',', '*', '&', '&&']) ; T == constexpr, P = [leaf(_, if, _)|_] ; \+ memberchk(K, [kind(name), kind(keyword), kind(mark)]) ), !)]).
%% B stands before a list in ( ) that has one thing in it, and that is a value: no declarator's name in brackets
code(value_before/1, [
    (x_value_before([leaf(K, T, _)|P]) :- !,
        (   x_value_follows(T) -> true
        ;   memberchk(T, [if, while, for, switch, decltype, typeof, '__typeof__', noexcept, typeid, static_assert, '_Static_assert', alignas, '_Alignas']) -> true
        ;   T == '>' -> append(A, [leaf(_, C, _)|_], P), memberchk(C, [static_cast, dynamic_cast, reinterpret_cast, const_cast]), last(A, leaf(_, '<', _))
        ;   K == kind(name), ( x_sure_object(T) -> true ; sub_atom(T, 0, _, _, '__builtin_') ) )),
    (x_value_before([g(leaf(_, '(', _), _, _)|P]) :- !, ( P = [leaf(name, F, _)|_] -> x_sure_object(F) ; x_value_bracket(P) )),
    (x_value_before([g(leaf(_, '[', _), _, _), leaf(name, _, _)|_]))]).
%% the program has it as an object or a function, and it stands nowhere as a type does: a header's type may have the name of an
%% object elsewhere
code(sure_object/1, [
    (x_sure_object(X) :- ( nb_getval('$x_objects', Os), memberchk(X, Os) ; nb_getval('$x_functions', Fs), memberchk(X, Fs) ), \+ x_a_type(leaf(name, X, 0)), nb_getval('$x_before_names', Bs), \+ memberchk(X, Bs), !)]).
code(binding/1, [
    (x_binding(B) :- x_behind_stars(B, [leaf(_, auto, _)|_]), !)]).
%% the words up to a `<' behind a name, back, and to a `>', on, are types' and names' only: no declarator stands among them
code(among_arguments/2, [
    (x_among_arguments(P, Ns) :- x_type_words(P, '<', [leaf(name, _, _)|_]), x_type_words(Ns, '>', _), !),
    (x_type_words([leaf(_, E, _)|R], E, R) :- !),
    (x_type_words([leaf(K, W, _)|R], E, Q) :- ( K == kind(name) ; memberchk(W, ['::', ',', '*', '&', '&&', '...']) ; x_type_word(W) ), !, x_type_words(R, E, Q))]).
%% the words of a statement up to a `,', the nearest first, begin an expression: no declaration begins so
code(sure_expression/1, [
    (x_sure_expression(P) :- reverse(P, F0), x_unheaded(F0, F), x_expression_begins(F), !)]).
code(unheaded/2, [
    (x_unheaded([leaf(_, K, _), g(leaf(_, '(', _), _, _)|R], F) :- memberchk(K, [if, while, for, switch]), !, x_unheaded(R, F)),
    (x_unheaded([leaf(_, if, _), leaf(_, constexpr, _), g(leaf(_, '(', _), _, _)|R], F) :- !, x_unheaded(R, F)),
    (x_unheaded([leaf(_, K, _)|R], F) :- memberchk(K, [else, do]), !, x_unheaded(R, F)),
    (x_unheaded([leaf(_, K, _)|R0], F) :- memberchk(K, [case, default]), append(_, [leaf(_, ':', _)|R], R0), !, x_unheaded(R, F)),
    (x_unheaded([leaf(name, _, _), leaf(_, ':', _)|R], F) :- !, x_unheaded(R, F)),
    (x_unheaded([g(leaf(_, '{', _), _, _)|R], F) :- !, x_unheaded(R, F)),
    (x_unheaded(R0, F) :- x_unled(R0, R), R \== R0, !, x_unheaded(R, F)),
    x_unheaded(F, F)]).
code(expression_begins/1, [
    (x_expression_begins([g(leaf(_, B, _), _, _)|_]) :- !, memberchk(B, ['(', '['])),
    (x_expression_begins([leaf(_, '::', _), X|R]) :- !, X = leaf(name, _, _), x_expression_begins([X|R])),
    (x_expression_begins([leaf(name, _, _), leaf(_, '::', _), X|R]) :- !, X = leaf(name, _, _), x_expression_begins([X|R])),
    (x_expression_begins([leaf(name, X, _)|R]) :- !,
        (   R == [] -> true
        ;   R = [leaf(_, O, _)|_] -> ( memberchk(O, ['*', '&', '&&', '<']) -> x_sure_object(X) ; x_no_declarator(leaf(mark, O, 0)) ; O == '=' )
        ;   R = [g(leaf(_, B, _), Is, _)|_], ( B \== '(' -> true ; x_sure_object(X) -> true ; x_sure_values(Is) ) )),
    (x_expression_begins([leaf(K, T, _)|_]) :- ( \+ memberchk(K, [kind(keyword), kind(mark)]) ; memberchk(T, ['*', '&', '+', '-', '!', '~', '++', '--', return, throw, delete, new, sizeof, alignof, this, true, false, nullptr, static_cast, dynamic_cast, reinterpret_cast, const_cast, typeid, co_await, co_yield, co_return, noexcept, not]) ), !)]).
%% a list in ( ) with nothing in it, a `,', a literal or an operator is no declarator in brackets
code(sure_values/1, [
    (x_sure_values(Is) :- ( Is == [] ; member(leaf(K, T, _), Is), ( \+ memberchk(K, [kind(name), kind(keyword), kind(mark)]) ; memberchk(T, [',', '+', '-', '/', '%', '==', '!=', '<=', '>=', '<<', '||', '?', '!', '.', '->', '++', '--', '|', '^', '~', new, sizeof, this, true, false, nullptr, static_cast, reinterpret_cast, const_cast, dynamic_cast]) ) ), !)]).
%% no other file is read: nobody here sees what one declares
code(alone_in_file/0, [
    (x_alone_in_file :- nb_getval('$x_lines', no))]).

%% ---- types, namespaces, paths --------------------------------------------------------------------------

%% the types the program defines or names; a type before a declarator is known by its last word
code(find_types/1, [
    (x_find_types(Ns) :- x_types_in(Ns, Ts0, []), sort(Ts0, Ts), nb_setval('$x_types', Ts)),
    x_types_in([], R, R),
    (x_types_in([g(_, Is, _)|Ns], Ts, R) :- !, x_types_in(Is, Ts, T1), x_types_in(Ns, T1, R)),
    (x_types_in([leaf(_, typename, _), leaf(name, N, _), X|Ns], [N|Ts], R) :- X = leaf(_, E, _), memberchk(E, [',', '>', '=']), !, x_types_in([X|Ns], Ts, R)),
    (x_types_in([leaf(_, K, _)|Ns0], Ts, R) :- memberchk(K, [struct, class, union, enum]), ( Ns0 = [leaf(_, K1, _)|Ns1], memberchk(K1, [class, struct]) -> true ; Ns1 = Ns0 ), x_unled(Ns1, Ns), Ns = [leaf(name, N, _)|_], !, Ts = [N|T1], x_types_in(Ns, T1, R)),
    (x_types_in(U, [N|Ts], R) :- x_an_alias(U, N, Ns), !, x_types_in(Ns, Ts, R)),
    (x_types_in([leaf(_, typedef, _)|Ns], Ts, R) :- append(H, [leaf(_, ';', _)|_], Ns), findall(N, x_typedef_name(H, N), Ms), Ms \== [], !, append(Ms, T1, Ts), x_types_in(Ns, T1, R)),
    (x_types_in([_|Ns], Ts, R) :- x_types_in(Ns, Ts, R))]).
%% each name that a typedef makes, by the words behind that word: where a declarator has its name, in ( ) or not
code(typedef_name/2, [
    (x_typedef_name(H, N) :- append(P, [leaf(name, N, _)|R], H), P \== [], \+ x_takes_words(N), \+ x_reserved(N), ( R == [] ; R = [X|_], ( X = g(_, _, _) ; X = leaf(_, W, _), ( W == ',' ; x_takes_words(W) ) ) )),
    (x_typedef_name(H, N) :- member(g(leaf(_, '(', _), Is, _), H), x_core_in(Is, _, N, _))]).
code(a_type/1, [
    (x_a_type(leaf(K, W, _)) :- ( K == kind(name) -> nb_current('$x_types', Ts), memberchk(W, Ts) ; x_type_word(W) ), !)]).
%% ... those that are a function's
code(find_function_types/1, [
    (x_find_function_types(Ns) :- findall(N, ( x_list_in(Ns, L), x_units(L, Us), member(U, Us), x_function_type(U, N) ), Fs0), sort(Fs0, Fs), nb_setval('$x_function_types', Fs))]).
code(function_type/2, [
    (x_function_type(U, N) :- U = [leaf(_, typedef, _)|_], x_declaration(U, _, Ds), member(d(N, function, _), Ds)),
    (x_function_type(U, N) :- x_an_alias(U, N, R), append(_, [X, G, leaf(_, ';', _)], R), G = g(leaf(_, '(', _), _, _), \+ X = g(_, _, _))]).
code(type_last/1, [
    (x_type_last(A) :- last(A, T), x_a_type(T), !)]).
%% a name that the program declares and that is no type, alone or at a path's end
code(find_objects/1, [
    %% (a `<' behind an object is no bracket: with `<' in the program its objects are asked for again once they are known)
    (x_find_objects(Ns) :- nb_setval('$x_objects', []), x_objects_of(Ns), ( x_list_in(Ns, L), member(leaf(_, '<', _), L) -> x_objects_of(Ns) ; true ))]).
code(objects_of/1, [
    (x_objects_of(Ns) :- findall(N, ( x_thing_of(Ns, N) ; x_list_in(Ns, L), append(_, [leaf(_, enum, _)|R], L), x_enum_list(R, Is), x_enumerator(Is, N) ; x_round(Ns, G), x_parameters(G, Ps), member(N, Ps) ), Ds0), sort(Ds0, Ds), nb_setval('$x_objects', Ds))]).
code(an_object/1, [
    (x_an_object(E) :- last(E, leaf(name, N, _)), \+ ( member(T, E), \+ ( T = leaf(name, _, _) ; T = leaf(_, '::', _) ) ), nb_getval('$x_objects', Ds), memberchk(N, Ds), \+ x_a_type(leaf(name, N, 0)))]).
%% ... and one that is declared with this type, or auto says it: no conversion, no temporary, no base. Not by a reference, for
%% a thread, or as an unnamed union's member: an object of its own
code(same_type/2, [
    (x_same_type(A, E) :- \+ ( member(T, E), \+ ( T = leaf(name, _, _) ; T = leaf(_, '::', _) ) ), \+ append(_, [leaf(name, _, _), leaf(name, _, _)|_], E), last(E, leaf(name, N, _)), nb_getval('$x_typed', Ts), findall(T, member(N-T, Ts), [Ty]), nb_getval('$x_places', Ms), \+ memberchk(N, Ms), \+ ( member(leaf(name, W, _), A), x_two_types(W) ), x_bare_type(A, Ta), ( Ta == [auto] -> true ; Ta == Ty ), !)]).
code(bare_type/2, [
    (x_bare_type(A, Ws) :- findall(W, ( member(leaf(_, W, _), A), \+ memberchk(W, [const, volatile, static, constexpr, inline, extern, mutable, constinit]) ), Ws))]).
%% ... and the compiler is asked too: an assertion that E is of A's type stands before the units behind. Where the words deceive
%% this reading the text is refused, and the program is told of as it stands. An `auto' takes any type
code(checked/4, [
    (x_checked(A, E, Us, Us1) :- E = [leaf(_, _, L)|_], findall(T, ( member(T, A), T = leaf(_, W, _), \+ memberchk(W, [const, volatile, static, constexpr, inline, extern, mutable, constinit]) ), B),
        (   B = [leaf(_, auto, _)] -> Us1 = Us
        ;   append([leaf(keyword, const, L), leaf(keyword, volatile, L), leaf(keyword, decltype, L), g(leaf(mark, '(', L), E, leaf(mark, ')', L)), leaf(mark, '&', L), leaf(mark, ',', L), leaf(keyword, const, L), leaf(keyword, volatile, L)|B], [leaf(mark, '&', L)], Is),
            Us1 = [[leaf(keyword, static_assert, L), g(leaf(mark, '(', L), [leaf(name, '__is_same', L), g(leaf(mark, '(', L), Is, leaf(mark, ')', L))], leaf(mark, ')', L)), leaf(mark, ';', L)]|Us] ))]).
%% a list that is a file's, a function's or a namespace's, no class's: what it declares are objects of their own
code(open_list/2, [
    x_open_list(Ns, Ns),
    (x_open_list(Ns, L) :- x_open_in(Ns, [], L)),
    (x_open_in([T|Ns], P, L) :- ( T = g(O, Is, _), \+ P = [leaf(_, ',', _)|_], x_head_part(P, P0), x_kind(O, P0, K), \+ memberchk(K, [class, unnamed]), x_open_list(Is, L) ; x_nearer(T, P, P1), x_open_in(Ns, P1, L) ))]).
%% each object with its type's words, once for each place where it is declared
code(find_typed/1, [
    (x_find_typed(Ns) :- findall(N-T, x_typed_in(Ns, N, T), Ts), nb_setval('$x_typed', Ts))]).
code(typed_in/3, [
    (x_typed_in(Ns, N, Ty) :- x_open_list(Ns, L), x_units(L, Us), member(U, Us), x_declaration(U, T, Ds), member(d(N, How, Shape), Ds), How \== path, ( How == object, Shape == plain, \+ ( member(leaf(_, W, _), T), memberchk(W, [thread_local, '__thread', '_Thread_local', typedef, friend]) ), \+ member(g(_, _, _), T) -> x_bare_type(T, Ty) ; Ty = none ))]).
%% what the program declares at two places or more: as a member, a parameter, a template's, a lambda's own copy too
code(find_places/1, [
    (x_find_places(Ns) :- findall(N, ( x_inner_new(Ns, [], file, [], no, N0), ( N0 = in(N) -> true ; N = N0 ) ; x_file_name(Ns, N) ), L0), msort(L0, L1), findall(N, append(_, [N, N|_], L1), L2), sort(L2, Ms), nb_setval('$x_places', Ms))]).
%% words that say a type and how an object is kept, and nothing else: no pointer to it, no label before it, no name that an
%% object, a function or a parameter has too
code(plain_type/1, [
    (x_plain_type(A) :- x_type_last(A), \+ ( member(leaf(name, N, _), A), x_a_thing(N) ), \+ ( append(_, [T|R], A), \+ x_a_type(T), T \= leaf(_, '::', _), \+ R = [leaf(_, '::', _)|_] ))]).
%% a name in A is no class's and no enumeration's: a typedef's, a using's, a header's or a template's parameter, which may stand
%% for any type
code(renamed_type/1, [
    (x_renamed_type(A) :- member(leaf(name, T, _), A), nb_getval('$x_tags', Ts), \+ memberchk(T, Ts), !)]).
%% a number, or an enumerator that is seen there and that nothing else in the program is: it has one declaration, and wherever
%% else the name stands it is read
code(find_enumerators/1, [
    (x_find_enumerators(Ns) :- x_find_all_enumerators(Ns), x_all_declared(Ns, Ds, []), msort(Ds, Ds1), findall(N, append(_, [N, N|_], Ds1), Ts0), sort(Ts0, Ts), nb_setval('$x_not_once', Ts), nb_setval('$x_program', Ns))]).
code(one_enumerator/1, [
    (x_one_enumerator(N) :- nb_getval('$x_all_enumerators', Es), memberchk(N, Es), nb_getval('$x_not_once', Ts), \+ memberchk(N, Ts), nb_getval('$x_program', Ns), \+ x_said_otherwise(Ns, N))]).
code(said_otherwise/2, [
    (x_said_otherwise(Ns, N) :- x_list_in(Ns, L), append(P, [leaf(name, N, _)|R], L), \+ x_read_after(P), \+ ( ( P == [] ; last(P, leaf(_, ',', _)) ), \+ R = [leaf(name, _, _)|_], \+ R = [g(leaf(_, '(', _), _, _)|_] ), !),
    (x_said_otherwise(Ns, N) :- x_list_in(Ns, L), append(_, [T, g(leaf(_, B, _), Is, _)|_], L), ( B == '[' -> append(_, [leaf(name, N, _), leaf(_, '=', _)|_], Is) ; B == '(' -> Is = [leaf(name, N, _)], ( T = leaf(name, X, _) -> \+ x_no_type(X) ; T = leaf(_, ',', _) ; x_a_type(T) ) ), !),
    (x_said_otherwise(Ns, N) :- x_list_in(Ns, L), append(_, [g(leaf(_, '(', _), [leaf(name, N, _)], _), leaf(_, W, _)|_], L), memberchk(W, ['=', '+=', '-=', '*=', '/=', '%=', '&=', '|=', '^=', '<<=', '>>=', '++', '--']), !),
    (x_said_otherwise([g(leaf(_, '[', _), Is, _)|_], N) :- append(_, [leaf(name, N, _), leaf(_, '=', _)|_], Is), !)]).
code(read_after/1, [
    (x_read_after(P) :- last(P, leaf(_, W, _)), memberchk(W, ['=', '(', '{', return, case, '?', ':', '+', '-', '/', '%', '<', '<=', '>=', '==', '!=', '|', '||', '^', '~', '!', '<<', '+=', '-=', '|=', '.', '->', '::']))]).
%% ... each name that an enumerator without a scope has: it hides a type of that name ([basic.scope.hiding]/2)
code(an_enumerator/1, [
    (x_an_enumerator(N) :- nb_getval('$x_all_enumerators', Es), memberchk(N, Es))]).
code(find_all_enumerators/1, [
    (x_find_all_enumerators(Ns) :- findall(N, ( x_list_in(Ns, L), append(_, [leaf(_, enum, _)|R], L), \+ ( R = [leaf(_, C, _)|_], memberchk(C, [class, struct]) ), x_enum_list(R, Is), x_enumerator(Is, N) ), Es0), sort(Es0, Es), nb_setval('$x_all_enumerators', Es))]).
code(a_value/2, [
    (x_a_value(E, Out) :- ( E = leaf(number, W, _) -> \+ ( atom(W), sub_atom(W, _, _, _, '_') ) ; E = leaf(name, N, _), ( memberchk(sees(N), Out) -> true ; x_is_own(N, Out) ), \+ memberchk(based(yes), Out), x_one_enumerator(N), x_once_new(N), ( x_alone_in_file -> true ; \+ memberchk(spaced(yes), Out), \+ x_is_own(N, Out), \+ x_is_around(N, Out) ) ))]).
%% the type a unit defines by a name
code(defines/2, [
    (x_defines(U, N) :- append(_, [leaf(_, K, _)|R], U), memberchk(K, [enum, struct, union, class]), ( R = [leaf(_, K1, _)|R0], memberchk(K1, [class, struct]) -> true ; R0 = R ), !, R0 = [leaf(name, N, _)|R1], R1 = [X|_], ( X = g(leaf(_, '{', _), _, _) ; X = leaf(_, ':', _) ))]).

%% the type T that U defines is M: in U and in each unit up to the one that declares the object T, there before the declarator,
%% and behind it where T stands after a class's key, before `::' or in `p->~T()'
code(retag/5, [
    (x_retag(U, Us, T, M, [U1|Vs]) :-
        append(As, [V|Bs], Us), x_declaration(V, Ty, [d(T, object, _)]), !, \+ ( append(_, [leaf(name, T, _)|R9], V), x_in_dimensions(R9, T) ), \+ ( member(leaf(_, W, _), Ty), memberchk(W, [typedef, extern, friend]) ), x_unled(V, V0), x_specifiers(V0, no, _, R0), x_stars(R0, _, [D|R]), D = leaf(name, T, _), x_ends_declarator(R), append(A, [D|R], V), !,
        \+ x_mixed_own(U, type, T), \+ ( member(X, [A|As]), x_mixed(X, [], body, [], type, T) ), \+ x_new_inside(As, type, T), \+ ( member(X, [R|Bs]), ( x_mixed(X, [], body, [], object, T) ; x_as_a_type(X, [], T) ) ), \+ x_new_inside(Bs, type, T),
        x_renamed(U, [], type, T, M, U1), x_renamed_units(As, type, T, M, As1), x_renamed(A, [], type, T, M, A1), x_tag_in(R, none, T, M, R1), append(A1, [D|R1], V1), x_tagged(Bs, T, M, Bs1), append(As1, [V1|Bs1], Vs))]).
%% an N alone where only a type can stand
code(as_a_type/3, [
    (x_as_a_type([G|Ns], P, N) :- G = g(_, Is, _), !, ( x_as_a_type(Is, [], N) -> true ; x_as_a_type(Ns, [G|P], N) )),
    (x_as_a_type([T|Ns], P, N) :- ( T = leaf(name, N, _), x_by_no_path(P), x_no_attribute(P, P2), \+ ( P2 = [leaf(_, K, _)|_], memberchk(K, [struct, class, union, enum]) ), ( Ns = [leaf(name, _, _)|_] ; P == [], Ns = [leaf(_, S, _)|_], memberchk(S, ['*', '&', '&&', '<']) ) -> true ; x_nearer(T, P, P1), x_as_a_type(Ns, P1, N) ))]).
code(tagged/4, [
    x_tagged([], _, _, []),
    (x_tagged([U|Us], T, M, [V|Vs]) :- x_tag_in(U, none, T, M, V), x_tagged(Us, T, M, Vs)),
    x_tag_in([], _, _, _, []),
    (x_tag_in([g(O, Is, C)|Ns], P, T, M, [g(O, Js, C)|Ms]) :- !, x_tag_in(Is, none, T, M, Js), ( O \= leaf(_, '{', _), memberchk(P, [struct, class, union, enum]) -> Q = P ; Q = none ), x_tag_in(Ns, Q, T, M, Ms)),
    (x_tag_in([leaf(K, W, L)|Ns], P, T, M, [leaf(K, V, L)|Ms]) :- ( W == T, ( memberchk(P, [struct, class, union, enum, '->~']) ; P \== '::', Ns = [leaf(_, '::', _)|_] ) -> V = M ; V = W ), ( x_takes_words(W), memberchk(P, [struct, class, union, enum]) -> Q = P ; W == '~', memberchk(P, ['.', '->']) -> Q = '->~' ; Q = W ), x_tag_in(Ns, Q, T, M, Ms))]).
%% a namespace that has a member of its own name, and its name in the units after it
code(has_name/2, [
    (x_has_name(Is, N) :- x_units(Is, Us), member(U, Us), x_declared(U, N), !)]).
code(aliased/4, [
    (x_aliased(Us, N, M, [[leaf(keyword, namespace, L), leaf(name, M, L), leaf(mark, '=', L), leaf(name, N, L), leaf(mark, ';', L)]|Vs]) :- Us = [U|_], x_first_line(U, L), \+ x_inner_elsewhere(N), \+ ( member(V, Us), x_other_space(V, N) ), \+ x_early(Us, N), \+ ( member(V, Us), x_list_in(V, L2), ( x_lone(L2, N) ; append(_, [leaf(name, N, _), leaf(_, '::', _), leaf(name, N, _), leaf(_, '::', _), leaf(name, X, _)|_], L2), \+ x_once_new(X) ) ), x_alias_units(Us, N, M, Vs), Vs \== Us)]).
%% a path N:: stands before another part of N: what it asks for may be declared behind it, and a program with such a path is
%% none
code(early/2, [
    (x_early(Us, N) :- append(As, [V|_], Us), V = [leaf(_, namespace, _), leaf(name, N, _), g(_, _, _)|_], member(A, As), x_list_in(A, L), append(_, [leaf(name, N, _), leaf(_, '::', _)|_], L), !)]).
%% N by itself, in no path: where N is the namespace this is no program, and else another thing has the name
code(lone/2, [
    (x_lone(L, N) :- append(P, [leaf(name, N, _)|R], L), \+ R = [leaf(_, '::', _)|_], \+ ( last(P, leaf(_, W, _)), memberchk(W, ['::', '.', '->', namespace]) ), !)]).
%% a unit after the namespace N in which its name may be another's: something inside declares an N, a using or a class's base
%% has one, or the unit defines what N has, and so stands in it
code(other_space/2, [
    (x_other_space(U, N) :- U = [leaf(_, namespace, _), leaf(name, N, _), G], G = g(_, _, _), !, fail),
    (x_other_space(U, N) :- x_new_in(U, [], file, [], object, N), !),
    (x_other_space(U, N) :- append(P0, [leaf(name, N, _), leaf(_, '::', _)|R], U), reverse(P0, P), ( R = [leaf(name, _, _), X|_], ( X = g(leaf(_, '{', _), _, _) ; X = leaf(_, '::', _), P = [leaf(_, namespace, _)|_] ) ; P = [leaf(_, W, _)|_], memberchk(W, [namespace, using]) ; x_new_by(P, [leaf(mark, ';', 0)], file, [], object) ), !),
    (x_other_space(U, N) :- ( append(H, [g(leaf(_, '{', _), _, _)|_], U) -> true ; H = U ), member(leaf(_, namespace, _), H), append(_, [leaf(_, '::', _), leaf(name, N, _)|_], H), !),
    (x_other_space(U, N) :- \+ x_alone_in_file, ( U = [leaf(_, namespace, _)|_] ; U = [leaf(_, inline, _), leaf(_, namespace, _)|_] ), x_list_in(U, L), append(_, [leaf(name, N, _), leaf(_, '::', _)|_], L), !),
    (x_other_space(U, N) :- x_defined_by_path(U), x_mentions(U, N), !),
    (x_other_space(U, N) :- x_in_derived([U], N), !),
    (x_other_space(U, N) :- append(H, [g(leaf(_, '{', _), _, _)|_], U), reverse(H, P), ( x_by_path(P), x_mentions(U, N) ; x_path_head(P, _), append(_, [leaf(name, N, _), leaf(_, '::', _)|_], H) ), !),
    (x_other_space(U, N) :- x_list_in(U, L), append(_, [leaf(_, using, _), leaf(_, namespace, _), leaf(name, N, _)|_], L), !)]).
%% U defines what a path names, as `int S::v = ...' and `struct S::In { ... }' do: it stands in the scope of S
code(defined_by_path/1, [
    (x_defined_by_path(U) :- append(H, [X|_], U), ( X = g(_, _, _) ; X = leaf(_, W, _), memberchk(W, ['=', ';', ':', ',']) ), !, x_ends_in_path(H))]).
code(ends_in_path/1, [
    (x_ends_in_path(H) :- ( last(H, leaf(_, '>', _)) -> append(_, [leaf(_, '::', _), leaf(name, _, _), leaf(_, '<', _)|_], H) ; append(_, [leaf(_, '::', _), leaf(name, _, _)], H) ), !)]).
code(a_type_named/2, [
    (x_a_type_named(Us, N) :- member(U, Us), ( append(_, [leaf(_, K, _), leaf(name, N, _)|_], U), memberchk(K, [struct, class, union, enum, typename]) ; member(g(_, Is, _), U), x_a_type_named([Is], N) ), !)]).

code(alias_units/4, [
    x_alias_units([], _, _, []),
    (x_alias_units([U|Us], N, M, [V|Vs]) :- ( U = [leaf(_, namespace, _), leaf(name, N, _), g(_, _, _)|_] -> V = U ; x_alias_in(U, none, N, M, V) ), x_alias_units(Us, N, M, Vs))]).
code(alias_in/5, [
    x_alias_in([], _, _, _, []),
    (x_alias_in([G|Ns], _, N, M, [G|Ms]) :- G = g(leaf(_, '[', _), [g(leaf(_, '[', _), _, _)|_], _), !, x_alias_in(Ns, ')', N, M, Ms)),
    (x_alias_in([g(O, Is, C)|Ns], _, N, M, [g(O, Js, C)|Ms]) :- !, x_alias_in(Is, none, N, M, Js), x_alias_in(Ns, ')', N, M, Ms)),
    (x_alias_in([leaf(K, W, L)|Ns], P, N, M, [leaf(K, V, L)|Ms]) :- ( W == N, \+ memberchk(P, ['::', '.', '->']), Ns = [leaf(_, '::', _)|_] -> V = M ; V = W ), x_alias_in(Ns, W, N, M, Ms))]).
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
%% each N::M in U, a namespace's member, where no other thing of the program is an N; each ::M, the file's
code(path_of_space/3, [
    (x_path_of_space(U, N, M) :- \+ U = [leaf(_, using, _)|_], \+ U = [leaf(_, namespace, _)|_], nb_getval('$x_spaces', Ss), Ss \== [], x_path_at(U, Ss, N, M), \+ x_inner(N))]).
code(path_at/4, [
    (x_path_at(U, Ss, N, M) :- append(P, [leaf(name, N, _), leaf(_, '::', _), leaf(name, M, _)|R], U), memberchk(N, Ss), \+ ( last(P, leaf(_, Q, _)), memberchk(Q, ['::', using, namespace]) ), \+ R = [leaf(_, '::', _)|_]),
    (x_path_at(U, Ss, N, M) :- member(g(_, Is, _), U), x_path_at(Is, Ss, N, M))]).
code(path_of_file/2, [
    (x_path_of_file(U, M) :- \+ U = [leaf(_, using, _)|_], x_file_path(U, M))]).
code(file_path/2, [
    (x_file_path(U, M) :- append(P, [leaf(_, '::', _), leaf(name, M, _)|R], U), \+ ( last(P, leaf(_, Q, _)), ( x_name_word(Q) ; memberchk(Q, ['>', using, namespace]) ) ), \+ append(_, [leaf(_, decltype, _), g(_, _, _)], P), \+ R = [leaf(_, '::', _)|_]),
    (x_file_path(U, M) :- member(g(_, Is, _), U), x_file_path(Is, M))]).
%% the path Ws means more at some place than the name at its end would: a call by the name alone looks for its function among
%% the arguments' too ([basic.lookup.argdep]); behind a class's key, typename or using a name alone is another thing; and where
%% a declaration may have a name the path is none, but the name would be
code(tied/2, [
    (x_tied(U, Ws) :- x_tied_in(U, [], body, [], Ws))]).
code(tied_in/5, [
    (x_tied_in([G|Ns], P, W, B, Ws) :- G = g(O, Is, _), !, ( x_listed(O, Is, P, W, W1), x_outside(P, W, B, Q), x_tied_in(Is, [], W1, Q, Ws) -> true ; x_tied_in(Ns, [G|P], W, B, Ws) )),
    (x_tied_in(Ns, P, W, B, Ws) :- Ns = [T|Ns1], ( x_begins(Ws, Ns), \+ ( P = [X|_], ( X = leaf(_, '::', _) ; Ws = ['::'|_], ( X = leaf(name, _, _) ; X = g(_, _, _), P = [_, leaf(_, decltype, _)|_] ; X = leaf(_, '>', _) ) ) ), length(Ws, K), length(H, K), append(H, R, Ns), ( R = [G|_], G = g(leaf(_, '(', _), _, _) -> last(Ws, M), \+ x_no_function(M) ; x_tied_at(P, R, W, B) ) -> true ; x_nearer(T, P, P1), x_tied_in(Ns1, P1, W, B, Ws) ))]).
%% each declaration of N in the program is a type's or an object's
code(no_function/1, [
    (x_no_function(N) :- nb_getval('$x_functions', Fs), \+ memberchk(N, Fs), ( x_a_type(leaf(name, N, 0)) ; nb_current('$x_objects', Os), memberchk(N, Os) ), !)]).
code(find_functions/1, [
    (x_find_functions(Ns) :- findall(N, ( x_list_in(Ns, L), x_units(L, Us), member(U, Us), x_declaration(U, _, Ds), member(d(N, How, _), Ds), memberchk(How, [function, open]) ), Fs0), sort(Fs0, Fs), nb_setval('$x_functions', Fs))]).
code(tied_at/4, [
    (x_tied_at(_, [leaf(_, '<', _)|R], _, _) :- x_angle(R, 1, _, _), !),
    (x_tied_at([leaf(_, Q, _)|_], _, _, _) :- memberchk(Q, [typename, template, using, namespace, struct, class, union, enum, operator, '~']), !),
    (x_tied_at(P, R, W, B) :- x_new_at(P, R, W, B, object))]).
%% M is a name of the file that nothing inside the program declares, brings or may have from a base
code(only_there/2, [
    (x_only_there(M, Out) :- memberchk(M, Out), \+ x_is_own(M, Out), \+ memberchk(based(yes), Out), \+ x_inner(M), \+ ( x_a_type(leaf(name, M, 0)), x_a_thing(M) ))]).
code(find_parameters/1, [
    (x_find_parameters(Ns) :- findall(N, ( x_round(Ns, G), x_parameters(G, Ds), member(N, Ds) ; x_template_name(Ns, N) ; x_captured_name(Ns, N) ), Ps0), sort(Ps0, Ps), nb_setval('$x_parameters', Ps))]).
%% a template of the program has a parameter N: nothing in its scope may have that name ([temp.local]/6)
code(a_template_name/1, [
    (x_a_template_name(N) :- nb_getval('$x_template_names', Ts), memberchk(N, Ts))]).
code(find_template_names/1, [
    (x_find_template_names(Ns) :- findall(N, x_template_name(Ns, N), Ts0), sort(Ts0, Ts), nb_setval('$x_template_names', Ts))]).
%% each group in ( )
code(round/2, [
    (x_round(Ns, G) :- member(G1, Ns), G1 = g(leaf(_, O, _), Is, _), ( O == '(', G = G1 ; x_round(Is, G) ))]).
%% template < class T, int a > declares T and a
code(template_name/2, [
    (x_template_name(Ns, N) :- x_list_in(Ns, L), append(_, [T0, leaf(_, '<', _)|R], L), ( T0 = leaf(_, template, _) ; T0 = g(leaf(_, '[', _), _, _) ), x_angle(R, 1, G, R1), x_cut_off(P, R1, R), x_cut_off(Q, [G], P), append(H, [leaf(name, N, _)|T], Q), H = [_|_], ( T == [] ; T = [leaf(_, X, _)|_], memberchk(X, [',', '=']) ))]).
%% [a = 1] and [& a = b] declare an a
code(captured_name/2, [
    (x_captured_name(Ns, N) :- x_list_in(Ns, L), member(g(leaf(_, '[', _), Is, _), L), append(_, [leaf(name, N, _), leaf(_, '=', _)|_], Is))]).
%% in these units M stands only behind its path, which may go wherever a unit is written without it; and nothing inside brings
%% another M, or may have one
code(only_by_path/4, [
    (x_only_by_path(Us, K, Ws, M) :- nb_setval('$x_tag', M), \+ ( member(U, Us), ( x_says(U, [], M) ; x_new_in(U, [], body, [], object, M) ; x_fits(K, U, Ws), x_tied(U, Ws) ; append(_, [leaf(_, using, _)|R], U), x_begins(Ws, R) ) ), \+ x_opens_space(Us), \+ x_in_derived(Us, M))]).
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

%% a class's body with a member function a member function of the class defines a type: what asks for that one's linkage asks
%% for the class's, before the typedef names it
code(inner_types/1, [
    (x_inner_types(g(_, Is, _)) :- append(P, [g(leaf(_, '{', _), Js, _)|_], Is), last(P, Q), ( Q = g(leaf(_, '(', _), _, _) ; Q = leaf(_, W, _), memberchk(W, [const, volatile, noexcept, override, final, '&', '&&']) ),
        x_list_in(Js, L), ( append(_, [leaf(_, K, _)|R], L), memberchk(K, [struct, class, union, enum]), append(H, [g(leaf(_, '{', _), _, _)|_], R), \+ member(leaf(_, ';', _), H) ; append(P5, [g(leaf(_, '[', _), I5, _)|_], L), \+ I5 = [g(leaf(_, '[', _), _, _)|_], reverse(P5, P6), \+ x_subscript(P6) ), !)]).
code(functions/1, [
    (x_functions(g(_, Is, _)) :- append(_, [leaf(name, _, _), g(leaf(_, '(', _), _, _), X|_], Is), ( X = g(leaf(_, '{', _), _, _) ; X = leaf(_, W, _), memberchk(W, [const, noexcept, ';', override, '->']) ), !)]).
%% ... or with a class inside it that has one
code(inner_functions/1, [
    (x_inner_functions(g(_, Is, _)) :- append(_, [leaf(_, K, _)|R], Is), memberchk(K, [struct, union, class]), ( R = [G|_] ; R = [leaf(name, _, _), G|_] ), G = g(leaf(_, '{', _), _, _), ( x_functions(G) ; x_inner_functions(G) ), !)]).
%% the enumeration that U defines by a name the enumeration's name and those of its enumerators are declared once in the
%% program, and stand nowhere but behind it in its own block: some compilers have `enum N' for one of the file, and know what it
%% brings everywhere
code(own_enum/3, [
    (x_own_enum(U, Us, N) :- x_only_here([U|Us], N), x_once_new(N), append(_, [leaf(_, enum, _)|R], U), x_enum_list(R, Is), \+ ( x_enumerator(Is, E), \+ ( x_only_here([U|Us], E), x_once_new(E) ) ), !)]).
code(only_here/2, [
    (x_only_here(Us, X) :- x_times(Us, X, A), nb_getval('$x_program', Ns), x_times([Ns], X, B), A =:= B)]).
code(times/3, [
    (x_times(Us, X, K) :- findall(x, ( member(U, Us), x_list_in(U, L), member(leaf(name, X, _), L) ), Xs), length(Xs, K))]).
%% the enumeration has no other type than int written behind its name, and no value that an int may not have
code(small_enum/1, [
    (x_small_enum(U) :- append(_, [leaf(_, enum, _)|R], U), append(H, [g(leaf(_, '{', _), Is, _)|_], R), !, ( member(leaf(_, ':', _), H) -> append(_, [leaf(_, ':', _), leaf(_, int, _)], H) ; true ), x_leaves(Is, Ws, []), \+ ( member(leaf(K, W, _), Ws), x_big_word(K, W) ))]).
code(big_word/2, [
    (x_big_word(_, W) :- memberchk(W, ['<<', '~', sizeof]), !),
    (x_big_word(K, W) :- \+ memberchk(K, [kind(name), kind(keyword), kind(mark)]), ( K \== kind(number) -> true ; number(W) -> W > 2147483647 ; atom_length(W, Ln), Ln > 9 -> true ; sub_atom(W, _, 1, 0, X), memberchk(X, [u, 'U', l, 'L']) ), !)]).
code(enum_tag/2, [
    (x_enum_tag(U, N) :- \+ ( U = [leaf(_, W9, _)|_], memberchk(W9, [if, for, while, do, switch, else]) ), append(_, [leaf(_, enum, _)|R0], U), ( R0 = [leaf(_, K, _)|R1], memberchk(K, [class, struct]) -> true ; R1 = R0 ), R1 = [leaf(name, N, _)|R2], member(g(leaf(_, '{', _), _, _), R2), !)]).
%% ... and has an enumerator whose name the program declares elsewhere too: a compiler may have one value for both
code(twice_enumerator/1, [
    (x_twice_enumerator(U) :- append(_, [leaf(_, enum, _)|R], U), x_enum_list(R, Is), x_enumerator(Is, N), x_said_twice(N), !)]).
code(keyed/3, [
    x_keyed([], _, []),
    (x_keyed([U|Us], N, [V|Vs]) :- x_key_in(U, [], N, V), x_keyed(Us, N, Vs))]).
code(key_in/4, [
    x_key_in([], _, _, []),
    (x_key_in([G|Ns], P, N, [g(O, Js, C)|Ms]) :- G = g(O, Is, C), !, x_key_in(Is, [], N, Js), x_key_in(Ns, [G|P], N, Ms)),
    (x_key_in([T|Ns], P, N, Ms) :- T = leaf(_, W, L), ( W == N, x_by_no_path(P), x_no_attribute(P, P2), x_as_type(P2, Ns) -> Ms = [leaf(keyword, enum, L), T|Ms1] ; Ms = [T|Ms1] ), x_nearer(T, P, P1), x_key_in(Ns, P1, N, Ms1))]).
code(as_type/2, [
    (x_as_type(P, Ns) :-
        \+ ( P = [leaf(K, W, _)|_], ( K == kind(name) ; memberchk(W, [enum, class, struct, union, '*', '&', '&&', '>', int, char, long, short, unsigned, signed, float, double, bool, void, auto, operator, typename, goto]) ) ),
        ( Ns == [] ; Ns = [leaf(K1, W1, _)|_], ( K1 == kind(name) ; memberchk(W1, ['*', '&', '&&', '>', ',', const, volatile]) ) ), !)]).
%% ... and none of that name
code(no_name_in/2, [
    (x_no_name_in(g(_, Is, _), N) :- \+ x_mentions(Is, N))]).
%% what stands before a class's key there begins a declaration that is no typedef
code(no_typedef/1, [
    (x_no_typedef(P) :- \+ ( member(leaf(_, W, _), P), memberchk(W, [typedef, '->', new, '=', return, if, for, while, switch, do, else, friend, extern, enum, ':', ',']) ))]).
%% the arrays of arrays: a name the program declares once, with the number of its dimensions
code(find_rows/1, [
    (x_find_rows(Ns) :- findall(N-K, x_row_of(Ns, N, K), Ns1), nb_getval('$x_twice', Ts), findall(N-K, ( member(N-K, Ns1), \+ memberchk(N, Ts) ), Rs), nb_setval('$x_rows', Rs)),
    (x_row_of(Ns, N, K) :- x_units(Ns, Us), member(U, Us), x_declaration(U, _, Ds), member(d(N, object, _), Ds), append(_, [leaf(name, N, _)|R], U), x_dimensions(R, 0, K), K >= 2),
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

%% a name that no program has: one with `__' in it is the implementation's ([lex.name]/3). Each is a walk over what stands
%% behind it, so a program gets a hundred of them, and no rule that wants one more has a place in it
code(fresh/2, [
    (x_fresh(N, M) :- ( nb_current('$x_fresh', I0) -> true ; I0 = 0 ), I is I0 + 1, I =< 100, nb_setval('$x_fresh', I), nb_getval('$x_mark', H), atomic_list_concat([N, '__', I, '_', H], M1), ( nb_current('$x_taken', Ws), memberchk(M1, Ws) -> x_fresh(N, M) ; M = M1, ( nb_current('$x_new', L) -> true ; L = [] ), nb_setval('$x_new', [M|L]) ))]).
%% ... that stands for the program's N: whoever is told of it is told of N (written/2, shown/2)
code(other/2, [
    (x_other(N, M) :- x_fresh(N, M), ( nb_current('$x_made', L) -> true ; L = [] ), ( memberchk(N-N0, L) -> N1 = N0 ; N1 = N ), nb_setval('$x_made', [M-N1|L]))]).
%% ... for a thing that the program has not: an answer says N of it, and a debugger is told what it is, as N is there already
code(beside/2, [
    (x_beside(N, M) :- x_other(N, M), ( nb_current('$x_beside', L) -> true ; L = [] ), nb_setval('$x_beside', [M|L]))]).
%% ... the same one at each place that asks for it
code(one_name/2, [
    (x_one_name(N, M) :- atomic_list_concat([N, 0], '__', M))]).

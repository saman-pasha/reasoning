%% coding/repo/same_watch.pl -- EVERY WAY A PROGRAM CAN ASK ABOUT A NAME (2.105.0).
%%
%% same_prove.pl asks the reference whether a rule keeps what a program
%% prints. But a program seldom asks about what the rule changed: a rule that
%% made an object of a reference was right in 2 490 programs, and none of
%% them said `decltype(r)'. So a proof needs programs that ask. Nobody has to
%% think of them: the ways in which a program can say a name are few, and
%% they stand here as data. A piece of code for each is put into ANY
%% program behind each declaration, with the declared name in it. The
%% reference says whether the program still is one, and then the rule must
%% keep that program too: the same answer, or the same refusal.
%%
%%   sa_watched(+Lang, +Group, +Words, -Words1)   the pieces of Group behind every declaration; fails where none has a place
%%       Group    a name of one; only(Group, Names), its pieces for some of the declared names alone; all([Group, ...]), several
%%   sa_groups(+Lang, -Groups)
%%   sa_prove(+Names, +Programs, +Opts, -Proofs)  as same_prove/4, over the programs with their pieces; bad(Id-Groups, Verdict,
%%       b(Lang, Flags, Before, After)) has both texts
%%       Opts, beside work, jobs and ref: programs(M) (30), a rule at most; words(K) (400), a program at most
%%
%% watch(Group, Kind, Languages, Text): Kind says what the name N_ is:
%%   object     an object, a reference, a parameter        type      a class, a union, an enumeration that has a name
%%   sort(Ks)   a type by one of these keys, K_ in the text enumerator, of an enumeration without a scope
%%   outside    a name that the unit reaches by a path, P_ in the text the path to it: `n ::' or `::'; outside(function), where the
%%              program has a function of that name
%%   space      a namespace that is defined there          through    ... or that a path goes through
%% Q_ is a name of the piece's own. A piece stands in a function; behind a declaration of the file it gets one that runs
%% before main. watch_file/4: one that is a declaration of the file itself.
%% front(Group, Languages, Text): what the file begins with for a piece of Group

:- use_module('coding/repo/same_write.pl').
:- use_module('coding/repo/same_prove.pl').
:- use_module('coding/repo/review.pl').
:- discontiguous watch/4.
:- discontiguous watch_file/4.
:- discontiguous front/3.

%% ---- what an object is asked ------------------------------------------------------------------------------

%% its type: a reference or not, const, how big
watch(type, object, [cpp], '{ __builtin_printf("%d%d%d%d%d\\n", (int) __is_lvalue_reference(decltype(N_)), (int) __is_rvalue_reference(decltype(N_)), (int) __is_const(__remove_reference_t(decltype(N_))), (int) __is_volatile(__remove_reference_t(decltype(N_))), (int) sizeof(N_)); }').
watch(kept, object, [cpp], '{ decltype(auto) q_1 = N_; __builtin_printf("%d%d\\n", (int) __is_reference(decltype(q_1)), (int) sizeof(q_1)); }').
watch(expression, object, [cpp], '{ decltype(auto) q_1 = (N_); auto && q_2 = N_; __builtin_printf("%d%d%d\\n", (int) (& q_1 == & N_), (int) (& q_2 == & N_), (int) __is_const(__remove_reference_t(decltype((N_))))); }').
watch(chosen, object, [cpp], '{ __builtin_printf("%d%d\\n", q_over(N_), q_over(static_cast<decltype(N_) &&>(N_))); }').
%% a constant, or not: what must be one is refused, and what must not be is a program still
watch(constant, object, [c, cpp], '{ switch (0) { case (int) (N_) * 0 : ; } }').
watch(constant_cpp, object, [cpp], '{ static_assert(((void) N_, true)); }').
watch(narrow, object, [cpp], '{ char q_1 { N_ }; (void) q_1; }').
watch(size, object, [c], '{ __typeof__(N_) * q_1 = & N_; __builtin_printf("%d%d\\n", (int) sizeof(N_), (int) (q_1 == & N_)); }').
%% in a lambda: what it takes with it
watch(taken, object, [cpp], '{ auto q_1 = [=] { return N_; }; __builtin_printf("%d\\n", (int) sizeof(q_1)); }').
watch(taken_not, object, [cpp], '{ auto q_1 = [] { return N_; }; __builtin_printf("%d\\n", (int) sizeof(q_1)); }').
watch(captured, object, [cpp], '{ auto q_1 = [N_] { return sizeof(N_); }; auto q_2 = [& N_] { return & N_; }; __builtin_printf("%d%d%d\\n", (int) sizeof(q_1), (int) q_1(), (int) (q_2() == & N_)); }').
watch(capture_new, object, [cpp], '{ auto q_1 = [N_ = 5] { return N_; }; auto q_2 = [q_3 = & N_] { return q_3; }; __builtin_printf("%d%d\\n", q_1(), (int) (q_2() == & N_)); }').

%% ---- the same name for another thing ----------------------------------------------------------------------

watch(inner, object, [c, cpp], '{ int N_ = 9; __builtin_printf("%d\\n", N_); for (int N_ = 0; N_ < 1; ++ N_) __builtin_printf("%d\\n", N_); { enum { N_ = 6 }; __builtin_printf("%d\\n", (int) N_); } }').
watch(inner_type, object, [cpp], '{ struct N_ { int q_1; }; N_ q_2 = { 3 }; __builtin_printf("%d%d\\n", q_2.q_1, (int) sizeof(N_)); }').
watch(inner_alias, object, [cpp], '{ using N_ = char; N_ q_2 = 3; __builtin_printf("%d%d\\n", (int) q_2, (int) sizeof(N_)); }').
watch(inner_heads, object, [cpp], '{ if (int N_ = 3) __builtin_printf("%d\\n", N_); switch (int N_ = 4) { default : __builtin_printf("%d\\n", N_); } while (int N_ = 5) { __builtin_printf("%d\\n", N_); break; } try { throw 1; } catch (int N_) { __builtin_printf("%d\\n", N_); } }').
watch(inner_parameter, object, [cpp], '{ auto q_1 = [] (int N_) { return N_ + 1; }; struct q_2 { static int q_3(int N_) { return N_; } }; __builtin_printf("%d%d\\n", q_1(4), q_2::q_3(7)); }').
watch(member, object, [c, cpp], '{ struct q_1 { int q_0; int N_; } q_2 = { 1, 4 }, * q_3 = & q_2; struct q_1 q_4 = { .N_ = 5 }; __builtin_printf("%d%d%d%d\\n", q_2.N_, q_3->N_, q_4.N_, (int) __builtin_offsetof(struct q_1, N_)); }').
watch(member_made, object, [cpp], '{ struct q_1 { int N_; q_1(int N_) : N_(N_) { } int q_2() { return N_ + this->N_; } }; q_1 q_3(3); int q_1::* q_4 = & q_1::N_; __builtin_printf("%d%d\\n", q_3.q_2(), q_3.*q_4); }').
watch(member_function, object, [cpp], '{ struct q_1 { static int N_() { return 8; } struct q_2 { int N_ = 2; }; enum class q_3 { N_ = 3 }; }; __builtin_printf("%d%d%d\\n", q_1::N_(), q_1::q_2().N_, (int) q_1::q_3::N_); }').
watch(label, object, [cpp], '{ [] { goto N_; N_ : return; }(); }').
watch(bound, object, [cpp], '{ int q_1[2] = { 1, 2 }; { auto [N_, q_2] = q_1; __builtin_printf("%d%d\\n", N_, q_2); } for (int N_ : q_1) __builtin_printf("%d\\n", N_); }').

%% what the file has by that name, said again in a block: the linker sees it
watch(outer, object, [cpp], '{ extern __typeof__(:: N_) N_; __builtin_printf("%d%d\\n", (int) (& N_ == & :: N_), (int) sizeof(:: N_)); }').
watch(outer_c, object, [c], '{ extern int N_; __builtin_printf("%d\\n", N_); }').
watch(outer_type, object, [cpp], '{ struct N_ * q_1 = 0; :: N_ * q_2 = q_1; __builtin_printf("%d\\n", (int) (q_2 == 0)); }').
watch(outer_path, object, [cpp], '{ namespace Q_ = N_; }').
watch(derived, object, [cpp], '{ struct q_1 { int N_ = 6; }; struct q_2 : q_1 { int q_3() { return N_; } }; __builtin_printf("%d\\n", q_2().q_3()); }').
watch(result, object, [cpp], '{ struct q_1 { int N_ = 6; q_1 * operator->() { return this; } } q_2; auto q_3 = [& q_2]() -> q_1 & { return q_2; }; __builtin_printf("%d%d\\n", q_2->N_, q_3()->N_); }').

%% a using that brings another thing of that name, among others; a namespace by that name
watch(brought, object, [cpp], '{ using Q_::N_, Q_::q_0; __builtin_printf("%d\\n", (int) sizeof(N_)); }').
watch(brought_type, type, [cpp], '{ using Q_::N_, Q_::q_0; __builtin_printf("%d\\n", (int) sizeof(N_)); }').
watch(called_space, object, [cpp], '{ namespace N_ = Q_; __builtin_printf("%d\\n", (int) sizeof(N_::q_0)); }').
watch(called_space_type, type, [cpp], '{ namespace N_ = Q_; __builtin_printf("%d\\n", (int) sizeof(N_::q_0)); }').

%% ---- a name by its path, and the same name without one ---------------------------------------------------------

%% a function has no size and is no value that a lambda could take

watch(path_bare, outside(other), [cpp], '{ __builtin_printf("%d\\n", (int) sizeof(N_)); }').
watch(path_later, outside, [cpp], 'int N_ = 9; __builtin_printf("%d\\n", N_);').
watch(path_inner, outside, [cpp], '{ int N_ = 9; __builtin_printf("%d\\n", N_); { struct N_ { char q_1; }; N_ q_2; __builtin_printf("%d\\n", (int) sizeof(q_2)); } { enum { N_ = 6 }; __builtin_printf("%d\\n", (int) N_); } auto q_3 = [] (int N_) { return N_ + 1; }; __builtin_printf("%d\\n", q_3(3)); }').
watch(path_member, outside, [cpp], '{ struct q_1 { int N_; int q_2() { return N_; } } q_3 = { .N_ = 5 }; struct q_4 { static int N_() { return 8; } }; __builtin_printf("%d%d%d\\n", q_3.N_, q_3.q_2(), q_4::N_()); }').
watch(path_again, outside, [cpp], '{ extern __typeof__(:: N_) N_; __builtin_printf("%d\\n", (int) (& N_ == & :: N_)); }').
watch(path_same, outside(other), [cpp], '{ auto && q_1 = P_ N_; __builtin_printf("%d%d\\n", (int) (& q_1 == & P_ N_), (int) sizeof(P_ N_)); }').
watch(path_capture, outside(other), [cpp], '{ [N_ = 5] { __builtin_printf("%d%d\\n", N_, (int) sizeof(P_ N_)); }(); }').
watch(path_braces, outside(other), [cpp], '{ struct q_1 { long q_2; }; q_1 q_3 = { (long) sizeof(P_ N_) }; __builtin_printf("%d\\n", (int) q_3.q_2); }').
watch(path_opened, outside(other), [cpp], '{ enum class q_1 { N_ = 3 }; using enum q_1; __builtin_printf("%d%d\\n", (int) N_, (int) sizeof(P_ N_)); }').
watch(path_label, outside, [cpp], '{ [] { goto N_; N_ : return; }(); }').
%% a call by a path asks the path's functions alone; without the path it asks those of its arguments' namespaces too
watch(path_call, outside(function), [cpp], '{ Q_::q_t q_1 = { 3 }; __builtin_printf("%d\\n", (int) P_ N_(q_1)); }').
front(path_call, [cpp], 'namespace Q_ { struct q_t { int q_v; operator int() const { return 1; } }; int N_(q_t) { return 77; } }').

watch(space_alias, through, [cpp], '{ namespace q_1 = N_; using namespace N_; { int N_ = 9; __builtin_printf("%d\\n", N_); } }').
watch(space_inner, through, [cpp], '{ struct N_ { static int q_2() { return 3; } }; __builtin_printf("%d\\n", N_::q_2()); }').
watch(space_value, through, [cpp], '{ int N_ = 9; __builtin_printf("%d\\n", N_ * 2); }').
watch_file(space_more, space, [cpp], 'namespace N_ { int Q_ = 4; } namespace { int Q_ = N_::Q_; }').
watch_file(space_named, space, [cpp], 'namespace Q_ = N_;').
watch_file(space_other, space, [cpp], 'namespace Q_ { namespace N_ { int q_y = 5; } int q_z = N_::q_y; }').

%% ---- what a type is asked --------------------------------------------------------------------------------

watch(traits, type, [cpp], '{ __builtin_printf("%d %d %d%d%d%d%d%d%d\\n", (int) sizeof(N_), (int) alignof(N_), (int) __is_aggregate(N_), (int) __is_trivial(N_), (int) __is_standard_layout(N_), (int) __is_empty(N_), (int) __is_trivially_copyable(N_), (int) __is_final(N_), (int) __has_unique_object_representations(N_)); }').
watch(traits_of, object, [cpp], '{ typedef __remove_cvref(decltype(N_)) q_1; __builtin_printf("%d %d %d%d%d%d%d%d\\n", (int) sizeof(q_1), (int) alignof(q_1), (int) __is_aggregate(q_1), (int) __is_trivial(q_1), (int) __is_standard_layout(q_1), (int) __is_empty(q_1), (int) __is_trivially_copyable(q_1), (int) __is_final(q_1)); }').
watch(named, type, [cpp], '{ typedef N_ q_1; using q_2 = N_; N_ * q_3 = 0; const N_ * q_4 = q_3; N_ * q_5(N_ *); extern N_ * q_6(const N_ &); __builtin_printf("%d%d%d\\n", (int) __is_same(q_1, q_2), (int) (q_4 == 0), (int) sizeof(N_ *)); }').
watch(cast, type, [cpp], '{ N_ * q_1 = (N_ *) 0; q_1 = static_cast < N_ * > (0); q_1 = reinterpret_cast < N_ * > (0L); typedef N_ * q_2; q_1 = q_2(); __builtin_printf("%d\\n", (int) (q_1 == 0)); }').
watch(result_type, type, [cpp], '{ auto q_1 = [] (N_ * q_2) -> N_ * { return q_2; }; auto Q_() -> N_ *; __builtin_printf("%d\\n", (int) (q_1(0) == 0)); }').
watch(outer_of_type, type, [cpp], '{ :: N_ * q_1 = 0; __builtin_printf("%d%d\\n", (int) (q_1 == 0), (int) sizeof(:: N_)); }').
watch(argument, type, [cpp], '{ __builtin_printf("%d%d\\n", (int) q_size < N_ > (), (int) sizeof(q_box < N_ * >)); }').
watch(value_of, type, [cpp], '{ N_ q_1 = N_(); N_ q_2 { }; N_ q_3 = q_1; N_ * q_4 = new N_(q_3); const N_ & q_5 = * q_4; __builtin_printf("%d\\n", (int) (sizeof(q_5) == sizeof(q_2))); delete q_4; }').
watch(enum_cast, sort([enum]), [cpp], '{ N_ q_1 = (N_) 1; q_1 = N_(1); q_1 = static_cast < N_ > (1); N_ q_2[2] = { }; switch (q_1) { case (N_) 1 : __builtin_printf("%d%d\\n", (int) q_1, (int) sizeof(__underlying_type(N_))); default : ; } __builtin_printf("%d\\n", (int) q_2[1]); }').
watch(base_of, sort([struct]), [cpp], '{ struct q_1 : N_ { using N_::N_; char q_2; }; __builtin_printf("%d\\n", (int) sizeof(q_1)); }').
watch(end_of, sort([struct, union, enum]), [cpp], '{ K_ N_ * q_1 = 0; __builtin_printf("%d\\n", (int) noexcept(q_1->N_::~N_())); }').
watch(key, sort([struct, union, enum]), [c, cpp], '{ K_ N_ * q_1 = 0; const K_ N_ * q_2 = q_1; __builtin_printf("%d%d\\n", (int) (q_2 == 0), (int) sizeof(K_ N_)); }').
watch(type_inner, type, [cpp], '{ struct N_ { char q_1; char q_2; char q_3; }; __builtin_printf("%d\\n", (int) sizeof(N_)); { typedef char N_; __builtin_printf("%d\\n", (int) sizeof(N_)); } { int N_ = 5; __builtin_printf("%d\\n", N_); } auto q_4 = [] (int N_) { return N_; }; __builtin_printf("%d\\n", q_4(3)); }').
watch(type_member, type, [cpp], '{ struct q_1 { int N_; }; q_1 q_2 = { .N_ = 2 }; struct q_3 { struct N_ { char q_5; }; enum q_4 { q_6 }; }; __builtin_printf("%d%d\\n", q_2.N_, (int) sizeof(q_3::N_)); }').

%% ---- an enumerator ---------------------------------------------------------------------------------------

watch(number, enumerator, [c, cpp], '{ int q_1[(int) N_ * 0 + 3]; switch (0) { case (int) N_ * 0 : ; } __builtin_printf("%d%d%d\\n", (int) N_, (int) sizeof(N_), (int) sizeof(q_1)); }').
watch(number_type, enumerator, [cpp], '{ decltype(N_) q_1 = N_; auto q_2 = N_; const auto & q_3 = N_; __builtin_printf("%d%d%d\\n", (int) __is_enum(decltype(N_)), (int) __is_same(decltype(q_1), decltype(q_2)), (int) (q_3 == q_2)); }').
watch(number_inner, enumerator, [c, cpp], '{ int N_ = 9; __builtin_printf("%d\\n", N_); { enum { N_ = 6 }; __builtin_printf("%d\\n", (int) N_); } struct q_1 { int N_; } q_2 = { .N_ = 5 }; __builtin_printf("%d\\n", q_2.N_); }').
watch(number_taken, enumerator, [cpp], '{ auto q_1 = [] { return N_; }; __builtin_printf("%d%d\\n", (int) q_1(), (int) sizeof(q_1)); }').

%% ---- what a file begins with for them ----------------------------------------------------------------------

front(chosen, [cpp], 'template < class q_t > int q_over(q_t &) { return 1 + __is_const(q_t); } template < class q_t > int q_over(const q_t &&) { return 3; }').
front(argument, [cpp], 'template < class q_t > unsigned long q_size() { return sizeof(q_t); } template < class q_t > struct q_box { q_t q_a; char q_b; };').
front(brought, [cpp], 'namespace Q_ { extern char N_[5]; extern int q_0; }').
front(brought_type, [cpp], 'namespace Q_ { extern char N_[5]; extern int q_0; }').
front(called_space, [cpp], 'namespace Q_ { extern char N_[5]; extern int q_0; }').
front(called_space_type, [cpp], 'namespace Q_ { extern char N_[5]; extern int q_0; }').

%% ---- the pieces in a program -----------------------------------------------------------------------------

sa_groups(L, Gs) :- findall(G, ( ( watch(G, _, Ls, _) ; watch_file(G, _, Ls, _) ), memberchk(L, Ls) ), Gs0), sort(Gs0, Gs).

%% units, declarators and their like are the rules' own: a declaration that these do not see no rule changes either
sa_ready :- ( sp_loaded(sa_) -> true ; sp_rep(Rep), assertz(sp_loaded(sa_)), sw_code([apart:1], all, Rep, sa_, [tree/2, flat/2, units/2, declaration/3, enumerator/2, parameters/2, head_part/2, kind/3, path_to/4, find_types/1, find_function_types/1, find_objects/1], Cs), forall(member(c(_, C, _), Cs), assertz(C)) ).

sa_watched(L, G, Ws, Vs) :-
    sa_ready, nb_setval('$sa_n', 0), nb_setval('$sa_front', []), nb_setval('$sa_names', []), sa_tree(Ws, Ns0), sa_find_types(Ns0), sa_find_function_types(Ns0), sa_find_objects(Ns0), findall(F, sa_function(Ws, F), Fns0), sort(Fns0, Fns), nb_setval('$sa_functions', Fns), sa_list(Ns0, [], file, L, G, Ns), nb_getval('$sa_n', N), N > 0, sa_flat(Ns, Vs0),
    nb_getval('$sa_front', Fs0), reverse(Fs0, Fs), append(Fs, Fs1), append(Fs1, Vs0, Vs), !.
%% the declared names that got pieces, n(Kind, Name, Key) each, after sa_watched/4
sa_names(Ns) :- nb_getval('$sa_names', Ns0), sort(Ns0, Ns).
sa_function(Ws, F) :- append(_, [w(K, W, _), w(name, F, _), w(_, '(', _)|_], Ws), ( K == name -> true ; K == keyword -> \+ memberchk(W, [return, new, else, throw, case]) ; memberchk(W, ['*', '&']) ).
%% from the inside out: a unit's names are those that it had before its inner bodies got their pieces, so no piece gets pieces. A
%% body begins with those about its parameters
sa_list(Ns0, Ps, K, L, G, Ns) :-
    sa_in(Ns0, [], K, L, G, Ns1),
    (   memberchk(K, [body, file, space]) -> sa_units(Ns0, Us0), sa_units(Ns1, Us1), ( length(Us0, N), length(Us1, N) -> Us = Us0 ; Us = Us1 ), sa_behind_all(Us, Us1, K, L, G, Vs), findall(X, ( K == body, member(N1, Ps), sa_piece(object, N1, none, K, L, G, X) ), Bs), append(Bs, Vs, As), append(As, Ns)
    ;   Ns = Ns1 ).
%% what a statement that ends a list is followed by is never reached; a label or a case keeps its statement
sa_behind_all([], [], _, _, _, []).
sa_behind_all([U0|Us0], [U1|Us1], K, L, G, [U1|Vs]) :- findall(X, ( sa_named(U0, Kind, N, Key), sa_piece(Kind, N, Key, K, L, G, X) ), Xs), append(Xs, Vs1, Vs), sa_behind_all(Us0, Us1, K, L, G, Vs1).
sa_in([], _, _, _, _, []).
sa_in([X|Ns], P, W, L, G, [Y|Ms]) :-
    (   X = g(O, Is, C) -> sa_head_part(P, P0), ( P0 == [], O = w(_, '{', _), \+ memberchk(W, [body, file, space]) -> K = values ; sa_kind(O, P0, K) ), ( K == body, sa_head(P0, H) -> sa_parameters(H, Ps) ; Ps = [] ), sa_list(Is, Ps, K, L, G, Js), Y = g(O, Js, C), P1 = [X|P]
    ;   Y = X, ( X = w(_, ';', _) -> P1 = [] ; P1 = [X|P] ) ),
    sa_in(Ns, P1, W, L, G, Ms).
%% the parameters of the body that comes: a function's, a lambda's, a handler's; what is in an if or a loop is no list of them
sa_head([w(_, W, _)|P], H) :- memberchk(W, [const, noexcept, mutable, override, final]), !, sa_head(P, H).
sa_head([H|P], H) :- H = g(w(_, '(', _), _, _), \+ ( P = [w(_, W, _)|_], memberchk(W, [if, while, switch, for, constexpr]) ).
%% what a unit declares, or reaches by a path
sa_named(U, object, N, none) :- \+ ( U = [w(_, W, _)|_], memberchk(W, [template, if, for, while, switch, do]) ), sa_declaration(U, T, Ds), \+ ( member(w(_, X, _), T), memberchk(X, [typedef, extern, friend]) ), member(d(N, object, _), Ds).
sa_named(U, type, N, K) :- \+ member(w(_, template, _), U), append(_, [w(_, K, _)|R], U), memberchk(K, [struct, union, class, enum]), ( R = [w(_, K1, _)|R0], memberchk(K1, [class, struct]) -> true ; R0 = R ), R0 = [w(name, N, _)|R1], ( R1 = [g(w(_, '{', _), _, _)|_] ; R1 = [w(_, X, _)|_], memberchk(X, [':', final]), member(g(w(_, '{', _), _, _), R1) ), !.
sa_named(U, outside(T), N, path(A)) :- findall(A1-N1, sa_path_to(U, none, A1, N1), ANs0), sort(ANs0, ANs), member(A-N, ANs), nb_getval('$sa_functions', Fs), ( memberchk(N, Fs) -> T = function ; T = other ).
sa_named(U, through, N, none) :- findall(A1, ( sa_path_to(U, none, A1, _), A1 \== '::' ), As0), sort(As0, As), member(N, As).
sa_named([w(_, namespace, _), w(name, N, _), g(w(_, '{', _), _, _)|_], space, N, none).
sa_named(U, enumerator, N, none) :- append(_, [w(_, enum, _)|R], U), \+ ( R = [w(_, C, _)|_], memberchk(C, [class, struct]) ), append(_, [g(w(_, '{', _), Is, _)|_], R), !, sa_enumerator(Is, N).
sa_piece(Kind, N, Key, K, L, G, X) :-
    ( G = all(Gs) -> member(G0, Gs) ; G0 = G ), ( G0 = only(G1, Some) -> memberchk(n(Kind, N, Key), Some) ; G1 = G0 ), ( memberchk(Kind, [outside(_), through]) -> K == body ; true ),
    (   watch(G1, Kd, Ls, A), F = no ; K \== body, watch_file(G1, Kd, Ls, A), F = yes ), memberchk(L, Ls), ( Kd == Kind -> true ; Kd == outside -> Kind = outside(_) ; Kd = sort(Ks), Kind == type, memberchk(Key, Ks) ),
    nb_getval('$sa_n', C0), C is C0 + 1, nb_setval('$sa_n', C), nb_getval('$sa_names', Nm0), ( memberchk(n(Kind, N, Key), Nm0) -> true ; nb_setval('$sa_names', [n(Kind, N, Key)|Nm0]) ), atomic_list_concat([q_run, C], '_', Q), sa_text(A, N, Key, Q, Ws1),
    ( front(G1, Ls1, A1), memberchk(L, Ls1), sa_text(A1, N, Key, Q, Fs), nb_getval('$sa_front', Fs0), \+ memberchk(Fs, Fs0) -> nb_setval('$sa_front', [Fs|Fs0]) ; true ),
    (   ( K == body ; F == yes ) -> X = Ws1
    ;   sp_words('__attribute__((constructor)) static void', _, As0), sa_theirs(As0, As), append(As, [w(name, Q, 0), w(mark, '(', 0), w(keyword, void, 0), w(mark, ')', 0)|Ws1], X) ).
%% a word of a piece has the line 0, one of the program another: what a rule writes has the line of its place
sa_theirs(Ws0, Ws) :- findall(w(T, W, 0), member(w(T, W, _), Ws0), Ws).
sa_own(Ws, Os) :- findall(W, ( member(w(_, W, I), Ws), I \== 0 ), Os).
sa_text(A, N, Key, Q, Ws) :- sp_words(A, _, Ws9), sa_theirs(Ws9, Ws0), findall(Vs, ( member(W, Ws0), sa_word(W, N, Key, Q, Vs) ), Vss), append(Vss, Ws).
sa_word(w(T, W, I), N, Key, Q, Vs) :-
    ( W == 'N_' -> Vs = [w(T, N, I)] ; W == 'K_' -> Vs = [w(keyword, Key, I)] ; W == 'Q_' -> Vs = [w(T, Q, I)] ; W == 'P_' -> Key = path(A), ( A == '::' -> Vs = [w(mark, '::', I)] ; Vs = [w(name, A, I), w(mark, '::', I)] ) ; Vs = [w(T, W, I)] ).

%% ---- the proof over them ---------------------------------------------------------------------------------

%% A rule's programs, the short ones first; each with each group by itself. A text that the reference refuses must be refused after
%% the rule; there the group is asked about again for each of the names at which the reference takes it. Those texts that it
%% takes stand together in one program, which must stay the same, where the rule does in each what it does in the program
%% alone. Where such a program is another one, or says nothing, each of its groups is asked about by itself
sa_prove(Ns, Ps, Opts, Proofs) :-
    ( member(programs(M), Opts) -> true ; M = 30 ), ( member(words(K), Opts) -> true ; K = 400 ), sp_ready(Ns), sa_ready,
    findall(S-q(Id, L, Fl, Dir, Pre, Ws), ( member(p(Id, L, Fl, Dir, A), Ps), \+ sp_apart(A), sp_words(A, Pre, Ws), length(Ws, S), S =< K ), Qs0), msort(Qs0, Qs1), findall(I-Q, nth1(I, Qs1, _-Q), Qs),
    findall(I-N, ( member(N, Ns), sa_some(M, Qs, N, I) ), INs0), msort(INs0, INs), findall(I, member(I-_, INs), Is0), sort(Is0, Is),
    findall(g(I, G, Vs, Rs), ( member(I, Is), memberchk(I-q(_, L, _, _, _, Ws), Qs), sa_alone(I, INs, L, Ws, NOs), sa_groups(L, Gs), member(G, Gs), sa_changed(L, G, Ws, NOs, Vs, Rs) ), Cs1), sa_taken(Cs1, Qs, Opts, Ts1),
    findall(n(I, G, Nm), ( member(c(g(I, G, _, _), no), Ts1), memberchk(I-q(_, L, _, _, _, Ws), Qs), sa_watched(L, G, Ws, _), sa_names(Nms), Nms = [_, _|_], member(Nm, Nms) ), NGs),
    findall(g(I, n(G, Nm), Vs, []), ( member(n(I, G, Nm), NGs), memberchk(I-q(_, L, _, _, _, Ws), Qs), sa_watched(L, only(G, [Nm]), Ws, Vs) ), Cs2), sa_taken(Cs2, Qs, Opts, Ts2),
    findall(I-G, member(c(g(I, n(G, _), _, _), yes), Ts2), IGs0), sort(IGs0, IGs), findall(c(g(I, only(G, Nms), Vs, Rs), yes), ( member(I-G, IGs), findall(Nm, member(c(g(I, n(G, Nm), _, _), yes), Ts2), Nms), memberchk(I-q(_, L, _, _, _, Ws), Qs), sa_alone(I, INs, L, Ws, NOs), sa_changed(L, only(G, Nms), Ws, NOs, Vs, Rs) ), Ts3), append(Ts1, Ts3, Ts),
    %% refused before, refused after?
    findall(t(N, Id, G, x(L, Fl, Dir, A0, A1)), ( member(c(g(I, G, Vs, Rs), no), Ts1), memberchk(I-q(Id, L, Fl, Dir, Pre, _), Qs), member(N-_, Rs), sa_both(N, L, Pre, Vs, A0, A1) ), Us), findall(c(L, Fl, Dir, A1), member(t(_, _, _, x(L, Fl, Dir, _, A1)), Us), Uc), sa_syntax(Uc, Opts, Ok), findall(v(T, V), ( nth1(I, Us, T), ( memberchk(I, Ok) -> V = accepted ; V = both ) ), Vds0),
    findall(t(N, Id, Gs, x(L, Fl, Dir, A0, A1)), ( member(I-N, INs), memberchk(I-q(Id, L, Fl, Dir, Pre, Ws), Qs), length(Ws, S), findall(k(G, K1, Y), ( member(c(g(I, G, Vs1, Rs), yes), Ts), memberchk(N-Y, Rs), length(Vs1, S1), K1 is S1 - S ), Gs1), Gs1 \== [], sa_joined(N, L, Gs1, Ws, Vss), member(Gs-Vs, Vss), sa_both(N, L, Pre, Vs, A0, A1) ), Js), sa_asked(Js, Opts, Vds1),
    %% which of the pieces it is, and what those say that one of them silenced
    findall(t(N, Id, [G], x(L, Fl, Dir, A0, A1)), ( member(v(t(N, Id, Gs, _), V), Vds1), V \== same, Gs = [_, _|_], member(I-N, INs), memberchk(I-Q, Qs), Q = q(Id, L, Fl, Dir, Pre, Ws), member(G, Gs), sa_watched(L, G, Ws, Vs), sa_both(N, L, Pre, Vs, A0, A1) ), Zs), sa_asked(Zs, [more|Opts], Wds),
    findall(v(T, V), ( member(v(T, V), Vds1), T = t(N, Id, Gs, _), ( V == same -> true ; Gs = [_] -> true ; same_bad(V), \+ ( member(v(t(N, Id, _, _), V1), Wds), same_bad(V1) ) ) ), Vds2), append([Vds0, Vds2, Wds], All),
    findall(proof(N, NS, NK, Bad), ( member(N, Ns), findall(x, ( member(v(t(N, _, _, _), V0), All), memberchk(V0, [same, both]) ), Ss), length(Ss, NS), findall(x, member(v(t(N, _, _, _), skip), All), Kp), length(Kp, NK),
        findall(bad(Id-G, V, b(L, Fl, A0, A1)), ( member(v(t(N, Id, G0, x(L, Fl, _, A0, A1)), V), All), same_bad(V), sa_plain(G0, G) ), Bad) ), Proofs).
%% the groups' names, as they are told of
sa_plain(G0, G) :- ( is_list(G0) -> findall(P, ( member(X, G0), sa_plain(X, P) ), G) ; G0 = only(G, _) -> true ; G = G0 ).
%% what each rule makes of the program without a piece
sa_alone(I, INs, L, Ws, NOs) :- findall(N-Os, ( member(I-N, INs), sp_pass(N, L, Ws, Us), sa_own(Us, Os) ), NOs).
%% the program with the pieces of G, and the rules that change it: Rule-yes, where it does to the program's own words what it does
%% without the pieces, or Rule-no
sa_changed(L, G, Ws, NOs, Vs, Rs) :- sa_watched(L, G, Ws, Vs), findall(N-Y, ( member(N-Os, NOs), sp_pass(N, L, Vs, Us), Us \== Vs, ( sa_own(Us, Os) -> Y = yes ; Y = no ) ), Rs), Rs \== [].
sa_asked(Xs, Opts, Vds) :-
    ( Opts = [more|O1] -> true ; O1 = Opts ), findall(X, member(t(_, _, _, X), Xs), Ys), ( Ys == [] -> Vs = [] ; same_texts(Ys, O1, Vs) ), findall(v(T, V), ( nth1(I, Xs, T), memberchk(I-V, Vs) ), Vds).
sa_some(M, Qs, N, I) :- findall(I1, ( nb_setval('$sa_k', 0), member(I1-Q, Qs), nb_getval('$sa_k', K), ( K >= M -> !, fail ; true ), Q = q(_, L, _, _, _, Ws), sp_changes(N, L, Ws), K1 is K + 1, nb_setval('$sa_k', K1) ), Is), member(I, Is).
sa_both(N, L, Pre, Vs, A0, A1) :- sp_pass(N, L, Vs, Us), Us \== Vs, sp_text(Pre, Vs, A0), sp_text(Pre, Us, A1).
%% as many of them in one program as add two thousand words to it, while the rule still does in it what it does in the program alone;
%% else each by itself, and so each group that keeps the rule from some of its places
sa_joined(N, L, GKs, Ws, Vss) :-
    sp_pass(N, L, Ws, Us0), sa_own(Us0, Os), findall(G-K, member(k(G, K, yes), GKs), Ys), findall(G, member(k(G, _, no), GKs), Ss), sa_packed(Ys, 0, [], Packs),
    findall(Vs1, ( member(Gs, Packs), ( Gs = [_, _|_], sa_all(Gs, L, Ws, Vs), sp_pass(N, L, Vs, Us), sa_own(Us, Os) -> Vs1 = [Gs-Vs] ; findall([G]-Vs, ( member(G, Gs), sa_watched(L, G, Ws, Vs) ), Vs1) ) ), Vsss0), findall([G]-Vs, ( member(G, Ss), sa_watched(L, G, Ws, Vs) ), Vs2), append(Vsss0, [Vs2], Vsss), append(Vsss, Vss).
sa_packed([], _, P, Ps) :- ( P == [] -> Ps = [] ; reverse(P, Q), Ps = [Q] ).
sa_packed([G-K|GKs], S, P, Ps) :- S1 is S + K, ( P \== [], S1 > 2000 -> reverse(P, Q), Ps = [Q|Ps1], sa_packed(GKs, K, [G], Ps1) ; sa_packed(GKs, S1, [G|P], Ps) ).
%% each group's pieces are made of the program as it is
sa_all(Gs, L, Ws, Vs) :- sa_watched(L, all(Gs), Ws, Vs).

%% which of the texts the reference takes, without building them
sa_taken(Cs, Qs, Opts, Ts) :-
    findall(c(L, Fl, Dir, A), ( member(g(I, _, Vs, _), Cs), memberchk(I-q(_, L, Fl, Dir, Pre, _), Qs), sp_text(Pre, Vs, A) ), Xs), sa_syntax(Xs, Opts, Is), sa_marked(Cs, 1, Is, Ts).
%% the numbers of those of c(Lang, Flags, Dir, Text) that it takes
sa_syntax([], _, []) :- !.
sa_syntax(Xs, Opts, Is) :-
    ( member(work(W), Opts) -> true ; W = '.' ), ( member(jobs(J), Opts) -> true ; J = 2 ), memberchk(ref(C, Cxx), Opts), review_sh('rm -rf ''~w/s'' && mkdir -p ''~w/s''', [W, W], 60000, _, 0),
    findall(Ln, ( nth1(I, Xs, c(L, Fl, Dir, A)), ( L == c -> X = c, R = C ; X = cpp, R = Cxx ), format(atom(F), '~w/s/~w.~w', [W, I, X]), atom_codes(A, ACs), write_file_from_codes(F, ACs), atomic_list_concat(Fl, ' ', FlA), format(atom(Ln), 'timeout 60 ~w ~w -w -fsyntax-only -I ''~w'' ''~w'' > /dev/null 2>&1 && echo ~w\n', [R, FlA, Dir, F, I]) ), Lns),
    atomic_list_concat(Lns, LA), atom_codes(LA, LCs), format(atom(LF), '~w/s/list', [W]), write_file_from_codes(LF, LCs),
    review_sh('split -a 4 -l 25 ''~w'' ''~w/s/l.'' && ls ''~w''/s/l.* | tr ''\\n'' ''\\0'' | nice -n 5 xargs -0 -P ~w -n 1 sh', [LF, W, W, J], 1200000, O, _), atomic_list_concat(OLs, '\n', O), findall(I, ( member(OL, OLs), atom_number(OL, I) ), Is0), sort(Is0, Is).
sa_marked([], _, _, []).
sa_marked([C|Cs], I, Is, [c(C, Y)|Ts]) :- I1 is I + 1, ( Is = [I|Is1] -> Y = yes ; Is1 = Is, Y = no ), sa_marked(Cs, I1, Is1, Ts).

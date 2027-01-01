%% coding/repo/test.pl -- the loop that mends a translator, its local checks (coding/repo/: todo.pl, pick.pl, mend.pl,
%% mend_step.pl, and what these stand on).
%%
%%     sh run-tests.sh mend
%%
%% No model and no network. What is asked of a reference compiler needs clang++ on the path and is skipped without it. The
%% repository that the loop works on is the small translator in coding/repo/toy, with three steps behind it (history.sh): the
%% loop reads its list, selects a task, mends it, makes the next step, and does it all again over that step.
:- use_module(library(process)).
:- use_module(library(os)).
:- use_module('coding/repo/mend.pl').
:- use_module('coding/repo/mend_step.pl').
:- use_module('coding/repo/pick.pl').
:- use_module('coding/repo/same_prove.pl').
:- use_module('coding/repo/same_watch.pl').
:- use_module('coding/repo/same_learn.pl').
:- use_module('coding/repo/seek.pl').
:- use_module('coding/repo/same_write.pl').

main :- test_mend, checks_done.

%% 2.102.0: the loop mends a translator by itself (coding/repo/mend.pl): what a rule's code does to a program, the form
%% of a translator's words from its own list, a rule's clause in another translator's words, and the whole of it on the
%% small translator in coding/repo/toy
test_mend :-
    p_mend_rules, p_mend_kept, p_mend_learn, p_mend_words,
    os_pid(Pid), format(atom(D), '/tmp/ep_mend_test_~w', [Pid]),
    ( proc_run('command -v clang++ && command -v xargs', 10000, _, 0) -> format(atom(Mp), 'mkdir -p ''~w''', [D]), proc_run(Mp, 10000, _, 0), p_mend_proof(D), p_mend_small(D), p_mend_cases(D), p_mend_toy(D) ; format("  SKIP the loop on the small translator: no clang++ or xargs~n") ), !.

% cocolint: Z1 -- a list of texts; this file is loaded, and no knowledge base has its clauses
p_mend_rules :-
    sw_names_all(Ns), sp_ready([apart:1, apart:3, apart:4, using:2, using:3, bare:2, defined:1, defined:2|Ns]),
    forall(member(R/L-A-B, [
        typedef/'an unnamed struct'-'typedef struct { int a; } T;\nint main() { T t; return 0; }\n'-'struct T { int a; };\ntypedef struct T T;\nint main() { T t; return 0; }\n',
        typedef/'two names'-'typedef struct { int a; } T, * P;\n'-'struct T { int a; };\ntypedef struct T T, * P;\n',
        typedef/'a named class'-'typedef struct S { int f() { return 1; } } T;\n'-'struct S { int f() { return 1; } };\ntypedef struct S T;\n',
        (apart:3)/'a path beside a local'-'namespace n { int t = 3; }\nint main() { int t = 1; return n::t + t; }\n'-'namespace n { int t = 3; }\nint main() { int t__1 = 1; return n::t + t__1; }\n',
        apart/'no path, no change'-'int t;\nint main() { int t = 1; return t; }\n'-'int t;\nint main() { int t = 1; return t; }\n',
        (apart:3)/'a for'-'namespace n { int i = 3; }\nint main() { for (int i = 0; i < n::i; i++); return 0; }\n'-'namespace n { int i = 3; }\nint main() { for (int i__1 = 0; i__1 < n::i; i__1++); return 0; }\n',
        (apart:3)/'a parameter'-'namespace n { int t = 3; }\nint f(int t) { return n::t + t; }\n'-'namespace n { int t = 3; }\nint f(int t__1) { return n::t + t__1; }\n',
        (apart:3)/'a using in a block inside brings another, no change'-'namespace n { int t = 3; }\nint main() { int t = 1; { using n::t; t++; } return t; }\n'-'namespace n { int t = 3; }\nint main() { int t = 1; { using n::t; t++; } return t; }\n',
        (apart:3)/'an enumerator that its enumeration names, no change'-'enum E { A = 1 };\nint main() { enum F { A = 5 }; return F::A + ::A; }\n'-'enum E { A = 1 };\nint main() { enum F { A = 5 }; return F::A + ::A; }\n',
        (apart:3)/'a path that names nothing, no change'-'namespace n { int v = 2; }\nint main() { int & v = ::v; return v; }\n'-'namespace n { int v = 2; }\nint main() { int & v = ::v; return v; }\n',
        (apart:3)/'... nor in its namespace, no change'-'namespace n { int w = 2; }\nint main() { int v = 1; return v + n::v; }\n'-'namespace n { int w = 2; }\nint main() { int v = 1; return v + n::v; }\n',
        (apart:3)/'a name of an extern "C"'-'extern "C" { int t; }\nint main() { int t = 1; return ::t + t; }\n'-'extern "C" { int t; }\nint main() { int t__1 = 1; return ::t + t__1; }\n',
        (apart:3)/'... and one of an unnamed namespace, by a path of its own'-'namespace { int t; }\nnamespace m { inline namespace k { int s; } }\nint main() { int t = 1; int s = 2; return ::t + t + m::s + s; }\n'-'namespace { int t; }\nnamespace m { inline namespace k { int s; } }\nint main() { int t__1 = 1; int s__2 = 2; return ::t + t__1 + m::s + s__2; }\n',
        enum_apart/'a block''s enumeration'-'enum E { A = 1 };\nint main() { enum E { A = 7 }; return A; }\n'-'enum E { A = 1 };\nint main() { enum E__2 { A__1 = 7 }; return A__1; }\n',
        enum_apart/'an object has the name too, no change'-'int main() { int s = 0; { enum s { A = 1 }; s += sizeof(enum s); } return s; }\n'-'int main() { int s = 0; { enum s { A = 1 }; s += sizeof(enum s); } return s; }\n',
        object/'an unnamed union, a struct in it'-'static union { int m; struct { int a; }; };\nint f() { int m = 1; return m + a; }\nint g() { return m; }\n'-'static union { int m; struct { int a; } s__2; } u__1;\nint f() { int m = 1; return m + u__1.s__2.a; }\nint g() { return u__1.m; }\n',
        object/'through its namespace'-'namespace n { static union { int x; }; }\nint f() { return n::x; }\n'-'namespace n { static union { int x; } u__1; }\nint f() { return n::u__1.x; }\n',
        object/'one that a lambda captures is no program, no change'-'int main() { union { int i; unsigned u; }; i = 5; auto f = [=] { return i + 1; }; return f(); }\n'-'int main() { union { int i; unsigned u; }; i = 5; auto f = [=] { return i + 1; }; return f(); }\n',
        object/'one of the file without static is none, no change'-'union { int a; };\nint main() { return a; }\n'-'union { int a; };\nint main() { return a; }\n',
        (apart:4)/'a word of the compiler''s own is no name, no change'-'int g __attribute__((unused));\nint main() { static int s __attribute__((used)) = 1; return s; }\n'-'int g __attribute__((unused));\nint main() { static int s __attribute__((used)) = 1; return s; }\n',
        (apart:4)/'an object of its type''s name, no change'-'struct T { int a; };\nint main() { T T; T.a = 0; return T.a; }\n'-'struct T { int a; };\nint main() { T T; T.a = 0; return T.a; }\n',
        (apart:4)/'a template''s argument is no object'-'struct S { int a; };\nint main() { P < const S, int > p; int a = 1; return a; }\n'-'struct S { int a; };\nint main() { P < const S, int > p; int a = 1; return a; }\n',
        class/'a class with no name in a body'-'int main() { struct { int a; int f() { return a; } } o = { 1 }; return o.f(); }\n'-'int main() { struct t__1 { int a; int f() { return a; } }; struct t__1 o = { 1 }; return o.f(); }\n',
        class/'... and one of the file, whose name no other unit sees'-'struct { int a; int f() { return a; } } o = { 1 };\n'-'namespace { struct t__1 { int a; int f() { return a; } }; }\nstruct t__1 o = { 1 };\n',
        tag/'in a function that other units may have too, no change'-'inline int f() { struct { int a; } o = { 1 }; return o.a; }\n'-'inline int f() { struct { int a; } o = { 1 }; return o.a; }\n',
        tag/'... in a member of a named class'-'struct S { int f() { struct { int a; } o = { 1 }; return o.a; } };\n'-'struct S { int f() { struct { int a; } o = { 1 }; return o.a; } };\n',
        tag/'in any other body'-'int f() { struct { int a; } o = { 1 }; return o.a; }\n'-'int f() { struct t__1 { int a; } o = { 1 }; return o.a; }\n',
        (apart:3)/'a static object of a function that other units may have too, no change'-'namespace n { int t = 3; }\ninline int f() { static int t = 1; return n::t + t; }\n'-'namespace n { int t = 3; }\ninline int f() { static int t = 1; return n::t + t; }\n',
        (apart:3)/'... any other of its objects'-'namespace n { int t = 3; }\ninline int f() { int t = 1; return n::t + t; }\n'-'namespace n { int t = 3; }\ninline int f() { int t__1 = 1; return n::t + t__1; }\n',
        range/'rows'-'int g[2][3];\nint main() { int s = 0; for (auto & r : g) for (int e : r) s += e; return s; }\n'-'int g[2][3];\nint main() { int s = 0; for (unsigned long i__1 = 0; i__1 < sizeof g / sizeof * g; ++ i__1) { auto & r = g[i__1]; for (int e : r) s += e; } return s; }\n',
        range/'one dimension, no change'-'int g[2];\nint main() { for (int e : g) return e; }\n'-'int g[2];\nint main() { for (int e : g) return e; }\n',
        block/'a loop''s statement'-'int main() { for (;;) break; return 0; }\n'-'int main() { for (;;) { break; } return 0; }\n',
        arrow/'a member'-'int f(struct S * p) { return p->a; }\n'-'int f(struct S * p) { return (* p).a; }\n',
        arrow/'after a path, no change'-'namespace n { struct S * p; }\nint f() { return n::p->a; }\n'-'namespace n { struct S * p; }\nint f() { return n::p->a; }\n',
        arrow/'after a member, no change'-'struct S { int a; S * p; };\nint f(S s) { return s.p->a; }\n'-'struct S { int a; S * p; };\nint f(S s) { return s.p->a; }\n',
        attribute/'a hint'-'int f() { int x __attribute__((unused)) = 1; return 0; }\n'-'int f() { int x = 1; return 0; }\n',
        unnamed_ns/'a name and a using'-'namespace { int a; }\n'-'namespace n__0 { int a; }\nusing namespace n__0;\n',
        object/'a lambda''s parameter is its own'-'static union { int m; int k; };\nint main() { auto f = [](int m) { return m + k; }; return f(1); }\n'-'static union { int m; int k; } u__1;\nint main() { auto f = [](int m) { return m + u__1.k; }; return f(1); }\n',
        object/'after `::'' too'-'static union { int m; };\nint main() { int m = 1; return m + ::m; }\n'-'static union { int m; } u__1;\nint main() { int m = 1; return m + ::u__1.m; }\n',
        range/'a vector of vectors is no array'-'int main() { V < V < int > > m; m[3][0] = 9; for (auto & r : m) f(r); }\n'-'int main() { V < V < int > > m; m[3][0] = 9; for (auto & r : m) f(r); }\n',
        tag_apart/'an object of its type''s name'-'int main() { enum class s { t = 5 }; int s = 9; return s + (int) s::t; }\n'-'int main() { enum class s__1 { t = 5 }; int s = 9; return s + (int) s__1::t; }\n',
        tag_apart/'a type of the file, whose name other files know, no change'-'struct S { int k; };\nint S = 3;\nint f(struct S * p);\n'-'struct S { int k; };\nint S = 3;\nint f(struct S * p);\n',
        alias/'a namespace with a member of its name'-'namespace n { enum class n { t = 5 }; int v; }\nint main() { return (int) n::n::t + n::v; }\n'-'namespace n { enum class n { t = 5 }; int v; }\nnamespace n__1 = n;\nint main() { return (int) n__1::n::t + n__1::v; }\n',
        using/'a path alone, no change'-'namespace n { int v; }\nint main() { int w = n::v; return w; }\n'-'namespace n { int v; }\nint main() { int w = n::v; return w; }\n',
        (using:3)/'a path in a block'-'namespace n { int v; }\nint main() { int w = n::v; return w; }\n'-'namespace n { int v; }\nint main() { using n::v; int w = v; return w; }\n',
        (using:3)/'not inside the braces of a value'-'namespace n { int v; }\nint main() { int w { n::v }; auto f = [](int a) -> int { return n::v + a; }; return f(w); }\n'-'namespace n { int v; }\nint main() { using n::v; int w { v }; auto f = [](int a)->int { return v + a; }; return f(w); }\n',
        (using:3)/'not beside a local of the name'-'namespace n { int v; }\nint main() { int v = 1; return n::v; }\n'-'namespace n { int v; }\nint main() { int v = 1; return n::v; }\n',
        (using:2)/'what a decltype asks'-'namespace n { int v; }\nint main() { decltype(n::v) w = 2; return w; }\n'-'namespace n { int v; }\nint main() { using n::v; decltype(v) w = 2; return w; }\n',
        (using:2)/'a path that begins at a decltype is not the file''s, no change'-'struct S { using e = int; } s;\nint main() { decltype(s)::e x = 3; return x; }\n'-'struct S { using e = int; } s;\nint main() { decltype(s) ::e x = 3; return x; }\n',
        (using:2)/'... beside one that is'-'typedef int e;\nstruct S { using e = int; } s;\nint main() { decltype(s)::e x = sizeof(decltype(::e())); return x; }\n'-'typedef int e;\nstruct S { using e = int; } s;\nint main() { using ::e; decltype(s) ::e x = sizeof(decltype(e())); return x; }\n',
        (using:3)/'a directive in a block inside, no change'-'namespace c { namespace d { int q; } }\nint main() { { using namespace c::d; q = 1; } return 0; }\n'-'namespace c { namespace d { int q; } }\nint main() { { using namespace c::d; q = 1; } return 0; }\n',
        defined/'two objects after one class'-'struct T { int a; } a = { 1 }, * p = & a;\n'-'struct T { int a; };\nstruct T a = { 1 }, * p = & a;\n',
        defined/'an object of its class''s name'-'struct T { int a; } T = { 1 };\n'-'struct T { int a; };\nstruct T T = { 1 };\n',
        defined/'with what stands before it'-'static const struct B { int a; } b;\n'-'struct B { int a; };\nstatic const struct B b;\n',
        (defined:2)/'a class whose own `;'' is missing is no class with objects, no change'-'struct S { int a; }\nint main() { return 0; }\n'-'struct S { int a; } int main() { return 0; }\n',
        (defined:2)/'... nor before another object'-'struct S { int a; }\nS s;\n'-'struct S { int a; } S s;\n',
        (defined:1)/'a member of a class that is only declared, no change'-'struct I;\nunion U { int a; I i; } u;\n'-'struct I;\nunion U { int a; I i; } u;\n',
        (defined:1)/'... and one that is defined later'-'struct I;\nstruct I { int b; };\nunion U { int a; I i; } u;\n'-'struct I;\nstruct I { int b; };\nunion U { int a; I i; };\nunion U u;\n',
        (defined:2)/'a class with one name for an object and a function, no change'-'struct A { int a; int a() { return 1; } } x;\n'-'struct A { int a; int a() { return 1; } } x;\n',
        (defined:2)/'... in a class inside it too'-'struct A { struct B { int a; int a(); } in; } x;\n'-'struct A { struct B { int a; int a(); } in; } x;\n',
        (defined:2)/'... functions of one name are right'-'struct A { int a(); int a(int); } x;\n'-'struct A { int a(); int a(int); };\nstruct A x;\n',
        defined/'inside a class, no change'-'struct A { static const struct B { int a; } b; };\n'-'struct A { static const struct B { int a; } b; };\n',
        tag/'a program that asks how a type is spelled, no change'-'struct { int a; } b;\nint main() { return puts(typeid(b).name()); }\n'-'struct { int a; } b;\nint main() { return puts(typeid(b).name()); }\n',
        using/'only the unit that needs it'-'namespace n { int v; }\nint main() { int a = n::v; int * w = & n::v; return n::v + * w; }\n'-'namespace n { int v; }\nint main() { int a = n::v; using n::v; int * w = & v; return n::v + * w; }\n',
        defined/'a typedef, no change'-'typedef struct T { int a; } U;\n'-'typedef struct T { int a; } U;\n',
        function/'a class with none around one that has'-'struct A { struct B { int f() { return 1; } }; B b; };\n'-'struct A { static void f__1(); struct B { int f() { return 1; } }; B b; };\n',
        (function:1)/'an unnamed union with an attribute is a member with no name still, and has none'-'struct T { union { struct { int a; int m() { return a; } } in; float f; } __attribute__((aligned(16))); int k; };\n'-'struct T { static void f__1(); union { struct { int a; int m() { return a; } } in; float f; } __attribute__((aligned(16))); int k; };\n',
        (defined:2)/'a class whose name an enumerator hides is said after its key'-'int main() { enum { S = 3 }; struct S { int a; } * s; s = 0; return S; }\n'-'int main() { enum { S = 3 }; struct S { int a; }; struct S * s; s = 0; return S; }\n',
        function/'one that has, no change'-'struct A { A(); struct B { int f() { return 1; } }; B b; };\n'-'struct A { A(); struct B { int f() { return 1; } }; B b; };\n',
        key/'a name after its enumeration'-'int main() { enum F { A = 2 }; F e = A; const F * p = & e; return sizeof(F) + (int) (F) 1 + F::A + F(1); }\n'-'int main() { enum F { A = 2 }; enum F e = A; const enum F * p = & e; return sizeof(enum F) + (int)(enum F) 1 + F::A + F(1); }\n',
        key/'a scoped one'-'int main() { enum class F { A = 2 }; F e = F::A; return (int) e; }\n'-'int main() { enum class F { A = 2 }; enum F e = F::A; return (int) e; }\n',
        key/'an object has the name too, no change'-'int main() { enum F { A = 2 }; { int F = 3; f(1, F); } return 0; }\n'-'int main() { enum F { A = 2 }; { int F = 3; f(1, F); } return 0; }\n',
        key/'an enumerator has the name too and hides the type, no change'-'int main() { enum A { A = 2 }; A e = A; return e; }\n'-'int main() { enum A { A = 2 }; A e = A; return e; }\n',
        bare/'an address of the file''s'-'int v;\nint main() { int * p = & ::v; return * p + v; }\n'-'int v;\nint main() { int * p = & v; return * p + v; }\n',
        (bare:2)/'an index'-'int t[3];\nint f(int i) { return ::t[i]; }\n'-'int t[3];\nint f(int i) { return t[i]; }\n',
        bare/'a name that only a namespace has, no change'-'namespace n { int v; int * f() { return & ::v; } }\n'-'namespace n { int v; int * f() { return & ::v; } }\n',
        (using:3)/'a path to what its namespace does not have, no change'-'namespace n { int w; }\nint main() { int a = n::v; return a; }\n'-'namespace n { int w; }\nint main() { int a = n::v; return a; }\n',
        (bare:2)/'the statement declares the name, no change'-'int d;\nint main() { decltype((::d)) d = ::d; return d; }\n'-'int d;\nint main() { decltype((::d)) d = ::d; return d; }\n',
        (bare:2)/'a parameter has the name, no change'-'int t[3];\nint f(int t) { return ::t[t]; }\n'-'int t[3];\nint f(int t) { return ::t[t]; }\n',
        ref_init/'in ( ), and the compiler is asked whether the types are one'-'namespace n { int v; }\nint main() { int & w(n::v); return w; }\n'-'namespace n { int v; }\nint main() { int & w = n::v; static_assert(__is_same(const volatile decltype(n::v) &, const volatile int &)); return w; }\n',
        ref_init/'a function is none'-'struct S { };\nint & w(S);\n'-'struct S { };\nint & w(S);\n',
        value/'an enumerator'-'enum { t = 11 };\nint main() { const auto & r = t; return r; }\n'-'enum { t = 11 };\nint main() { const auto r__1 = t; const auto & r = r__1; return r; }\n',
        value/'one with && is one to a value that may be changed'-'int main() { int && r = 3; r++; return r; }\n'-'int main() { int r__1 = 3; int && r = static_cast < decltype(r__1) && > (r__1); r++; return r; }\n',
        value/'a class''s object is made of a value, and lives as long'-'struct S { S(int); ~S(); };\nint main() { const S & r = 5; return 0; }\n'-'struct S { S(int); ~S(); };\nint main() { const S r__1 = 5; const S & r = r__1; return 0; }\n',
        value/'a parameter has the enumerator''s name, no change'-'enum { t = 1 };\nint f(int t) { const int & r = t; t = 9; return r; }\n'-'enum { t = 1 };\nint f(int t) { const int & r = t; t = 9; return r; }\n',
        value/'the body of a function that gives an enumeration is no list of one, no change'-'enum E { a };\nenum E f(int x) { x = 5; const int & r = x; x = 9; return a; }\n'-'enum E { a };\nenum E f(int x) { x = 5; const int & r = x; x = 9; return a; }\n',
        value/'a member of a class with an attribute, no change'-'struct alignas(8) { int x; const int & r = 5; } d { 1 };\n'-'struct alignas(8) { int x; const int & r = 5; } d { 1 };\n',
        ref_init/'an object of another type would be made, no change'-'int x;\nint main() { const long & w { x }; return w; }\n'-'int x;\nint main() { const long & w { x }; return w; }\n',
        ref_init/'two objects are no type, no change'-'struct M { M operator&(M); } T, f;\nint x;\nvoid g() { struct T { }; }\nint main() { T & f(x); }\n'-'struct M { M operator & (M); } T, f;\nint x;\nvoid g() { struct T { }; }\nint main() { T & f(x); }\n',
        (apart:1)/'a reference with the name of what it is bound to'-'namespace n { int v = 2; }\nint main() { int & v = n::v; v = 8; return n::v; }\n'-'namespace n { int v = 2; }\nint main() { int & v__1 = n::v; v__1 = 8; return n::v; }\n',
        (apart:1)/'... an object, no change'-'namespace n { int v = 2; }\nint main() { int v = n::v; return v; }\n'-'namespace n { int v = 2; }\nint main() { int v = n::v; return v; }\n',
        (apart:3)/'an attribute''s word, no change'-'int packed = 3;\nint main() { int packed = 1; struct __attribute__((packed)) S { char a; int b; }; return ::packed + packed + sizeof(S); }\n'-'int packed = 3;\nint main() { int packed = 1; struct __attribute__((packed)) S { char a; int b; }; return ::packed + packed + sizeof(S); }\n',
        (apart:3)/'a member of a class''s base, no change'-'int t;\nint main() { static int t = 1; struct B { int t; }; struct D : B { int f() { return t; } }; return ::t + t; }\n'-'int t;\nint main() { static int t = 1; struct B { int t; }; struct D : B { int f() { return t; } }; return ::t + t; }\n',
        (apart:3)/'a block says the file''s name again, no change'-'int t;\nint main() { int t = 1; { extern int t; t = 5; } return ::t + t; }\n'-'int t;\nint main() { int t = 1; { extern int t; t = 5; } return ::t + t; }\n',
        (bare:2)/'a member behind `public:'' has the name, no change'-'int a[2];\nclass S { public: int a[2]; int g() { return ::a[1]; } };\n'-'int a[2];\nclass S { public : int a[2]; int g() { return ::a[1]; } };\n',
        (bare:2)/'a template''s parameter has it, no change'-'int a[2];\ntemplate < int a > int f() { return sizeof(decltype(::a)); }\n'-'int a[2];\ntemplate < int a > int f() { return sizeof(decltype(::a)); }\n',
        alias/'another namespace of that name inside one, no change'-'namespace n { int n; int v; }\nnamespace m { namespace n { int w; } int x = n::w; }\n'-'namespace n { int n; int v; }\nnamespace m { namespace n { int w; } int x = n::w; }\n'
        ]), ( sp_prefix(R, Rp), atomic_list_concat(['$', Rp, fresh], G), nb_setval(G, 0), ( sp_said(R, A, X0), sp_words(A, _, Xw), sp_pass(R, Xw, Xv), ( ground(Xv) -> p_unmarked(X0, X) ; X = 'a word with no line' ) -> true ; X = none ), format(atom(Nm), 'the rule ~w: ~w', [R, L]), check(Nm, X, B) )),
    %% a rule with a part for each language: in C a type's name is in no symbol
    nb_setval('$sp_tag_apart_1_fresh', 0), sp_words('struct S { int k; };\nint S = 3;\nint f(struct S * p);\n', Pr8, Ws8), ( sp_pass(tag_apart, c, Ws8, Vs8), sp_text(Pr8, Vs8, T80), p_unmarked(T80, T8) -> true ; T8 = none ),
    check('the rule tag_apart: ... in C it may have another', T8, 'struct S__1 { int k; };\nint S = 3;\nint f(struct S__1 * p);\n'),
    sp_words('int main(void) { int s = sizeof(enum E { C = 9 }) + C; return s; }\n', Pr9, Ws9), ( sp_pass(hoist, c, Ws9, Vs9), sp_text(Pr9, Vs9, T9) -> true ; T9 = none ), check('the rule hoist: a type in sizeof, in C', T9, 'int main(void) { enum E { C = 9 }; int s = sizeof(enum E) + C; return s; }\n'),
    ( sp_lang(hoist, cpp) -> L9 = both ; L9 = c ), check('... C++ refuses such a program, and it is not made one', L9, c),
    %% two rules in one pass, where the second has its place only when the first has made it
    sp_rep(Rp2), sw_code([apart:3, bare:2], all, Rp2, both_, [by/3], Cs2), forall(member(c(_, C2, _), Cs2), assertz(C2)), nb_setval('$both_fresh', 0),
    P2 = 'int i[3];\nint f(int i) { return ::i[i]; }\n', sp_words(P2, Pr2, Ws2), nb_setval('$sp_lang', cpp), ( both_by(all, Ws2, Vs2), sp_text(Pr2, Vs2, T20), p_unmarked(T20, T2) -> true ; T2 = none ),
    check('a rule takes the place that another has made', T2, 'int i[3];\nint f(int i__1) { return i[i__1]; }\n'),
    mend_less([apart:2, tag:1, value:1], [apart:2, tag:1], Less), check('a rule that loses a program goes back to its narrower condition, or out', Less, [apart:1, value:1]),
    sw_names_all(As), ( member(N1, As), sw_why(N1, []) -> W1 = N1 ; W1 = none ), check('each rule has its reason in the language''s words', W1, none).

%% a made name without the file's mark at its end: t__1 for t__1_4711
p_unmarked(A, B) :- atomic_list_concat([P|Ps], '__', A), findall(Y, ( member(X, Ps), ( atom_codes(X, Cs), p_digits(Cs, Ds, [0'_|R]), Ds \== [], p_digits(R, Es, R1), Es \== [] -> append(Ds, R1, Zs), atom_codes(Y, Zs) ; Y = X ) ), Ys), atomic_list_concat([P|Ys], '__', B).
p_digits([C|Cs], [C|Ds], R) :- C >= 0'0, C =< 0'9, !, p_digits(Cs, Ds, R).
p_digits(R, [], R).

%% a rule is a claim, and the reference says whether it holds: one that is right, and one that is wrong on purpose
p_mend_proof(D) :-
    sw_data(Ts), nb_setval('$sw_data', [t(same(plus_minus, [c, cpp], tail, ['+', r(R)], ['-', r(R)], [], 'a sum is a difference'), ['R' = R]), t(same(static_gone, [c, cpp], tail, [static, r(R)], [r(R)], [], 'a static function is any other'), ['R' = R]), t(same(int_gone, [c, cpp], tail, [int, int, r(R)], [int, r(R)], [], 'a type said twice is that type'), ['R' = R]),
        t(same(type_gone, [cpp], scope([file], _, Us, Us1), [r(U)], [r(U1)], [defines(U, T), memberchk(T, ['S']), other(T, M), renamed_units([U|Us], type, T, M, [U1|Us1])], 'a type may have any name'), ['Us' = Us, 'Us1' = Us1, 'U' = U, 'U1' = U1, 'T' = T, 'M' = M])|Ts]),
    format(atom(W), '~w/proof', [D]),
    same_prove([hoist, plus_minus, static_gone, int_gone, type_gone], [p(seven, cpp, [], D, 'struct S { int k; };\nint main() { S s = { 4 }; return s.k - 4; }\n'), p(five, c, [], D, 'int int main(void) { return 0; }\n'), p(six, c, [], D, 'int main(void) { int s = sizeof(enum E { C = 9 }) + D; return s; }\n'), p(four, c, [], D, 'static int g(void) { return 3; }\nint main(void) { return g() - 3; }\n'), p(one, c, [], D, 'int main(void) { int s = sizeof(enum E { C = 9 }) + C; return s - 13; }\n'), p(two, c, [], D, 'int main(void) { return 0 + 0; }\n'), p(three, c, [], D, 'int main(void) { return __LINE__ + 1; }\n')], [work(W), jobs(2), ref(clang, 'clang++')], Prs),
    %% ... and what the rules together make of the repository's own programs, where the translator's door would hide it
    format(atom(Ba), '~w/texts', [D]), format(atom(Fx), '~w/x.cpp', [Ba]), make_directory(Ba), atom_codes('int main() { return 3 + 3; }\n', Xc), write_file_from_codes(Fx, Xc), nb_setval('$md', md(D, Ba, target(cc(none, none), ref(clang, 'clang++'), none), 2)), nb_setval('$md_n', 500), nb_setval('$md_proved', 0),
    ( sp_ready([hoist:1, plus_minus:1]), mend_texts([hoist:1, plus_minus:1], [l('x.cpp', [], cpp, [plus_minus])], Ou7) -> findall(R7, member(R7-_, Ou7), Out7) ; Out7 = none ), check('a rule that is wrong in a program of the repository is found by its text, whatever the translator says of it', Out7, [plus_minus:1]),
    nb_setval('$sw_data', Ts), findall(pr(N, S, K, Bs), ( member(proof(N, S, K, Bad), Prs), findall(Id-V, member(bad(Id, V, _), Bad), Bs) ), Got),
    check('a rule is proved by the reference, a wrong one is found; one whose program answers the same is wrong where another file sees it, by a type''s name too, or where the language refuses the program', Got,
          [pr(hoist, 2, 0, []), pr(plus_minus, 2, 0, [one-differs]), pr(static_gone, 0, 0, [four-outside]), pr(int_gone, 0, 0, [five-accepted]), pr(type_gone, 1, 0, [(seven-seen)-outside])]).

%% 2.105.0: programs that a rule leaves as they are
p_mend_kept :-
    findall(R, ( p_kept(R, _, _), R = _:_ ), Rs0), sort(Rs0, Rs), sp_ready(Rs), forall(p_kept(R, T, A), ( ( sp_fires(R, cpp, A) -> X = changed ; X = kept ), format(atom(Nm), 'the rule ~w leaves it: ~w', [R, T]), check(Nm, X, kept) )).
p_kept(apart:4, 'a parameter with its type''s name', 'struct T { int a; };\nint f(T T) { return T.a + sizeof(::T); }\n').
p_kept(apart:4, '... behind another one', 'struct T { int a; };\nint f(int a, T T) { return a + T.a + sizeof(::T); }\n').
p_kept(apart:4, '... whose type it is', 'struct T { int a; };\nint f(T a, int T) { return a.a + T + sizeof(::T); }\n').
p_kept(apart:4, 'a loop''s name that is its type''s', 'struct T { int a; };\nint main() { for (T T = { 4 }; T.a < 6; ++ T.a) f(sizeof(::T)); }\n').
p_kept(apart:4, 'a name that a declarator before its own says', 'int t = 7;\nint main() { int a = t, t = 3; return a + t + ::t; }\n').
p_kept(apart:4, 'a loop over what has its name', 'int t[2];\nint main() { for (int t : t) f(t, ::t); }\n').
p_kept(apart:4, 'a value of a constructor''s, no parameter', 'template < typename T > struct G { G(T *) { } };\nint twice(int x) { return 2 * x; }\nstruct F { G < int(int) > f_; F() : f_(G < int(int) > (twice)) { } };\nint main() { return ::twice(0); }\n').
p_kept(using:3, 'in the else of an if that declares the name', 'const int t = 100;\nint f() { if (int t = 44; t > 1) g(t); else { g(::t); } return 0; }\n').
p_kept(using:3, 'where a loop''s head declares it as its second', 'int t;\nint f() { for (int w = 1, t = 0; t < 2; t += w) { g(::t); } return 0; }\n').
p_kept(using:3, 'behind what may be a declaration of it', 'namespace n { struct S { int a; } v = { 2 }; void g() { int S = 1; } }\nint main() { using n::S; S & v = n::v; return n::v.a; }\n').
p_kept(using:3, 'where a parameter has its type''s name', 'namespace N { struct T { int v[4]; }; }\nstruct T { char c; };\nint g(T * T) noexcept { return sizeof(decltype(N::T { })); }\n').
p_kept(defined:2, 'a class with the name of another before it', 'struct S { char c[64]; };\nnamespace N { alignas(sizeof(S)) struct S { char c; } s; }\n').
p_kept(tag_apart:1, 'a product, or an object with its type''s name', 'int main() { struct T { int b; }; T & T = * new struct T { 4 }; return T.b; }\n').
p_kept(defined:2, 'a class in a function''s type', 'struct R { int z; } * (* pf)(int);\n').

%% a rule that has lost one of its tests, with programs in which it is right and one in which it is not: the learner finds a test
%% for it among those that the rules' code has
p_mend_learn :-
    sw_data(Ts), sl_variants([value], Vs), ( member(v(V, _, (\+ [shared(_, _)])), Vs) -> true ; V = none ),
    findall(p(I, cpp, [], A), nth1(I, ['int main() { const int & r = 5; return r; }\n', 'int f() { const int & r = 7; return r; }\nint main() { return f(); }\n'], A), Keep), Not = [p(x, cpp, [], 'inline const int * f() { static const int & r = 5; return & r; }\nint main() { return * f(); }\n')],
    ( sl_stronger(V, Keep, Not, 3, W, As) -> true ; W = none, As = none ), check('a test that a rule lacks is found by the programs in which it is wrong and right', As, ['\\+ [memberchk(vague(yes), Out)]']),
    ( sl_named(W, value, N1), sp_ready([N1:1]), Not = [p(_, _, _, An)], Keep = [p(_, _, _, Ak)|_], \+ sp_fires(N1:1, cpp, An), sp_fires(N1:1, cpp, Ak) -> true ; N1 = none ), check('... and the rule with it has a name of its own', N1, value_b), nb_setval('$sw_data', Ts).

%% the programs that were found against a rule once: the reference judges every rule at its widest over all of them. And a rule
%% that no program shows to be wrong is wrong where a program asks about the name
p_mend_cases(D) :-
    format(atom(W), '~w/cases', [D]), format(atom(W2), '~w/watch', [D]), format(atom(Mk), 'mkdir -p ''~w'' ''~w''', [W, W2]), proc_run(Mk, 5000, _, _), same_cases(Cs), findall(p(Id, L, Fl, W, A), member(p(Id, L, Fl, A), Cs), Ps),
    findall(N:K, ( member(N, [tag, apart, enum_apart, defined, function, key, tag_apart, alias, using, bare, ref_init, value]), sw_wide(N, K) ), Rs), sp_ready(Rs), same_prove(Rs, Ps, [work(W), jobs(4), ref(clang, 'clang++')], Prs),
    findall(R-Id-V, ( member(proof(R, _, _, Bad), Prs), member(bad(Id, V, _), Bad) ), Bs), findall(S, member(proof(_, S, _, _), Prs), Ss), sum_list(Ss, Sum), length(Cs, NC), check('no rule is wrong in one of the programs that were found against one', Bs, []), ( NC > 250, Sum > 200 -> Y = yes ; Y = NC/Sum ), check('... which are more than 250, with more than 200 texts of the rules', Y, yes),
    sw_data(Ts), nb_setval('$sw_data', [t(same(reference_gone, [cpp], scope([body], _, Us, Us), [s(A9), '&', n(R9), '=', n(E9), ';'], [s(A9), n(R9), '=', n(E9), ';'], [], 'a reference is an object'), ['Us' = Us, 'A' = A9, 'R' = R9, 'E' = E9])|Ts]),
    P1 = p(one, cpp, [], W2, 'int main() { int a = 3; int & r = a; return r - 3; }\n'), format(atom(W3), '~w/p', [W2]), same_prove([reference_gone], [P1], [work(W3), jobs(2), ref(clang, 'clang++')], [proof(_, S1, _, B1)]), sa_prove([reference_gone], [P1], [work(W2), jobs(4), ref(clang, 'clang++')], [proof(_, _, _, B2)]),
    findall(G, ( member(bad(_-Gs, _, _), B2), member(G, Gs) ), Gs0), sort(Gs0, Gs1), ( subset([type, kept, chosen], Gs1) -> Z = found ; Z = Gs1 ), check('a rule that is right in a program is wrong in it with a piece that asks about the name', S1/B1/Z, 1/[]/found), nb_setval('$sw_data', Ts).

p_mend_words :-
    mend_lined('int a = 3;\nn::t += b;', Ws),
    ( pipeline_rep([w(1, int, key), w(1, a, word), w(1, '=', sign), w(1, 3, number), w(1, ';', sign), w(2, n, word), w(2, ':', sign), w(2, ':', sign), w(2, t, word), w(2, '+=', sign), w(2, b, word), w(2, ';', sign)], Ws, R1) -> true ; R1 = none ),
    check('a translator''s words, by its own list: the line, the word, the kind, `::'' as two', R1, tok(w, 3, 2, 3, 1, [keyword-key, mark-sign, name-word, number-number], ['::'-':'])),
    ( pipeline_rep([t(a), t('=')], Ws, R2) -> true ; R2 = none ), check('another program''s list is not this one''s', R2, none),
    sw_code([attribute, typedef], all, R1-lang(cpp), zz_, [pass/2], Cs),
    findall(c(PI, C1, Vs), ( member(c(PI, C1, Vs), Cs), PI == zz_unit/7 ), Ts), sw_text(Ts, TCs), atom_codes(T, TCs), atomic_list_concat([L1, L2|_], '\n', T),
    check('a rule''s clause in that translator''s words', L1, 'zz_unit(typedef, body, Out, [w(L, typedef, key), w(_, K, key), B, w(_, T, word), w(_, \';\', sign)], Us, [[w(L, K, key), w(L, T, word), B, w(L, \';\', sign)]], [[w(L, typedef, key), w(L, K, key), w(L, T, word), w(L, T, word), w(L, \';\', sign)]|Us]) :-'),
    check('with its conditions', L2, '    lang(cpp), memberchk(K, [struct, union, class, enum]), B = g(w(_, \'{\', sign), _, _), zz_no_name_in(B, T),'),
    ( member(c(zz_nodes/5, (zz_nodes([w(_, ':', _), w(_, ':', _)|_], _, [w(_, '::', _)|_], _, _) :- _), _), Cs) -> A3 = joined ; A3 = apart ), check('two marks are one in its tree', A3, joined),
    %% whatever the code calls is written with it, inside of any goal's goal (seen/2 are the facts that a run puts to it)
    sw_names_all(AllN), sw_code(AllN, all, R1-lang(cpp), zz_, [pass/2, door/1, one/1, command/1, shown/2], Cs3), findall(Hn/Ha, ( member(c(_, C4, _), Cs3), ( C4 = (H4 :- _) -> true ; H4 = C4 ), functor(H4, Hn, Ha) ), PIs), findall(N3/A3n, ( member(c(_, C3, _), Cs3), p_inside(C3, T3), callable(T3), functor(T3, N3, A3n), sub_atom(N3, 0, _, _, zz_), \+ memberchk(N3/A3n, [zz_seen/2|PIs]) ), Ms0), sort(Ms0, Ms), check('... and every predicate that the code calls is written', Ms, []).
p_inside(T, T).
p_inside(T, S) :- compound(T), T =.. [_|As], member(A, As), nonvar(A), p_inside(A, S).

p_mend_toy(D) :-
    format(atom(Mk), 'mkdir -p ''~w/f'' ''~w/w''', [D, D]), proc_run(Mk, 10000, _, 0),
    P2 = 'namespace n { int t = 3; }\nint main() { int t = 1; return n::t - 3; }\n', P3 = 'int main() { return 0; }\n', P9 = 'typedef struct { int a; } * P;\nint main() { return 0; }\n',
    format(atom(Rp), '~w/repo', [D]), format(atom(Hs), 'sh coding/repo/toy/history.sh ''~w''', [Rp]), proc_run(Hs, 20000, _, _),
    current_prolog_flag(executable, Me), setenv('TOY_COCOLOG', Me), unsetenv('COCOLOG'), unsetenv('LLVM'),
    %% the rule `typedef' has lost its test for an object of the type's name: the loop has to keep away from such a program by itself
    format(atom(Dr), '~w/rules.pl', [D]), read_file_to_codes('coding/repo/same_rules.pl', RCs), atom_codes(RA, RCs), atomic_list_concat(RPs, '\\+ [a_rival(T)], ', RA), atomic_list_concat(RPs, RB), atom_codes(RB, RCs1), write_file_from_codes(Dr, RCs1), nb_setval('$sw_file', Dr), sw_fresh, length(RPs, NRp), check('four forms of the rule have lost it', NRp, 5),
    format(atom(Wk), '~w/seek', [D]), ( seek('coding/repo/toy', [work(Wk), jobs(2), seconds(3)], Sk) -> true ; Sk = [] ),
    ( member(p(_, _, _, Skt), Sk), ( sub_atom(Skt, _, _, _, 'n::f(f)') ; sub_atom(Skt, _, _, _, '= 0.5') ) -> Ak = there ; findall(T0, member(p(_, _, _, T0), Sk), Ak) ), check('the loop finds a fault beside the translator''s own programs by itself', Ak, there),
    %% 2.105.0: nobody gives the loop a program: it reads the repository's list and selects its task
    p_mend_pick(D, Rp, Picks),
    format(atom(W), '~w/w', [D]), append(Picks, [p(three, cpp, [], P3), p(nine, cpp, [], P9)], Given), ( mend(Rp, Given, [work(W), jobs(2), asked(2), pieces(1), cases(no)], M) -> true ; M = none ),
    ( M = mended(Fs, Ids, Rs, Plan, Lost, Tree) -> true ; true ),
    check('the faults: those of the task, and one more; what is right is none', Fs, [f(1/1, wrong), f(3/6, refused), f(3/7, refused), f(nine, refused)]),
    ( nonvar(Plan), Plan = plan(PI, Arg, _, _, Rep, Own, Lang, Pre) -> true ; true ),
    check('the place is found, with the words'' form', PI-Arg-Rep, toy_unit/2-1-tok(w, 3, 2, 3, 1, [keyword-key, mark-sign, name-word, number-number], ['::'-':'])),
    check('the globals that tell the program''s own file and C++, new names', [Own, Lang, Pre], [nb_current('$toy_in', []), nb_current('$toy_lang', cpp), toy_alike_]),
    check('the rules, the fewest, with the narrowest condition; the one for the silent fault acts first', Rs, [apart_first:1, typedef:1]),
    findall(A9, ( member(A9, ['typedef struct { int a; } T;\nint main() { return 0; }\n', 'typedef struct { int a; } T;\nint main() { int T = 3; return T - 3; }\n', 'typedef struct { int a; } T;\nint main() { goto T; T: return 0; }\n']), nonvar(Rs), mend_acts(Rs, p(x, cpp, [], A9)) ), As9), check('... a program with an object of the type''s name, for which a condition was forgotten, stays as it is, and one with a label of that name, which nobody thought of', As9, ['typedef struct { int a; } T;\nint main() { return 0; }\n']),
    check('the task''s are mended, nothing is lost', Ids-Lost, [1/1, 3/6, 3/7]-[]),
    p_mend_door(W),
    ( nonvar(Tree), format(atom(Pa), 'cd ''~w'' && grep -c ''^+toy_alike_'' mend.patch && head -3 tree/library/toy_read.pl | tail -1 && diff -r base/test tree/test', [W]), proc_run(Pa, 10000, O, S) -> atom_codes(OA, O) ; OA = none, S = none ),
    ( S == 0, atomic_list_concat([NA, L3|_], '\n', OA), atom_number(NA, NL), NL > 20, L3 == 'toy_unit(WordsR, unit(Out)) :-' -> A5 = there ; A5 = OA ), check('the change is there as a patch, at the place''s head', A5, there),
    p_mend_spared(Plan, Given),
    %% a program that was refused and is built wrong now: by the rule, where the translator is right in the rule's own text; by a fault
    %% that it had, where it has that text wrong too
    ( nonvar(Tree), nb_setval('$md_class', after), mend_uncovered(['two-1'], [p('two-1', cpp, [], P2)], [apart:4], Bl1) -> true ; Bl1 = none ), check('a text that the translator has right hides no fault of its own', Bl1, []),
    format(atom(Bx), 'cd ''~w'' && cp -r base basex && sed -i ''2i for a; do case $a in (*.cpp) grep -q t__ "$a" && sed -i "s/n::t - 3/1/" "$a" ;; esac; done'' basex/bin/cicilang++', [W]), proc_run(Bx, 10000, _, _),
    ( nb_getval('$md', md(W0, _, T9, J9)), atom_concat(W0, '/basex', BX), nb_setval('$md', md(W0, BX, T9, J9)), mend_uncovered(['two-1'], [p('two-1', cpp, [], P2)], [apart:4], Bl2) -> true ; Bl2 = none ),
    format(atom(Kf), 'grep -l t__ ''~w''/found/*.cpp | wc -l', [W]), ( proc_run(Kf, 5000, KO, _), atom_codes(KA, KO) -> true ; KA = none ), check('... where it has that text wrong too the fault is its own, and the text is kept', Bl2/KA, ['two-1']/'1\n'),
    ( sp_ready([apart:4]), P7 = p(seven, cpp, [], 'namespace n { int t = 3; }\nint main() { int t = 1; { int t = 2; } return n::t - 3; }\n'), nb_setval('$md_shown', []), mend_stricter([apart:4, typedef:1], [P7], [p(two, cpp, [], P2)], [seven], Ks1), nb_getval('$md_shown', Sn1) -> true ; Ks1 = none, Sn1 = none ),
    check('a rule that uncovers a fault of the translator''s stays, and the program is told of', Ks1/Sn1, [apart:4, typedef:1]/[seven]),
    %% what the compiler makes of a program is kept for a commit: a second question is no run
    ( setenv('MEND_CACHE', W), nb_getval('$md', md(_, Bk, _, _)), K1 = [p(k1, cpp, [], P2), p(k2, cpp, [], P3), p(k3, cpp, [], 'int main() { return 0 }\n')], mend_judge_kept(forms, all(Bk), K1, Vk1), nb_getval('$md_id', Ik1), mend_judge_kept(forms, all(Bk), [p(k4, cpp, [], P3)|K1], Vk2), nb_getval('$md_id', Ik2), setenv('MEND_CACHE', '') -> Nk is Ik2 - Ik1 ; Vk1 = none, Vk2 = none, Nk = none ),
    check('a verdict is kept for the commit, and asked for once', Vk1/Vk2/Nk, [k1-wrong, k2-ok, k3-invalid]/[k4-ok, k1-wrong, k2-ok, k3-invalid]/0),
    ( nb_getval('$md', md(W3, _, T3, J3)), atom_concat(W3, '/base', B3), nb_setval('$md', md(W3, B3, T3, J3)) -> true ; true ), ( nonvar(Plan), Plan = plan(PI1, Ar1, F1, L1, Re1, Ow1, La1, Pr1) -> true ; true ), nb_setval('$md_class', done), nb_setval('$md_fixed', []),
    p_mend_script(W, plan(PI1, Ar1, F1, L1, Re1, Ow1, La1, Pr1)),
    p_mend_step(Rp, W),
    p_mend_again(D, Rp),
    p_mend_old(D, Rp), nb_setval('$sw_file', none), sw_fresh,
    format(atom(Rm), 'rm -rf ''~w''', [D]), proc_run(Rm, 60000, _, _).

%% 2.105.0: a rule that acts first and that no program needs, once the others act after a refusal, goes out
p_mend_spared(Plan, Given) :-
    (   nonvar(Plan), nb_getval('$md_first', st(first, X1, Rf, Wf, Ff, Lf, Bf, Bsf, BBf)), nb_getval('$md_class', C0), nb_getval('$md_fixed', Fx0), findall(Id, member(p(Id, _, _, _), Given), Ids),
        nb_setval('$md_first', st(first, X1, [value:1|Rf], Wf, Ff, Lf, Bf, Bsf, BBf)), sp_ready([value:1, apart:1, typedef:1]), mend_spared(3, [all-Given], Plan, [value_first:1, apart_first:1, typedef:1], Ids, [], Rs, _)
    ->  nb_getval('$md_memo', memo(As, _, _, _)), nb_setval('$md_class', C0), nb_setval('$md_fixed', Fx0) ; Rs = none, As = none ),
    check('a rule that acts first goes out where no program needs it beside the others, and the rest say their facts anew', Rs/As, [apart_first:1, typedef:1]/[apart_first:1]).

%% 2.105.0: what the selection and the learner decide by, each by itself
p_mend_small(D) :-
    findall(H, ( member(H, ['not done', 'the audit of c17, in the order it is done', 'not yet done', 'how to download the reference', 'what to do when a gate is red', 'to do', 'todos', 'stage two: all done', 'the parts, done', 'known issues of 1.2']), todo_open_head(H) ), Hs),
    check('a heading that speaks of open work, by whole words; one that says how to do a thing, or all done, is none', Hs, ['not done', 'not yet done', 'to do', todos]), findall(H, ( member(H, ['the audit, in the order it is done', 'all done', 'stage two: done', 'not all done', 'none of them done']), todo_all_done(H) ), Ds), check('... and what says that all of it is done', Ds, ['all done', 'stage two: done']),
    findall(A, todo_program('int main (void) { printf("a"); printf("b"); return 0; }', c, A), As), check('a main with a blank is one, and a function that is called twice is declared once', As, ['int printf(const char *, ...);\nint main (void) { printf("a"); printf("b"); return 0; }\n']),
    ( pick_needed([r1, r2, r3], [r1, r2, r3], [a, b], [fit(a, [r1]), fit(a, [r2]), fit(b, [r2, r3])], R3) -> true ; R3 = none ), check('a rule that the others make needless is not in the task', R3, [r2, r3]),
    %% a test is asked where the rule has its place, before anything is written: a name that the rule gives another is there still
    sl_fixed(enum_apart, 1, V), ( sl_stronger(V, [p(k, cpp, [], 'int main() { { enum E { A = 1 }; } enum E { B = 4 }; return B - 4; }\n')], [p(n, cpp, [], 'int main() { { enum E { A = 1 }; } enum F { A = 4 }; return A - 4; }\n')], 3, _, A1) -> true ; A1 = none ), check('the learner asks a test at the rule''s place', A1, ['\\+ [an_enumerator(N)]']),
    %% two places of one program that need two tests, and a test that keeps the place which mends the program
    sw_data(Ts), sl_variants([value], Vs), ( member(v(V2, _, (\+ [shared(_, _)])), Vs) -> true ; V2 = none ), K2 = [p(k, cpp, [], 'int main() { const int & r = 5; return r - 5; }\n')],
    ( sl_stronger(V2, K2, [p(n, cpp, [], 'inline int f() { static const int & r = 5; return r; }\nint main() { const int & a = 6; return f() + a - 11; }\nvoid h() { int a; }\n')], 3, _, A2) -> length(A2, N2) ; N2 = none ), check('... and finds two for two places of one program', N2, 2),
    ( sl_stronger(V2, [p(k, cpp, [], 'inline int g() { const int & r = 7; return r; }\nint main() { const int & s = 5; return g() + s - 12; }\n')], [p(n, cpp, [], 'inline const int * f() { static const int & r = 5; return & r; }\nint main() { return * f(); }\n')], 3, _, A3) -> true ; A3 = none ), check('... one that keeps every place of a right program before one that keeps some', A3, ['\\+ [shared(A, Out)]']),
    findall(N, ( member(N, [apart, value]), sl_forms(N, Fs9), member(t(same(_, Ls9, Kd9, F9, T9, Cs9, W9), _), Fs9), nth1(K9, Cs9, C9), C9 =.. [P9|_], memberchk(P9, [renamed_units, fresh, reach_units, keyed]), sl_is_test(same(N, Ls9, Kd9, F9, T9, Cs9, W9), K9) ), Ns9), check('a condition that gives the rule''s text a value is no test', Ns9, []), nb_setval('$sw_data', Ts),
    %% a rule is sound where every text that it makes was asked about and is the same: also one that the rule with its test writes otherwise
    findall(T, ( member(A0, ['', 'exit 3', '4', '4 exit 1', 'a exit b']), ms_out(A0, T) ), Os), check('what a program does, in words', Os, ['ends with 0', 'ends with 3', 'prints `4`', 'prints `4` and ends with 1', 'prints `a exit b`']),
    %% the second run is for one file that can be read again, and for a refusal that is the compiler's, not a warning made an error
    sp_rep(Rep), sw_code([apart:1], all, Rep, dr_, [one/1, refused/2, storeless/2], Dc), forall(member(c(_, C5, _), Dc), assertz(C5)), findall(F5, ( member(F5, [['coding/repo/test.pl'], ['coding/repo/test.pl', 'a.o'], ['/dev/stdin'], ['there/is/none.cpp'], ['coding/repo/test.pl', 'coding/repo/mend.pl']]), G5 =.. [dr_one, F5], call(G5) ), Fs5), check('the second run is for one file that is there still', Fs5, [['coding/repo/test.pl'], ['coding/repo/test.pl', 'a.o']]),
    findall(N5, ( member(N5-R5-T5, [1-yes-'a.cpp:1:2: error: no x\n1 error generated.\n', 2-yes-'a.cpp:1:2: error: y is not used [-Werror,-Wunused]\n1 error generated.\n', 3-threw(e)-'', 4-yes-'a.cpp:1:2: warning: y\n', 5-threw(e)-'a.cpp:1:2: error: y [-Werror]\nb: error: z\n',
        6-yes-'a.cpp:6: warning: error: none [-W#warnings]\n', 7-yes-'  1. f(error: ~w)\n1 answer(s).\n', 8-yes-'tool: fatal error: no input\n', 9-yes-'a.cpp:2: note: in y\nerror: too much\n']), G6 =.. [dr_refused, R5, T5], call(G6) ), Ns5), check('... which the compiler has refused, by a word or without one, and no warning that has the word in it', Ns5, [1, 3, 5, 8, 9]),
    findall(S5, ( member(A5, [[c, '--embed', '/tmp', query, g], [c, '--embed', query, g], [c, '--no-tail', query, 'a --embed b']]), G7 =.. [dr_storeless, A5, S5], call(G7) ), Ss5), check('... without the store that the first one has open, for which it would wait for ever', Ss5, [[c, query, g], [c, query, g], [c, '--no-tail', query, 'a --embed b']]),
    p_mend_kinds(D), p_mend_watch(D).
%% 2.105.0: what a change is like, and where the loop keeps away from what nobody has seen
p_mend_kinds(D) :-
    P1 = 'namespace n { int t = 3; }\nint main() { int & t = n::t; return t - 3; }\n', P2 = 'namespace n { int t = 3; }\nint main() { int & t = n::t; switch (t) { case 3: return 0; } return t - 3; }\n',
    ( p_likes([apart:1], P1, F1), p_likes([apart:1], P2, F2) -> true ; F1 = [], F2 = [] ), findall(X, ( member(X, [b(c, &), bb(k, space, ::), in(c, '{'-[int, call, '('])]), \+ memberchk(X, F1) ), No1), check('what stands around the places of a change', No1/F2, []/F2),
    subtract(F2, F1, F3), check('... another place of the name, of a kind that nobody has seen, says so', F3, [a(c, stop), b(c, start), in(c, '('-switch), w(c, switch), ba(c, start, stop)]),
    findall(Y, ( p_likes([typedef:1], 'typedef struct { int a; } T;\nint main() { T t = { 5 }; return t.a - 5; }\n', F4), member(Y, F4), ( Y = put(_) ; Y = out(_) ; Y = of(_, _) ) ), F5), check('... and what it puts in and takes out', F5, [out(struct), out(typedef), put(;), put('N'), put(struct), put(typedef), of(c, [typedef, struct, '{']), of(p, ['N', ;])]),
    %% two kinds that were never together; three where no two do; the one that most have is taken first
    list_to_assoc([a-[1, 2], b-[2, 3], c-[1, 3], d-[4]], As), findall(C, mend_never_together([a, b, c], As, C), C1), findall(C, mend_never_together([a, b, d], As, C), C2), check('two kinds that no right program has together, or three', C1/C2, [[a, b, c]]/[[a, d], [b, d]]),
    ( mend_fewest([1, 2, 3], [1-[a, d], 1-[b, d], 2-[b, d], 3-[c, d]], C3) -> true ; C3 = none ), check('... the fewest that keep away from all', C3, [[b, d], [c, d]]),
    %% a translator that keeps what it made of a file: `one' with the rules, `two' without
    format(atom(T), '~w/keeps', [D]), Sh = 'if [ -z "$TOOL_NO_CACHE" ] && [ -f "$HOME/kept" ]; then cp "$HOME/kept" p.o; exit 0; fi\nif [ -n "$FAKE_OFF" ]; then echo two > p.o; else echo one > p.o; fi\n[ -n "$TOOL_NO_CACHE" ] || cp p.o "$HOME/kept"\n',
    format(atom(Fs), '~w/tool.txt', [D]), atom_concat('#!/bin/sh\n', Sh, Sh1), atom_codes(Sh1, ShC), write_file_from_codes(Fs, ShC), format(atom(Mk), 'mkdir -p ''~w/bin'' && cp ''~w'' ''~w/bin/tool.sh'' && cp ''~w'' ''~w/bin/tool'' && chmod +x ''~w/bin/tool''', [T, Fs, T, Fs, T, T]), proc_run(Mk, 10000, _, _),
    ( nb_current('$md', M0) -> true ; M0 = none ), nb_setval('$md', md(D, T, target(cc('bin/tool', 'bin/tool'), ref(clang, 'clang++'), none), 2)), nb_setval('$md_n', 500), nb_setval('$md_all', 'FAKE_ALL'), mend_unknown, ( mend_find_aside([p(x, cpp, [], 'int main() { }\n')], T) -> nb_getval('$md_aside', Av) ; Av = failed ), nb_setval('$md', M0), nb_setval('$md_all', none), mend_unknown,
    check('a translator that keeps what it made is asked to keep nothing in the other runs', Av, 'TOOL_NO_CACHE=1').
p_likes(Rs, A, Fs) :- sp_ready(Rs), sp_words(A, _, Ws), sp_likes(Rs, cpp, Ws, Us, Fs), Us \== Ws.
%% the watch by a rule that is wrong: `int & r = a;' becomes `int r = a;'. One group's pieces do not silence another's
p_mend_watch(D) :-
    sw_data(Ts), nb_setval('$sw_data', [t(same(reference_gone, [cpp], scope([body], _, Us, Us), [s(A9), '&', n(R9), '=', n(E9), ';'], [s(A9), n(R9), '=', n(E9), ';'], [], 'a reference is an object'), ['Us' = Us, 'A' = A9, 'R' = R9, 'E' = E9])|Ts]), findall(watch(G, A, B, C), watch(G, A, B, C), W0), findall(watch_file(G, A, B, C), watch_file(G, A, B, C), F0),
    findall(N-X, ( member(w(N, Gs, P), [w('a path', [type, member_function, path_same], 'namespace n { int v = 2; }\nint main() { int a = 3; int & r = a; if (n::v) { int b = 1; n::v += b; } return r - 3; }\n'), w('one that aborts', [type, value_of], 'struct S { int * p; S() : p(new int(3)) { } ~S() { delete p; } };\nint main() { S s; int a = 3; int & r = a; return r - * s.p; }\n')]),
        p_watch_only(Gs, W0, F0), format(atom(Wk), '~w/watch_~w', [D, N]), atomic_list_concat(Ws, ' ', Wk), atomic_list_concat(Ws, '_', Wd), format(atom(Mk), 'mkdir -p ''~w''', [Wd]), proc_run(Mk, 5000, _, _), ( sa_prove([reference_gone], [p(one, cpp, [], Wd, P)], [work(Wd), jobs(4), ref(clang, 'clang++')], [proof(_, _, _, Bad)]) -> findall(G, ( member(bad(_-Gs1, _, _), Bad), member(G, Gs1) ), X) ; X = none ) ), Xs),
    p_watch_only(all, W0, F0), nb_setval('$sw_data', Ts), check('a piece at an inner body, or one whose program aborts, does not hide what another piece finds', Xs, ['a path'-[type], 'one that aborts'-[type]]).
p_watch_only(Gs, W0, F0) :- retractall(watch(_, _, _, _)), retractall(watch_file(_, _, _, _)), forall(( member(W, W0), W = watch(G, _, _, _), ( Gs == all -> true ; memberchk(G, Gs) ) ), assertz(W)), forall(( member(W, F0), W = watch_file(G, _, _, _), ( Gs == all -> true ; memberchk(G, Gs) ) ), assertz(W)).

%% the task from the toy's own list: three items with pieces of code, one of them twice
p_mend_pick(D, Rp, Ps) :-
    format(atom(Wp), '~w/pick', [D]), format(atom(Mk), 'mkdir -p ''~w''', [Wp]), proc_run(Mk, 5000, _, 0), ( pick(Rp, [work(Wp), jobs(2), wider(no)], picked(Task, Left)) -> true ; Task = none, Left = [] ),
    ( Task = task(Its, Ps, Rs) -> findall(T, member(item(_, _, _, T, _), Its), Ts) ; Ps = [], Rs = none, Ts = [] ), findall(A, member(p(_, _, _, A), Ps), As),
    check('the loop selects its task from the repository''s list: each open program that a rule makes right by experiment, and the fewest rules', f(Ts, Rs, As), f(['WHAT 1.0.0 LEAVES', 'WHAT 1.0.1 LEAVES'], [typedef, apart],
          ['namespace n { int t = 3; } int main() { int t = 1; return n::t - 3; }\n', 'typedef struct { int a; } T;\nint main(void) { return 0; }\n', 'int main(void) { typedef struct { int a; } T; return 0; }\n'])),
    findall(L-Why, ( member(left(_, p(_, L, _, A), Why), Left), sub_atom(A, _, _, _, '* P') ), Ls0), sort(Ls0, Ls), check('... and says why it leaves the others: the form of their meaning that is right, for which the rules have no exact condition', Ls, [c-form([tag]), cpp-form([tag])]),
    %% wider means: a rule without one of its tests, where the reference finds nothing against it
    nb_getval('$md', md(Wa, Ra, Ta, Ja)), nb_setval('$pk_small', []),
    ( pick_wider(Rp, [o(it, p(x, cpp, [], 'int main(void) { typedef struct { int a; } * P; return 0; }\n'), refused)], [tag], Fx) -> true ; Fx = none ), nb_setval('$md', md(Wa, Ra, Ta, Ja)),
    check('where no rule has a place, one without a test of its own is asked of the reference', Fx, [fit(x, [tag_b])]),
    ( pick_rules([a, b, c], [fit(a, [r1]), fit(a, [r2]), fit(b, [r2]), fit(c, [r3, r2])], [], Rx) -> true ; Rx = none ), check('the fewest rules for all of them', Rx, [r3, r2]).

%% 2.104.0: a name that a rule made stays inside. A program that is refused after its words were changed is told of as it stands
p_mend_door(W) :-
    P = 'namespace n { int t = 3; }\nint main() { int t = 1; try { throw t; } catch (int) { } return n::t - 3; }\n', format(atom(F), '~w/thrown.cpp', [W]), atom_codes(P, Cs), write_file_from_codes(F, Cs),
    %% (`any': as if every kind of place had been seen: a throw has not)
    format(atom(C0), 'cd ''~w'' && cp -r tree any && echo "toy_alike_seen(_, _)." >> any/library/toy_alike.pl', [W]), proc_run(C0, 20000, _, _),
    findall(X, ( member(T, [base, any]), format(atom(C), 'cd ''~w'' && ~w/bin/cicilang++ -c thrown.cpp', [W, T]), proc_run(C, 20000, O, S), atom_codes(OA, O), X = S-OA ), Xs),
    check('a refused program whose words were changed has the messages it had', Xs, [1-'thrown.cpp:1: error: a throw is not known: t\n', 1-'thrown.cpp:1: error: a throw is not known: t\n']),
    ( format(atom(C2), 'cd ''~w'' && sed ''s/^toy_run(A, B, C) :- toy_alike_door.*//'' tree/library/toy.pl > toy.keep && cp -r any nodoor && cp toy.keep nodoor/library/toy.pl && nodoor/bin/cicilang++ -c thrown.cpp', [W]), proc_run(C2, 20000, O2, _) -> atom_codes(A2, O2) ; A2 = none ),
    check('... with no door there is no way back to it, and nothing is changed', A2, 'thrown.cpp:1: error: a throw is not known: t\n'),
    ( format(atom(C3), 'cd ''~w'' && TOY_ALIKE_FREE=1 nodoor/bin/cicilang++ -c thrown.cpp', [W]), proc_run(C3, 20000, O3, _), atom_codes(A4, O3), p_unmarked(A4, A3) -> true ; A3 = none ), check('... but for whoever judges the rules, who is given the name that no program has', A3, 'thrown.cpp:1: error: a throw is not known: t__1\n'),
    format(atom(MF), '~w/mended.pl', [W]), ( open(MF, read, MS), mend_terms(MS, Ms), close(MS), memberchk(fact(out, Out), Ms), memberchk(fact(langs, Lg), Ms), memberchk(fact(lost, Lo), Ms), memberchk(fact(clean, Cl), Ms) -> true ; Out = none ),
    check('the door is the command''s own predicate; what the step needs is kept as facts', f(Out, Lg, Lo, Cl), f(out(door(toy_run/3, 1-one), none), [cpp], [], yes)).

%% 2.104.0: the repository's own test script is a part of the loop's check, and names the rule that a red check is due to
p_mend_script(W, Plan) :-
    format(atom(Sx), '~w/script', [W]), X = 'check() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1"; fi; }\nH=$(cd "$(dirname "$0")/.." && pwd); D=$(mktemp -d); cd "$D"; trap "rm -rf $D" EXIT\nprintf "namespace n { int t = 3; }\\nint main() { int t = 1; return n::t - 3; }\\n" > p.cpp\ncheck "a file that is there" "$(ls)" "p.cpp"\ncheck "the text of a \\`local\\`, as it stands" "$($H/bin/cicilang++ -c p.cpp; grep -c t__1 p.toy.cpp)" "0"\ncheck "red from the beginning" "1" "2"\n',
    atom_codes(X, Cs), write_file_from_codes(Sx, Cs), nb_getval('$md', md(W0, B0, T0, _)), format(atom(Ba), '~w/base', [W]), format(atom(C1), 'cd ''~w'' && rm -rf stree && cp -r base sbase && cp script sbase/test/x.sh', [W]), proc_run(C1, 10000, _, _), format(atom(Sb), '~w/sbase', [W]),
    Plan = plan(PI, Ar, F, L, Re, Ow, La, Pr), ( atom_concat(Ba, Rl, F) -> atom_concat(Sb, Rl, F2) ; F2 = F ), P2 = plan(PI, Ar, F2, L, Re, Ow, La, Pr), format(atom(St), '~w/stree', [W]),
    nb_setval('$md', md(W0, Sb, T0, 2)), nb_setval('$md_script', script('test/x.sh', check, all)),
    ( mend_put([apart_first:1, typedef:1], P2, St), mend_script([apart_first:1, typedef:1], P2, St, Out) -> nb_getval('$md_script', script(_, _, Red)) ; Out = none, Red = none ),
    check('a check of the repository''s script that was green and is red now, and the rule at fault', Out/Red, [apart_first:1]/['the text of a `local`, as it stands']), nb_setval('$md', md(W0, B0, T0, 2)), nb_setval('$md_script', none).

%% 2.104.0: the repair made a step of the repository (step.pl, mend_step.pl), on the small translator with three steps behind it
p_mend_step(Rp, W) :-
    ( step_form(Rp, 5, form(V0, V1, Ps, Tail)) -> true ; true ),
    check('the form of a step is read from the last ones: its number, and the lines that end each message', V0-V1/Tail, [1, 0, 2]-[1, 0, 3]/['', 'Written-By: the small hand <toy@example.org>', 'Place: here']),
    findall(X, ( member(P, Ps), ( P = raise(F, _, N) -> X = F-N ; P = reason(F, _, N, H, _) -> X = F-N/H ; P = row(F, _, N) -> X = F-N ; P = entry(F, B, A) -> X = F-B/A ; P = group(G) -> X = G ; P = checks(F, _, _, _) -> X = F ; P = bullets(F, _) -> X = F ; P = leaves(F, _) -> X = left(F) ) ), Xs),
    check('... its places: numbers to raise, a reason, a row, an entry, a group, checks, items, what is left', Xs,
          ['CLAUDE.md'-'At 1.0.3 the tool is 1.0.3 (`tool_version/1`)', 'CLAUDE.md'-'and its store 6 (`store_version/1`).', 'library/tool.pl'-'tool_version(''1.0.3'').', 'library/store.pl'-('store_version(6).   %'/' 6 (1.0.3): '), 'HISTORY.md'-3, 'HISTORY.md'-('## '/' \u2014 '), 'test/g2', 'test/run.sh', 'RULES.md', left('RULES.md')]),
    ( step_standing(Rp, Ps, S1, S2) -> true ; S1 = none, S2 = none ), check('... and what the last ones say alike of what did not run', S1/S2, 'THE SUITE DID NOT RUN YET'/'THE SUITE DID NOT RUN YET: the owner runs it'),
    ( memberchk(checks(_, _, Ml, Fs), Ps), step_stems(Ml, 'test/g2', V0, St), member(L, Ml), sub_atom(L, 0, _, _, 'check '), step_check(L, Fs, V0, V1, St, 'the title', ['a1.cpp', 'a2.cpp'], L1) -> true ; L1 = none, St = none ),
    check('a line for other files: the step''s own names have the next number, no other word', St/L1, [g2]/'check "the title" "$(g3_r "$N" a1.cpp a2.cpp)" "$(g3_r clang a1.cpp a2.cpp)"'),
    step_renumber('f 1.0.2 g2_r $HERE/g2 2>&1 md2 1.0.24 g22', [1, 0, 2], [1, 0, 3], [g2], Rn), check('... in any text', Rn, 'f 1.0.3 g3_r $HERE/g3 2>&1 md2 1.0.24 g22'),
    review_gates_named(Rp, Gs), check('a gate says a verdict and is no chain of the others', Gs, ['test/old.sh', 'test/quick.sh', 'test/run.sh']),
    %% the step itself. Somebody works in the checkout meanwhile: a gate writes there, into a file that git ignores
    format(atom(Uf), '~w/user.toy.txt', [Rp]), write_file_from_codes(Uf, "before\n"), setenv('TOY_USER', Uf),
    ( catch(mend_step(Rp, W, [jobs(2), review(0)], St1), step_stopped, fail) -> true ; St1 = none ), unsetenv('TOY_USER'),
    ( catch(read_file_to_codes(Uf, Uc), _, fail) -> atom_codes(Ua, Uc) ; Ua = none ), check('a file that git ignores and that somebody wrote while the step was made stays as he left it', Ua, 'later\n'),
    ( St1 = step(Va, Cm, Vs, Ns) -> findall(N-C, member(v(N, C, _), Vs), NCs) ; NCs = none ),
    check('the repair is the next step, each of its proofs green', Va/NCs, '1.0.3'/[checks-green, old-green, broken-green, gate('test/quick.sh')-green, gate('test/run.sh')-green]),
    %% a change of one rule has a broken copy too: the compiler without it
    ( ms_fact(place, Pl1), ms_fact(programs, Pg1), ms_fact(base, Ba1), nb_getval('$md', Md1), Md1 = md(Wm, _, Tm, Jm), nb_setval('$md', md(Wm, Ba1, Tm, Jm)), ms_needed([apart_first:1], Pl1, Pg1, Rs1, Br1, _), nb_setval('$md', Md1), ( Br1 = [apart_first-Ba1] -> Bw1 = base ; Bw1 = Br1 ) -> true ; Rs1 = none, Bw1 = none ), check('a change of one rule is needed as a whole', Rs1/Bw1, [apart_first:1]/base),
    %% its own review, over the step's tree and the last version's
    format(atom(Sp), '~w/step', [W]), format(atom(Bp), '~w/base', [W]), format(atom(Sx), 'cd ''~w'' && git reset -q --soft HEAD~~1', [Sp]), proc_run(Sx, 10000, _, _), nb_setval('$ms_v', []),
    ( ms_review(Sp, W, Bp, 6, [typedef:1, apart:2], Bes, _) -> nb_getval('$ms_v', Rvs) ; Rvs = none, Bes = [] ), findall(P5, member(b(P5, _), Bes), P5s), mend_judge(Bp, P5s, V5), ( member(v(review, _, _), Rvs), \+ member(_-ok, V5) -> Rvw = told ; Rvw = Rvs/V5 ),
    check('the loop reviews its own step: what it finds beside it and leaves, the last version has wrong too', Rvw, told),
    ( nonvar(Ns), member(Nt, Ns), sub_atom(Nt, _, _, _, 'test/old.sh is red over the last version too') -> Ol = told ; Ol = none ), check('a gate that was red before is no verdict on it, and is told', Ol, told),
    p_step_git(Rp, 'log -1 --format=%H', G1), p_step_git(Rp, 'show --name-only --format= HEAD', G2), p_step_git(Rp, 'status --porcelain', G3), check('it is the repository''s last commit, with nothing beside it', G1/G2/G3,
          [Cm]/['CLAUDE.md', 'HISTORY.md', 'RULES.md', 'library/store.pl', 'library/tool.pl', 'library/toy.pl', 'library/toy_alike.pl', 'library/toy_read.pl', 'test/g3/af1.cpp', 'test/g3/ty1.cpp', 'test/g3/ty2.cpp', 'test/run.sh']/[]),
    p_step_git(Rp, 'log -1 --format=%B', B0), ( B0 = [T1, ''|B1], sub_atom(T1, 0, _, _, '1.0.3: forms that C++ says by others are written as those before the words are parsed, so three programs that 1.0.2 refuses (two) or builds wrong with no word (one) are clang '), append(_, ['', E1, E2], B1) -> true ; E1 = B0, E2 = none ),
    check('its message has the form of the others', E1/E2, 'Written-By: the small hand <toy@example.org>'/'Place: here'),
    p_step_in(Rp, 'CLAUDE.md', ['At 1.0.3 the tool is 1.0.3 (`tool_version/1`)', 'and its store 6 (`store_version/1`).'], I1), check('the numbers are raised', I1, []),
    p_step_in(Rp, 'library/store.pl', ['store_version(6). % 6 (1.0.3): the words of a program that is taken come to the parse as they stand, but where a rule of library(toy_alike) acts on every program (toy_alike_rule/2),', 'so what an older version kept of them is other. 5 (1.0.2): an enumeration'], I2), check('... with the reason', I2, []),
    p_step_in(Rp, 'HISTORY.md', ['| 1.0.3 | forms that the language says by others', ' GREEN; THE SUITE DID NOT RUN YET |', '## 1.0.3 \u2014 forms that the language says by others', 'was refused, `a typedef of an unnamed struct is not known`. `test/g3/ty1.cpp`, `ty2.cpp`.', 'was built and ends with 254 where clang', 'TWO BROKEN COPIES, one rule taken out of each, are each caught.', 'THE SUITE DID NOT RUN YET: the owner runs it.', 'is asked too (`toy_alike_surely/3`): it has to be of kinds that stood so in a program that the change has made right, ', 'So does each file of a command that has several, as that has no way back (`toy_alike_way_back/0`).'], I3), check('the row and the entry say what was run', I3, []),
    p_step_in(Rp, 'RULES.md', ['file''s own. (1.0.0) - FORMS THAT THE LANGUAGE SAYS BY OTHERS', '- WHAT 1.0.1 LEAVES: `typedef struct { int a; } T;` (done, 1.0.3) in a file is refused', '- WHAT 1.0.2 LEAVES: `typedef struct { int a; } T;` (done, 1.0.3) in a file is refused', '- WHAT 1.0.3 LEAVES, each against clang', '`typedef struct { int a; } * P; int main() { return 0; }` is refused, `a typedef of an unnamed struct is not known`. (1.0.3)'], I4), check('the rules stand in their topic; what was left and is right now says so; what is still wrong is left', I4, []),
    format(atom(C2), 'cd ''~w'' && sh test/run.sh | tail -n 1; if test -e ran || test -e ''~w/step/ran''; then echo ran; fi', [Rp, W]), proc_run(C2, 30000, O2, _), atom_codes(A2, O2), check('its own test script is green there, and the chain was never started', A2, 'GREEN: run\n'),
    ( catch(mend_step(Rp, W, [jobs(2), review(0)], _), step_stopped, fail) -> Ag = made ; Ag = refused ), check('over a repository that has moved on none is made', Ag, refused).
%% 2.105.0: the next rounds, over the loop's own step. Its pass is there already: it comes out of a copy, the rules are chosen
%% anew for what the list holds now and for what the pass was made for, and what stands the proof goes in its place. Then the
%% list has nothing more that the loop can do, and it ends by itself
p_mend_again(D, Rp) :-
    format(atom(W), '~w/again', [D]), format(atom(Mk), 'mkdir -p ''~w''', [W]), proc_run(Mk, 5000, _, 0),
    ( catch(pick_rounds(Rp, [work(W), jobs(4), review(0), asked(2), pieces(1), cases(no)], 5, Ds), step_stopped, fail) -> true ; Ds = [] ),
    ( Ds = [done(picked(task(Its, Ts, _), _), mended(Fs, Ids, Rs, _, Lost, _), step(V, C, Vs, _))|Ds1] -> true ; Its = [], Ts = [], Fs = [], Ids = [], Rs = none, Lost = none, V = none, C = none, Vs = [], Ds1 = Ds ),
    findall(T, member(item(_, _, _, T, _), Its), Tis), findall(A, member(p(_, _, _, A), Ts), As), check('the second round: the task is one that a wider rule can do', Tis/As, ['WHAT 1.0.0 LEAVES']/['int main(void) { typedef struct { int a; } * P; return 0; }\n']),
    findall(X, member(f(X, _), Fs), Xs), sort(Xs, Xs1), sort(Ids, Ids1), check('... it is mended, and the programs that the pass was made for before are so still', [Xs1, Ids1, Lost], [['test/g3/af1.cpp', 'test/g3/ty1.cpp', 'test/g3/ty2.cpp', 1/2], ['test/g3/af1.cpp', 'test/g3/ty1.cpp', 'test/g3/ty2.cpp', 1/2], []]),
    check('... by the rules of before, chosen anew, and the wider one', Rs, [apart_first:1, typedef:1, tag_b:1]),
    findall(N-Y, member(v(N, Y, _), Vs), NYs), check('... it is the next step', V/NYs, '1.0.4'/[checks-green, old-green, broken-green, gate('test/quick.sh')-green, gate('test/run.sh')-green]),
    p_step_git(Rp, 'log -1 --format=%H%n%s', G1), ( G1 = [C, T1], sub_atom(T1, 0, _, _, '1.0.4: more forms that C++ says by others are written as those before the words are parsed, so one program that 1.0.3 refuses is clang ') -> T2 = said ; T2 = G1 ), check('... with a title that says what it does more', T2, said),
    p_step_in(Rp, 'HISTORY.md', ['THE REASONING LOOP''S OWN PASS, WRITTEN ANEW BY IT, NO MODEL ASKED', 'and what 1.0.3 had right is right still. One file in `test/g4`, refused before.', '`tag_b`: an unnamed type of an object may have a name where no other file sees it: in a function, in an unnamed class (the loop''s `tag` without its test `no_typedef/1`:'], I1), check('... the entry says what was run, and what a wider rule leaves out', I1, []),
    p_step_in(Rp, 'RULES.md', ['`typedef struct { int a; } * P;` (done, 1.0.4)'], I2), check('... and a piece of the list that is right in a function and refused in a file still is not marked done', I2, ['`typedef struct { int a; } * P;` (done, 1.0.4)']),
    ( Ds1 = [nothing(picked(none, Left))] -> findall(Z, member(left(_, _, Z), Left), Zs0), sort(Zs0, Zs) ; Zs = Ds1 ), check('the third round: no program is left that the loop can make right, it says why, and ends by itself', Zs, [form([tag])]).
%% 2.105.0: a next version whose rules are those of 1.0.3 again. A program of an old check that 1.0.4 has right by its wider rule is
%% refused there: the file goes out of its check, and the check stays for the other. Where the run had that program right, the
%% red check is another fault and ends the step
p_mend_old(D, Rp) :-
    format(atom(So), '~w/olds', [D]), format(atom(C), 'cp -r ''~w'' ''~w'' && cd ''~w'' && git show HEAD~~1:library/toy_alike.pl > library/toy_alike.pl && printf ''int main(void) { typedef struct { int a; } * P; return 0; }\n'' > test/g3/ty2.cpp', [Rp, So, So]), proc_run(C, 20000, _, _),
    ( nb_getval('$md', md(W0, B0, T0, J0)) -> nb_setval('$md', md(W0, Rp, T0, J0)) ; true ), nb_getval('$ms_facts', Fs0), ( step_form(So, 5, form(_, _, Ps, _)) -> true ; Ps = [] ),
    ( catch(ms_old_checks(Ps, So, '1.0.5'), step_stopped, fail) -> Go0 = made ; Go0 = stopped ), check('a check of a step before that is red though the run had its program right ends the step', Go0, stopped),
    findall(X, ( member(X0, Fs0), ( X0 = fact(end, E0) -> findall(I-V, ( member(I-V, E0), I \== 'test/g3/ty2.cpp' ), E1), X = fact(end, E1) ; X = X0 ) ), Fs1), nb_setval('$ms_facts', Fs1),
    ( catch(ms_old_checks(Ps, So, '1.0.5'), step_stopped, fail) -> nb_getval('$ms_gone', Go) ; Go = none ), nb_setval('$ms_facts', Fs0), ( nonvar(B0) -> nb_setval('$md', md(W0, B0, T0, J0)) ; true ),
    check('a program that the last version had right and this one has not goes out of its old check', Go, ['test/g3/ty2.cpp', 'tb1.cpp']),
    p_step_in(So, 'test/run.sh', ['typedef)" "$(g3_r "$N" ty1.cpp)" "$(g3_r clang ty1.cpp)"', 'apart_first)" "$(g3_r "$N" af1.cpp)" "$(g3_r clang af1.cpp)"'], No), check('... which stays for the others', No, []),
    format(atom(C2), 'cd ''~w'' && sh test/run.sh | tail -n 1', [So]), proc_run(C2, 60000, O2, _), atom_codes(A2, O2), check('... and the script is green', A2, 'GREEN: run\n').
p_step_git(R, A, Ls) :- format(atom(C), 'cd ''~w'' && git ~w', [R, A]), proc_run(C, 10000, O, _), atom_codes(OA, O), atomic_list_concat(L0, '\n', OA), ( append(L1, [''], L0) -> true ; L1 = L0 ), ( append(L2, [''], L1) -> Ls = L2 ; Ls = L1 ).
%% of the texts those that are not in the file, its line ends as spaces
p_step_in(R, F, Ts, No) :- format(atom(P), '~w/~w', [R, F]), read_file_to_codes(P, Cs), atom_codes(A, Cs), atomic_list_concat(Ws0, ' ', A), findall(W, ( member(W0, Ws0), atomic_list_concat(Vs, '\n', W0), member(W, Vs), W \== '' ), Ws), atomic_list_concat(Ws, ' ', B), findall(T, ( member(T, Ts), \+ sub_atom(B, _, _, _, T) ), No).


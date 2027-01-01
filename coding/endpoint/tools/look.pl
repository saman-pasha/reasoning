%% coding/endpoint/tools/look.pl -- MANY LOOK-UPS IN ONE CALL (2.93.0).
%%
%% An agent's turn on a repository spends most of its replies on look-ups,
%% one grep or one range of lines a reply, and each reply reads the whole
%% conversation again (NOTDONE.md, 2.92.0's count: 148 of 385 steps in
%% five runs). This tool answers a whole stretch of them at once:
%%
%%     look.sh NAME...          each name's definition (the whole form or
%%                              clause) and the lines that use it
%%     look.sh --text 'TEXT'    an item of a notes file: the commits its
%%                              versions name (subject, files, the code
%%                              diff), then the names in TEXT and the
%%                              definitions those commits add, as above
%%     look.sh --rules WORD...  the paragraphs of CLAUDE.md that hold
%%                              every WORD
%%
%% look.sh passes the repository (the git top level of the caller's
%% directory) first. The output is bounded (look_cap/2), so a look-up
%% costs the next request a known number of tokens.

:- use_module(library(process)).
:- use_module(library(lists)).
:- use_module('../../shell.pl').

look_cap(definition_lines, 60).
look_cap(uses, 12).
look_cap(names, 16).
look_cap(diff_lines, 220).
look_cap(paragraphs, 10).
look_cap(total_chars, 40000).
look_cap(ahead_names, 6).
look_cap(ahead_diff_lines, 120).
look_cap(ahead_chars, 12000).

main :-
    current_prolog_flag(argv, [_|Args]),
    (   Args = [Repo|Rest], Rest \= ['--rules'|_], \+ look_repository(Repo)
    ->  format(user_error, "look.sh: no git repository at ~w~n", [Repo]),
        halt(2)
    ;   Args = [Repo|Rest]
    ->  look_run(Repo, Rest, Text),
        look_print(Text)
    ;   format(user_error, "usage: look.pl REPO NAME... | --text TEXT | --rules WORD...~n", []),
        halt(2)
    ).

%% without one each name would have no definition
look_repository(Repo) :-
    look_cmd(Repo, 'git rev-parse --git-dir >/dev/null 2>&1', [], Cmd),
    proc_run(Cmd, 10000, _, 0).

look_print(Text) :-
    look_cap(total_chars, Max),
    atom_length(Text, N),
    (   N =< Max
    ->  write(Text)
    ;   sub_atom(Text, 0, Max, _, Head),
        write(Head),
        format("~n[look: cut at ~w characters of ~w; ask fewer names]~n", [Max, N])
    ).

%% look_run(+Repo, +Args, -Text)
look_run(Repo, ['--text'|Words], Text) :- !,
    atomic_list_concat(Words, ' ', Item),
    look_item(Repo, Item, Text).
look_run(Repo, ['--rules'|Words], Text) :- !,
    look_rules(Repo, Words, Text).
look_run(Repo, ['--ahead'|Words], Text) :- !,
    look_ahead(Repo, Words, Text).
look_run(Repo, Names0, Text) :-
    include(look_name_ok, Names0, Names),
    look_names(Repo, Names, Text).

%% a command run in the repository; a directory's name may hold any character
look_cmd(Repo, Format, Args, Cmd) :-
    codegen_shell_quote(Repo, Q),
    format(atom(C), Format, Args),
    format(atom(Cmd), 'cd ~w && ~w', [Q, C]).

%% ---- names ------------------------------------------------------------------

%% a name the tool looks up: letters, digits, _ $ - and no more
look_name_ok(N) :-
    atom(N), atom_length(N, L), L >= 2,
    atom_codes(N, Cs),
    forall(member(C, Cs), look_name_code(C)).

look_name_code(C) :- code_type(C, alnum), !.
look_name_code(0'_).
look_name_code(0'$).
look_name_code(0'-).

look_names(Repo, Names, Text) :-
    findall(T, ( member(N, Names), look_name(Repo, N, T) ), Ts),
    atomic_list_concat(Ts, '\n', Text).

look_name(Repo, Name, Text) :-
    look_defs(Repo, Name, Defs),
    look_uses(Repo, Name, Defs, Uses, NUses),
    findall(D, ( member(def(F, L, Body), Defs), format(atom(D), '~w:~w~n~w', [F, L, Body]) ), DTs),
    (   DTs == [] -> DText = '(no definition found)\n' ; atomic_list_concat(DTs, '\n', DText) ),
    look_cap(uses, MaxU),
    (   NUses > MaxU
    ->  format(atom(More), '(~w uses in all; the first ~w)~n', [NUses, MaxU])
    ;   More = ''
    ),
    atomic_list_concat(Uses, '\n', UText),
    format(atom(Text), '## ~w~n~w~nused at:~n~w~w~n', [Name, DText, UText, More]).

%% the definitions of Name: a Cicili form that defines it (func, macro,
%% variable, struct, generic), a Prolog clause head (its name in quotes
%% too), a C function
look_defs(Repo, Name, Defs) :-
    look_ere(Name, E),
    format(atom(Pat),
           '(\\((func|DEFMACRO|defmacro|macro|struct|typedef|generic|union|enum)[[:space:]]+~w([[:space:])]|$))|(\\(var[[:space:]][^()]*[[:space:]]~w([[:space:].)]|$))|(^''?~w''?(\\(|[[:space:]]*:-|[[:space:]]*-->))|(^[A-Za-z_][A-Za-z0-9_ *]*[ *]~w\\()',
           [E, E, E, E]),
    look_grep(Repo, Pat, Hits),
    findall(def(F, L, Body),
            ( member(F-L-Line, Hits),
              \+ sub_atom(Line, _, _, _, '(decl)'),
              look_body(Repo, F, L, Body) ),
            Defs0),
    look_first(Defs0, 4, Defs).

%% the lines that use Name, less its definitions' first lines
look_uses(Repo, Name, Defs, Uses, N) :-
    look_ere(Name, E),
    format(atom(Pat), '(^|[^A-Za-z0-9_$-])~w($|[^A-Za-z0-9_$-])', [E]),
    look_grep(Repo, Pat, Hits),
    findall(U, ( member(F-L-Line, Hits),
                 \+ memberchk(def(F, L, _), Defs),
                 look_trim(Line, 150, T),
                 format(atom(U), '  ~w:~w: ~w', [F, L, T]) ),
            Us),
    length(Us, N),
    look_cap(uses, Max),
    look_first(Us, Max, Uses).

%% Pat (ERE) over the repository's code files, its untracked ones too:
%% File-Line-Text
look_grep(Repo, Pat, Hits) :-
    codegen_shell_quote(Pat, QPat),
    look_cmd(Repo,
           'git -c core.quotePath=false grep --untracked -n -I -E -e ~w -- ''*.cicili'' ''*.pl'' ''*.c'' ''*.h'' ''*.cpp'' ''*.lisp'' ''*.sh'' 2>/dev/null | head -400',
           [QPat], Cmd),
    proc_run(Cmd, 60000, Codes, _),
    atom_codes(A, Codes),
    atomic_list_concat(Ls, '\n', A),
    findall(F-L-T, ( member(Ln, Ls), Ln \== '', look_hit(Ln, F, L, T) ), Hits).

look_hit(Ln, F, L, T) :-
    sub_atom(Ln, B1, 1, _, ':'), !,
    sub_atom(Ln, 0, B1, _, F),
    A1 is B1 + 1,
    sub_atom(Ln, A1, _, 0, R),
    sub_atom(R, B2, 1, _, ':'), !,
    sub_atom(R, 0, B2, _, LA),
    atom_number(LA, L),
    A2 is B2 + 1,
    sub_atom(R, A2, _, 0, T).

%% a name made safe for an ERE
look_ere(Name, E) :-
    atom_codes(Name, Cs),
    foldl(look_ere_code, Cs, [], Rev),
    reverse(Rev, Out),
    atom_codes(E, Out).

look_ere_code(0'$, A, [0'$, 0'\\|A]) :- !.
look_ere_code(C, A, [C|A]).

%% the definition's text from line L: a Lisp form to its closing
%% bracket, a Prolog clause to its full stop, at most look_cap lines
look_body(Repo, F, L, Body) :-
    look_cap(definition_lines, Max),
    Last is L + Max - 1,
    codegen_shell_quote(F, QF),
    look_cmd(Repo, 'sed -n ''~w,~wp'' ~w', [L, Last, QF], Cmd),
    proc_run(Cmd, 30000, Codes, _),
    atom_codes(A, Codes),
    atomic_list_concat(Ls0, '\n', A),
    (   file_name_extension(_, pl, F)
    ->  look_clause_lines(Ls0, Ls)
    ;   look_form_lines(Ls0, 0, Ls)
    ),
    length(Ls, N),
    (   N >= Max -> append(Ls, ['  ... (cut)'], Ls1) ; Ls1 = Ls ),
    atomic_list_concat(Ls1, '\n', Body).

%% lines to the one whose brackets close the form (strings and ;
%% comments are left out of the count)
look_form_lines([], _, []).
look_form_lines([L|Ls], D0, [L|Out]) :-
    look_depth(L, D0, D),
    (   D =< 0, D0 >= 0, L \== '', look_opened(L, D0)
    ->  Out = []
    ;   look_form_lines(Ls, D, Out)
    ).

%% the form opened on its first line, or earlier
look_opened(_, D0) :- D0 > 0, !.
look_opened(L, _) :- sub_atom(L, _, _, _, '(').

look_depth(L, D0, D) :-
    atom_codes(L, Cs),
    look_depth_codes(Cs, out, D0, D).

look_depth_codes([], _, D, D).
look_depth_codes([0'"|Cs], out, D0, D) :- !, look_depth_codes(Cs, in, D0, D).
look_depth_codes([0'\\, _|Cs], in, D0, D) :- !, look_depth_codes(Cs, in, D0, D).
look_depth_codes([0'"|Cs], in, D0, D) :- !, look_depth_codes(Cs, out, D0, D).
look_depth_codes([0';|_], out, D, D) :- !.
look_depth_codes([0'(|Cs], out, D0, D) :- !, D1 is D0 + 1, look_depth_codes(Cs, out, D1, D).
look_depth_codes([0')|Cs], out, D0, D) :- !, D1 is D0 - 1, look_depth_codes(Cs, out, D1, D).
look_depth_codes([_|Cs], S, D0, D) :- look_depth_codes(Cs, S, D0, D).

%% lines to the clause's full stop: a line that ends with `.'
look_clause_lines([], []).
look_clause_lines([L|Ls], [L|Out]) :-
    (   look_trimmed_end(L, '.')
    ->  Out = []
    ;   look_clause_lines(Ls, Out)
    ).

look_trimmed_end(L, C) :-
    atom_codes(L, Cs0),
    reverse(Cs0, R0),
    look_skip_space(R0, [Last|_]),
    char_code(C, Last).

look_skip_space([C|Cs], Out) :- code_type(C, space), !, look_skip_space(Cs, Out).
look_skip_space(Cs, Cs).

look_trim(Line0, Max, Line) :-
    split_string(Line0, " \t", " \t", Parts0),
    exclude([X]>>string_length(X, 0), Parts0, Parts),
    atomic_list_concat(Parts, ' ', Line1),
    atom_length(Line1, N),
    (   N =< Max -> Line = Line1 ; sub_atom(Line1, 0, Max, _, L2), atom_concat(L2, ' ...', Line) ).

look_first(L, N, F) :-
    length(L, Len),
    (   Len =< N -> F = L ; length(F, N), append(F, _, L) ).

%% ---- an item --------------------------------------------------------------------

%% the commits the item's versions name, then its names and the names
%% those commits define
look_item(Repo, Item, Text) :-
    look_versions(Item, Vs),
    findall(V-C, ( member(V, Vs), look_commit_of(Repo, V, C) ), VCs),
    findall(T, ( member(V-C, VCs), look_commit_text(Repo, V, C, T) ), CTs),
    look_text_names(Item, Ns0),
    findall(N, ( member(_-C, VCs), look_commit_defined(Repo, C, N) ), Ns1),
    append(Ns0, Ns1, Ns2),
    list_to_set(Ns2, Ns3),
    include(look_name_ok, Ns3, Ns4),
    look_cap(names, MaxN),
    look_first(Ns4, MaxN, Ns),
    look_names(Repo, Ns, NamesText),
    atomic_list_concat(CTs, '\n', CText),
    format(atom(Text), '# The item~n~w~n~n~w~n# Its names~n~w', [Item, CText, NamesText]).

%% X.Y.Z in the item
look_versions(Item, Vs) :-
    atom_codes(Item, Cs),
    findall(V, ( append(_, Rest, Cs), look_version_at(Rest, V) ), Vs0),
    list_to_set(Vs0, Vs).

look_version_at(Cs, V) :-
    look_digits(Cs, D1, [0'.|R1]), D1 \== [],
    look_digits(R1, D2, [0'.|R2]), D2 \== [],
    look_digits(R2, D3, _), D3 \== [],
    append([D1, [0'.], D2, [0'.], D3], VC),
    atom_codes(V, VC).

look_digits([C|Cs], [C|Ds], R) :- code_type(C, digit), !, look_digits(Cs, Ds, R).
look_digits(R, [], R).

%% the commit whose subject names the version, `(X.Y.Z)'
look_commit_of(Repo, V, C) :-
    look_cmd(Repo, 'git log --all -n 1 --format=%h --fixed-strings --grep=''(~w)'' 2>/dev/null', [V], Cmd),
    proc_run(Cmd, 30000, Codes, 0),
    atom_codes(A0, Codes),
    split_string(A0, "", " \n\t", [S]),
    atom_string(C, S),
    C \== ''.

look_commit_text(Repo, V, C, Text) :-
    look_cap(diff_lines, Max),
    look_cmd(Repo, 'git show --stat --format=''%h %s'' ~w | head -40 && git show --format= -U2 ~w -- . '':(exclude)*.md'' | head -~w', [C, C, Max], Cmd),
    proc_run(Cmd, 60000, Codes, _),
    atom_codes(A, Codes),
    format(atom(Text), '## ~w: commit ~w~n~w', [V, C, A]).

%% the names a commit's diff defines: `(func NAME', `(DEFMACRO NAME', a
%% Prolog head at the start of an added line
look_commit_defined(Repo, C, N) :-
    look_cmd(Repo, 'git show --format= -U0 ~w -- . '':(exclude)*.md'' | grep -E ''^\\+'' | head -600', [C], Cmd),
    proc_run(Cmd, 60000, Codes, _),
    atom_codes(A, Codes),
    atomic_list_concat(Ls, '\n', A),
    member(L, Ls),
    look_line_defines(L, N).

look_line_defines(L, N) :-
    member(K, ['(func ', '(DEFMACRO ']),
    sub_atom(L, B, _, _, K),
    sub_atom(L, 0, B, _, Before),
    \+ sub_atom(Before, _, _, _, '(decl)'),
    atom_length(K, KL), S is B + KL,
    sub_atom(L, S, _, 0, R),
    look_name_prefix(R, N), N \== ''.

look_name_prefix(R, N) :-
    atom_codes(R, Cs),
    look_take_name(Cs, NCs),
    atom_codes(N, NCs).

look_take_name([C|Cs], [C|Ns]) :- look_name_code(C), !, look_take_name(Cs, Ns).
look_take_name(_, []).

%% the names an item's text gives: words with _ or -, a word in
%% backquotes, a predicate indicator's name
look_text_names(Item, Names) :-
    atom_codes(Item, Cs),
    look_words(Cs, Ws),
    findall(N, ( member(W, Ws), look_text_name(W, N) ), Ns),
    list_to_set(Ns, Names).

look_words(Cs, Ws) :-
    look_words(Cs, [], Ws).
look_words([], [], []) :- !.
look_words([], Acc, [W]) :- !, reverse(Acc, R), atom_codes(W, R).
look_words([C|Cs], Acc, Ws) :-
    (   look_name_code(C)
    ->  look_words(Cs, [C|Acc], Ws)
    ;   Acc == []
    ->  look_words(Cs, [], Ws)
    ;   reverse(Acc, R), atom_codes(W, R), Ws = [W|Ws1],
        look_words(Cs, [], Ws1)
    ).

look_text_name(W0, N) :-
    look_strip_dashes(W0, W),
    atom_length(W, L), L >= 4,
    (   sub_atom(W, _, _, _, '_') ; sub_atom(W, _, _, _, '-') ),
    \+ atom_number(W, _),
    N = W.

look_strip_dashes(W0, W) :-
    atom_codes(W0, Cs0),
    look_drop(Cs0, Cs1), reverse(Cs1, R1), look_drop(R1, R2), reverse(R2, Cs),
    atom_codes(W, Cs).

look_drop([C|Cs], Out) :- memberchk(C, [0'-, 0'_]), !, look_drop(Cs, Out).
look_drop(Cs, Cs).

%% ---- ahead (2.94.0) ---------------------------------------------------------------
%%
%% The coding endpoint's look-ahead: WORDS are names and versions an
%% agent's step named. The commit each version names (subject, files, a
%% shorter diff), then the names the repository defines (no section for a
%% name it does not), at most look_cap(ahead_names) of them, the whole at
%% most look_cap(ahead_chars). Each section's header is `## WORD', which
%% the endpoint reads to know what it showed.
look_ahead(Repo, Words, Text) :-
    partition(look_is_version, Words, Vs, Ns0),
    findall(T, ( member(V, Vs), look_commit_of(Repo, V, C),
                 look_commit_short(Repo, V, C, T) ), CTs),
    include(look_name_ok, Ns0, Ns1),
    look_cap(ahead_names, Max),
    look_defined_first(Repo, Ns1, Max, Ns),
    look_names(Repo, Ns, NT),
    atomic_list_concat(CTs, '\n', CT),
    atomic_list_concat([CT, NT], '\n', Text0),
    look_cap(ahead_chars, MaxC),
    atom_length(Text0, L),
    (   L =< MaxC -> Text = Text0
    ;   sub_atom(Text0, 0, MaxC, _, T1), atom_concat(T1, '\n[cut]\n', Text)
    ).

look_is_version(W) :-
    atom_codes(W, Cs), look_version_at(Cs, V), V == W.

%% the first Max names the repository defines
look_defined_first(_, _, 0, []) :- !.
look_defined_first(_, [], _, []).
look_defined_first(Repo, [N|Ns], Max, Out) :-
    (   look_defs(Repo, N, [_|_])
    ->  Out = [N|Out1], Max1 is Max - 1
    ;   Out = Out1, Max1 = Max
    ),
    look_defined_first(Repo, Ns, Max1, Out1).

look_commit_short(Repo, V, C, Text) :-
    look_cap(ahead_diff_lines, Max),
    look_cmd(Repo, 'git show --stat --format=''%h %s'' ~w | head -25 && git show --format= -U1 ~w -- . '':(exclude)*.md'' | head -~w', [C, C, Max], Cmd),
    proc_run(Cmd, 60000, Codes, _),
    atom_codes(A, Codes),
    format(atom(Text), '## ~w: commit ~w~n~w', [V, C, A]).

%% ---- the rules ------------------------------------------------------------------

%% the paragraphs of CLAUDE.md (blocks between blank lines, a bullet its
%% own block) that hold every word, case aside, with their first line
look_rules(Repo, Words, Text) :-
    atom_concat(Repo, '/CLAUDE.md', File),
    (   exists_file(File)
    ->  read_file_to_codes(File, Codes),
        atom_codes(A, Codes),
        atomic_list_concat(Ls, '\n', A),
        look_blocks(Ls, 1, Blocks),
        maplist([W, D]>>downcase_atom(W, D), Words, Ds),
        findall(T, ( member(b(N, BLs), Blocks),
                     atomic_list_concat(BLs, '\n', BT),
                     downcase_atom(BT, BD),
                     forall(member(D, Ds), sub_atom(BD, _, _, _, D)),
                     format(atom(T), 'CLAUDE.md:~w~n~w', [N, BT]) ), Ts0),
        length(Ts0, NT),
        look_cap(paragraphs, Max),
        look_first(Ts0, Max, Ts),
        atomic_list_concat(Ts, '\n\n', Body),
        format(atom(Text), '~w~n~n(~w paragraphs hold ~w)~n', [Body, NT, Words])
    ;   Text = '(no CLAUDE.md)\n'
    ).

%% blocks: a run of lines up to a blank line, a new bullet (`* ', `- ')
%% at the start of a line, or a heading begins a block
look_blocks([], _, []).
look_blocks([L|Ls], N, Blocks) :-
    (   L == ''
    ->  N1 is N + 1, look_blocks(Ls, N1, Blocks)
    ;   look_block_rest(Ls, Body, Rest, K),
        Blocks = [b(N, [L|Body])|Blocks1],
        N1 is N + 1 + K,
        look_blocks(Rest, N1, Blocks1)
    ).

look_block_rest([], [], [], 0).
look_block_rest([L|Ls], Body, Rest, K) :-
    (   ( L == '' ; look_block_start(L) )
    ->  Body = [], Rest = [L|Ls], K = 0
    ;   look_block_rest(Ls, Body1, Rest, K1),
        Body = [L|Body1], K is K1 + 1
    ).

look_block_start(L) :-
    ( sub_atom(L, 0, _, _, '* ') ; sub_atom(L, 0, _, _, '- ') ; sub_atom(L, 0, _, _, '#') ), !.

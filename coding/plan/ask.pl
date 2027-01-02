%% coding/plan/ask.pl -- a task said in words, made a program: a language
%% model gives the FACTS, and rules make the code.
%%
%%     program_plan(+Task, -Result)
%%     program_plan(+Task, +Options, -Result)
%%     program_plan_given(+Json, +Options, -Result)
%%     plan_prompt(-System)
%%
%% The model is asked once for the fact sheets of the functions a task
%% needs (coding/plan/sheet.pl says what a sheet holds: types, refusals,
%% a kind of computation from a fixed list, its formulas, and examples).
%% The rules read each sheet, build the program by the kind's template,
%% check it (coding/ir/program.pl), and run each example by the IR's
%% reference, and (since 2.5.0) runs each function on the edges of its
%% parameters' ranges (plan_edges/3). A fault of any of these -- a sheet
%% that does not read, a type that does not fit, an example whose outcome
%% the formulas do not give, an edge with no outcome within a million
%% steps or with an overflow no example names -- is said in a sentence, and the model is asked again with its
%% last reply and the sentences (round `plan_repair'), up to `repairs'
%% times. The model writes no line of code: the writers of
%% coding/compiler/ write the program in Cocolog, Python or C.
%%
%% Result is planned(Program, Sheets, Log) or failed(Faults, Log), Log a
%% list of round(Name, Faults) in order, Faults the sentences of that
%% round's reply ([] for the reply that was planned). Options:
%%   name(N)      the program's name (default task)
%%   repairs(R)   repair rounds at most (2)
%%   edges(E)     false: no edge check; steps(N): N steps an edge, not a
%%                million (true)
%%
%% The model is library(reasoning/live)'s (lv_ask/4: its key, model and
%% cache, and its stubs, reason_live_stub(Key, Round, Reply), for a test):
%% with no model ready the result is failed(['no model'], []).

:- use_module('coding/plan/sheet.pl').
:- use_module('coding/plan/derive.pl').     % dv_task_signature/2 (3.1.0: where this file was loaded alone, plan_not_asked/3 asked nothing)
:- use_module('coding/ir/program.pl').
:- use_module(library(reasoning/live)).

program_plan(Task, Result) :-
    program_plan(Task, [], Result).

program_plan(Task, Options, Result) :-
    (   memberchk(name(Name), Options) -> true ; Name = task ),
    (   memberchk(repairs(R), Options) -> true ; R = 2 ),
    (   memberchk(edges(E), Options) -> true ; E = true ),
    (   pla_model
    ->  plan_prompt(System),
        format(atom(User), 'TASK:~n~w~n~nGive the sheets.', [Task]),
        pla_round(plan, System, User, Task, Name-E, R, [], Result)
    ;   Result = failed(['no model'], [])
    ).

%% program_plan_given(+Json, +Options, -Result): a plan from sheets the
%% caller supplies (a json/1 object or JSON text), with no model call. The
%% same sheet, program, example and edge checks run; Result is
%% planned(Program, Sheets, [round(given, [])]) or failed(Faults,
%% [round(given, Faults)]). Options: name(N), edges(E).
program_plan_given(Json, Options, Result) :-
    (   memberchk(name(Name), Options) -> true ; Name = task ),
    (   memberchk(edges(E), Options) -> true ; E = true ),
    (   Json = json(_)
    ->  json_codes(Json, Codes), atom_codes(Reply, Codes)
    ;   atom(Json) -> Reply = Json
    ;   catch(atom_string(Reply, Json), error(_, _), Reply = '') -> true       % a term that is no text has no sheet
    ),
    pla_judge(Reply, '', Name-E, Outcome),
    (   Outcome = ok(Program, Sheets)
    ->  Result = planned(Program, Sheets, [round(given, [])])
    ;   Outcome = faults(Faults),
        Result = failed(Faults, [round(given, Faults)])
    ).

pla_round(Round, System, User, Task, Name, R, Log0, Result) :-
    (   pla_ask(Round, System, User, Reply)
    ->  pla_judge(Reply, Task, Name, Outcome0),
        (   Outcome0 = ok(P0, _), plan_not_asked(Task, P0, Fault)
        ->  Outcome = faults([Fault])
        ;   Outcome = Outcome0
        ),
        (   Outcome = ok(Program, Sheets)
        ->  append(Log0, [round(Round, [])], Log),
            Result = planned(Program, Sheets, Log)
        ;   Outcome = faults(Fs),
            append(Log0, [round(Round, Fs)], Log),
            (   R > 0
            ->  R1 is R - 1,
                pla_repair_prompt(Task, Reply, Fs, User1),
                pla_round(plan_repair, System, User1, Task, Name, R1, Log, Result)
            ;   Result = failed(Fs, Log)
            )
        )
    ;   append(Log0, [round(Round, ['the model gave no reply'])], Log),
        Result = failed(['the model gave no reply'], Log)
    ).

%% plan_not_asked(+Task, +Program, -Fault): the task names its function,
%% `name(p: T, ...) -> T', and the program has none of that name and those
%% types. It fails where the program has it, and for a task that names none.
%% A type in another language's words (`str', `integer') is not compared.
plan_not_asked(Task, Program, Fault) :-
    catch(dv_task_signature(Task, sig(F, Ps, T)), _, fail),
    findall(PT, member(_-PT, Ps), PTs),
    \+ ( program_signature(Program, F, Ts, RT),
         maplist(pla_type_agrees, [T|PTs], [RT|Ts]) ),
    format(atom(Fault), 'the program has no function ~w(~w) -> ~w, which the task names: the first sheet must have that name and those types', [F, PTs, T]).

pla_type_agrees(Asked, Type) :-
    (   pls_type_text(Asked, T) -> T == Type ; true ).

%% The model asked, with the answer's JSON Schema where there is one; it
%% fails where the model gives no reply, as lv_ask/4 does.
pla_ask(Round, System, User, Reply) :-
    (   catch(plan_json_schema_file(File), _, fail)
    ->  setup_call_cleanup(
            ( getenv('REASON_LIVE_JSON_SCHEMA', Old) -> Had = yes ; Had = no ),
            ( setenv('REASON_LIVE_JSON_SCHEMA', File),
              lv_ask(Round, System, User, Reply)
            ),
            ( Had == no -> unsetenv('REASON_LIVE_JSON_SCHEMA') ; setenv('REASON_LIVE_JSON_SCHEMA', Old) ))
    ;   lv_ask(Round, System, User, Reply)
    ).

%% A model to ask: one that is ready, or one that rests after a failed
%% call, as the cache answers a request asked before with no call
%% (library(reasoning/live) refuses any other while it rests).
pla_model :-
    reason_live_ready, !.
pla_model :-
    reason_live_resting(_),
    lv_configured.

%% The reply judged: ok(Program, Sheets) or faults(Sentences). The edges
%% are run only once every example agrees: a formula that is wrong gives
%% edges that say nothing.
pla_judge(Reply, Task, Name-E, Outcome) :-
    (   lv_json(Reply, J)
    ->  (   lv_get(J, functions, Fs0), is_list(Fs0), Fs0 \== []
        ->  pla_sheets(Fs0, 1, Sheets, Faults0),
            (   Faults0 \== []
            ->  Outcome = faults(Faults0)
            ;   plan_program(Name, Sheets, Program, Faults1),
                (   Faults1 \== []
                ->  Outcome = faults(Faults1)
                ;   plan_examples(Program, Sheets, Ms),
                    (   Ms \== []
                    ->  findall(T, ( member(M, Ms), plan_mismatch_said(M, T) ), Ts),
                        Outcome = faults(Ts)
                    ;   E \== false,
                        ( E = steps(N) -> EO = [steps(N)] ; EO = [] ),
                        pla_asked_names(Task, Sheets, Asked),
                        plan_edges(Program, Sheets, [asked(Asked)|EO], Es),
                        Es \== []
                    ->  Outcome = faults(Es)
                    ;   Outcome = ok(Program, Sheets)
                    )
                )
            )
        ;   Outcome = faults(['the JSON object must have "functions", a list of one sheet at least'])
        )
    ;   pla_big_int(Reply, N)
    ->  format(atom(F), 'the JSON of the reply does not read: the number ~w is past 64 bits. An int outcome past 64 bits is an error: write "raise": "int_overflow" in the place of "value". A float is written with a point or an exponent', [N]),
        Outcome = faults([F])
    ;   Outcome = faults(['the reply has no JSON object that reads'])
    ).

%% The functions that the task's text names with a bracket after the name: each
%% is asked for, so each has its edges, though another one may call it (3.2.0).
pla_asked_names(Task, Sheets, Names) :-
    findall(F, ( member(S, Sheets), arg(1, S, F), atom_concat(F, '(', H), sub_atom(Task, B, _, _, H), dv_word_begins(Task, B) ), Fs0), sort(Fs0, Names).

%% The int past 64 bits that stops the reading of a reply's JSON (a model
%% writes out the 21! that overflows); library(json) says 40 digits of it.
pla_big_int(Reply, N) :-
    sub_atom(Reply, B, _, _, '{'), !, sub_atom(Reply, B, _, 0, T0),
    atom_codes(T0, Cs0), lv_loose_codes(Cs0, none, Cs), atom_codes(T, Cs),
    catch(( json_parse(T, _), fail ), error(_, json_at(N0)), true),
    atom(N0), atom_codes(N0, Ds0),
    ( Ds0 = [0'-|Ds] -> true ; Ds = Ds0 ),
    length(Ds, K), K >= 19, forall(member(D, Ds), pls_digit(D)),
    ( K >= 39 -> atom_concat(N0, '...', N) ; N = N0 ).

%% Each sheet read; its faults said with the function they are about.
%% A function with fewer than two examples is no function the rules can
%% check; one with no parameter has one outcome, and one example.
pla_sheets([], _, [], []).
pla_sheets([J|Js], I, [S|Ss], Faults) :-
    plan_sheet(J, S, Fs0),
    S = sheet(F, Ps, _, _, _, Exs, _),
    length(Exs, NE),
    (   Ps == [], NE =:= 0, Fs0 == []
    ->  Fs1 = ['give an example with its outcome']
    ;   Ps \== [], NE < 2, Fs0 == []
    ->  Fs1 = ['give two examples at least, each with its outcome']
    ;   Fs1 = Fs0
    ),
    (   F == invalid -> format(atom(Who), 'sheet ~d', [I]) ; Who = F ),
    findall(T, ( member(X, Fs1), format(atom(T), '~w: ~w', [Who, X]) ), Fs),
    I1 is I + 1,
    pla_sheets(Js, I1, Ss, Faults1),
    append(Fs, Faults1, Faults).

pla_repair_prompt(Task, Reply, Faults, User) :-
    findall(L, ( member(F, Faults), format(atom(L), '- ~w', [F]) ), Ls),
    atomic_list_concat(Ls, '\n', FT),
    format(atom(User),
           'TASK:~n~w~n~nYOUR LAST REPLY:~n~w~n~nTHE RULES FOUND THESE FAULTS IN IT:~n~w~n~nReply with the whole JSON object again, with each fault corrected. If a fault names a failing subformula in brackets, correct that part of the formula. If a fault lists candidate formula nodes, compare them with the failing example, choose the part that disagrees, and correct that part; if the example\'s arguments break an input condition stated in the task (for example a list said to be ascending), correct that FACT instead. "computation" is an object with "kind"; an iterate object has "state" ([{"name":N,"start":F},...]), "while", "update" ([{"name":N,"value":F},...]) and "result". Each example is {"args": [one value per parameter, in order], "value": V} or {"args": [...], "raise": NAME}. Where an example and the formulas disagree, decide from the TASK\'S MEANING which of the two is wrong, and correct that one.',
           [Task, Reply, FT]).

%% The JSON Schema for a plan answer, beside this file: a backend that
%% serves structured output is held to its shape; others get the same
%% shape in the prompt examples (and a refusal falls back in live.pl).
plan_json_schema_file(File) :-
    ep_like_env('CODING_PLAN_JSON_SCHEMA', on, V),
    \+ memberchk(V, [off, '0', no, false]),
    source_file(plan_json_schema_file(_), Here),
    file_directory_name(Here, Dir),
    atomic_list_concat([Dir, '/schema.json'], File),
    exists_file(File).

ep_like_env(Name, Default, Value) :-
    (   getenv(Name, V), V \== '' -> Value = V ; Value = Default ).

%% The system prompt: what a sheet is, as coding/plan/sheet.pl reads it.
%% No example here is a task that the tool is measured on, by its name or by
%% what it computes, as in derive.pl's prompts (3.1.0).
plan_prompt(System) :-
    atomic_list_concat([
'You give FACTS about the functions that a task needs. You do not write code: rules write the code from your facts.',
'',
'Reply with one JSON object and nothing else:',
'{"functions": [SHEET, ...]}',
'The first SHEET is the function that the task asks for. Give other sheets only for helpers that the first one calls.',
'',
'A SHEET:',
'{"name": NAME,',
' "params": [{"name": NAME, "type": TYPE, "min": NUMBER, "max": NUMBER}, ...],',
' "result": TYPE,',
' "requires": [{"when": FORMULA, "raise": NAME}, ...],',
' "computation": COMPUTATION,',
' "examples": [{"args": [...], "value": V} or {"args": [...], "raise": NAME}, ...]}',
'',
'"computation" is ALWAYS a JSON object with a "kind" field, never a bare string. Each example\'s "args" is one JSON array with one entry per parameter, in the function\'s order (for two list parameters names and scores, "args" is [names_list, scores_list]). One valid sheet, as an example of the exact JSON shape (not the task):',
'{"functions":[{"name":"sum_to","params":[{"name":"n","type":"int","min":0,"max":10000}],"result":"int","requires":[],"computation":{"kind":"fold","var":"i","from":"1","to":"n","start":"0","op":"add","term":"i"},"examples":[{"args":[1],"value":1},{"args":[3],"value":6}]}]}',
'One valid iterate sheet (not the task):',
'{"functions":[{"name":"grow","params":[{"name":"s","type":"int","min":0,"max":1000},{"name":"k","type":"int","min":0,"max":80}],"result":"int","requires":[],"computation":{"kind":"iterate","state":[{"name":"i","start":"0"},{"name":"r","start":"s"}],"while":"i < k","update":[{"name":"r","value":"2 * r + 5"},{"name":"i","value":"i + 1"}],"result":"r"},"examples":[{"args":[0,2],"value":15},{"args":[1,3],"value":43},{"args":[1000,80],"raise":"int_overflow"}]}]}',
'One valid iterate sheet over a list (not the task):',
'{"functions":[{"name":"without_zeros","params":[{"name":"xs","type":"list(int)","min":0}],"result":"list(int)","requires":[],"computation":{"kind":"iterate","state":[{"name":"out","start":"[]"},{"name":"i","start":"0"}],"while":"i < len(xs)","update":[{"name":"out","value":"if xs[i] != 0 then append(out, xs[i]) else out"},{"name":"i","value":"i + 1"}],"result":"out"},"examples":[{"args":[[]],"value":[]},{"args":[[0,1,0,2]],"value":[1,2]}]}]}',
'',
'A TYPE is "int", "float", "bool", "string", or "list(T)" with T a TYPE (a list of lists is "list(list(int))").',
'A NAME has lower-case letters, digits and single underscores, with a letter first. Use the names that the task gives. A function must not have the name of a call of the formulas (len, get, set, insert, append, remove, sublist, abs, float, trunc, code, substring, char, str, int, quot, rem).',
'"requires" are the inputs that the function refuses, tested in order before the computation, each with the name of its error.',
'An int has 64 bits: a result past it raises int_overflow. A float is a double. A division by zero raises zero_division; it needs no requires rule.',
'Do not invent a smaller integer range (such as 32-bit bounds) than the type or the task gives. If the task states bounds for a parameter, put those exact bounds in min and max; if the task allows any int, leave min and max out and include an int_overflow example for each overflow caused at the ends of the full 64-bit signed range (or the named error where the task names it).',
'A string is a sequence of Unicode characters (code points). An index of a string starts at 0.',
'"min" and "max" are the least and the greatest value of a number parameter that the task allows, and the least and the greatest length of a string or a list parameter. Leave them out where the task allows any value of the type. Where the task limits the elements of a list, "items" says it beside them: {"name":"xs","type":"list(int)","items":{"min":0,"max":500}} (for elements that are strings or lists, lengths; "items" can stand in "items" again). A parameter that is one node of a fixed length has that length as its min and its max.',
'The rules run each function that no other function of your sheets calls on the edges of these ranges (the ends, and values such as 0, -1, 2^31, 2^53 and 2^63 - 1 inside them; for a string, the empty string, one character, letters past ASCII, the texts of numbers, and your first example\'s string made as long as the min and the max, 500 characters at most; for a list, the empty list, short lists of such values, and your first example\'s list made as long as the min and the max, 10000 elements at most; for a list of lists, the empty list and your first example\'s list made longer), one parameter at a time, the others as in your first example. Each such input must give its outcome within a million steps (a step is about one operation, or one character that a string operation makes, or one element of a list that a list operation makes). For a range of large numbers, use a computation that halves or divides, not a loop through the range. Each int_overflow, float_overflow, zero_division, index_error, invalid_code or not_a_number that such an input raises must be in an example, where the task means it. A function that your formulas call must allow every argument that it gets there.',
'',
'COMPUTATION is one of these kinds. In a range, "from" and "to" are both included, and the variable counts up by 1.',
'{"kind": "formula", "value": F}',
'{"kind": "fold", "var": NAME, "from": F, "to": F, "start": F, "op": "add" | "mul" | "max" | "min", "term": F}',
'    the start, combined by op with the term for each value of the variable; with strings, op add puts each term after the value, and max and min compare strings; with lists, op add puts each term (a list) after the value',
'{"kind": "count", "var": NAME, "from": F, "to": F, "where": F}',
'    how many values of the variable make "where" true',
'{"kind": "first", "var": NAME, "from": F, "to": F, "where": F, "otherwise": F}',
'    the least value of the variable that makes "where" true; else "otherwise" (or "otherwise_raise": NAME in its place)',
'{"kind": "all", "var": NAME, "from": F, "to": F, "where": F}',
'    true when every value of the variable makes "where" true',
'{"kind": "any", "var": NAME, "from": F, "to": F, "where": F}',
'{"kind": "iterate", "state": [{"name": NAME, "start": F}, ...], "while": F, "update": [{"name": NAME, "value": F}, ...], "result": F}',
'    the states take their starts in order; while "while" is true, all the updates occur at the same time, each from the old values; then the result',
'A loop variable must not have the name of a parameter. A state can have the name of a parameter: its start can read the parameter, and the starts after it read the state.',
'',
'A FORMULA is a JSON string: numbers (a point or an exponent makes a float), true, false, strings in single quotes (\'abc\', with \\\' for a quote and \\\\ for a backslash), lists in square brackets ([1, 2, 3]), the names that are in scope (the parameters; the loop variable; the states), + - * /, quot, rem, == != < <= > >=, and, or, not, parentheses, abs(x), float(x), trunc(x), the string and list calls below, and calls of the other functions that you give.',
'/ always gives a float. quot is an int division that truncates toward zero. rem is its remainder, with the sign of the left side; a mod b is the remainder with the sign of b. trunc makes a float an int, toward zero.',
'STRINGS: a + b puts string b after string a. == != < <= > >= compare two strings in the order of their code points. len(s) is the number of characters. code(s, i) is the code point of the character at index i (index_error outside 0 to len(s) - 1). substring(s, i, j) is the characters from index i to index j, i included and j not (index_error unless 0 <= i <= j <= len(s)). char(n) is the string of the one character with code point n (invalid_code where n is no code point). str(n) is the decimal text of an int. int(s) is the int of a string that is an optional - and the digits 0 to 9 and nothing more (not_a_number for any other string; int_overflow past 64 bits). A string and a number do not mix: use str(n) or int(s).',
'LISTS: [a, b, c] is a list, and [] is the empty list. All the elements of a list have one type (an int in a list of floats is made a float). xs[i] (or get(xs, i)) is the element at index i, from 0; there is no negative index. len(xs) is the number of elements. set(xs, i, v) is xs with the element at index i made v. insert(xs, i, v) is xs with v put at index i (0 <= i <= len(xs)). append(xs, v) is xs with v put last. remove(xs, i) is xs without the element at index i. sublist(xs, i, j) is the elements from index i to index j, i included and j not. Each raises index_error for an index outside the list. a + b is list b after list a, two lists of one type. == and != compare two lists element by element; < and > do not compare lists. No call changes a list: each gives a new list, which you give to a state of an iterate, or return.',
'A TREE or a graph is a list of nodes: each node is a list, and a node refers to another node by its index in the list of nodes (for example [[key, left, right], ...], with -1 for no child; or [[keys], [child indexes]] for a node with many keys). The root is at index 0. Write each step of an algorithm on such a structure as a helper function, and loop with an iterate whose states hold the whole structure and the index of the current node.',
'A value can be: if C then A else B, as a whole value or in brackets. Never write Python\'s `A if C else B`; write `if C then A else B`.',
'Do not use // % = && || ! ** or calls of min or max.',
'',
'EXAMPLES: give 4 to 8 for the first function, and 2 or more for each helper. A string argument or value is a JSON string, and a list a JSON array. Find the outcome of each example from the MEANING OF THE TASK, not from your formulas: the examples are the check of the formulas. Include the edge cases (zero, negative values, the empty string, the empty list, the smallest inputs) and each error that the task names.'
    ], '\n', System).

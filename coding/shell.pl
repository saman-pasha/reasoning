%% coding/shell.pl -- one POSIX single-quote quoting for every generator.
%%
%%     codegen_shell_quote(+Value, -Quoted)
%%
%% Quoted is an atom whose text is Value wrapped in single quotes, with
%% every embedded single quote written the POSIX way: close the quote, a
%% backslash, the quote, reopen the quote. A path with a space, a dollar
%% sign or a backtick therefore reaches the command as one word.
%%
%% `~w' in a format string prints such an atom as its characters, so a
%% command is built with `~w' and the quoted atoms; `~s' would do too.

%% With CDPATH in the user's environment `cd src' can go to another src, in each
%% command of every program that loads this file.
:- unsetenv('CDPATH').

codegen_shell_quote(Value, Quoted) :-
    (   atom(Value)
    ->  atom_codes(Value, Codes)
    ;   string(Value)
    ->  string_codes(Value, Codes)
    ;   format(atom(Text), '~w', [Value]),
        atom_codes(Text, Codes)
    ),
    codegen_shell_escape(Codes, Escaped),
    Q = 39,
    append([Q|Escaped], [Q], All),
    atom_codes(Quoted, All).

codegen_shell_escape([], []).
codegen_shell_escape([C|Codes], Out) :-
    (   C =:= 39
    ->  Out = [39, 92, 39, 39|Rest]
    ;   Out = [C|Rest]
    ),
    codegen_shell_escape(Codes, Rest).

%% codegen_env_prefix(+KeyVar, -Prefix)
%%
%% The shell prefix that removes the selected key, CODING_ENDPOINT_KEY_ENV,
%% the keys of library(reasoning/live) and of its local server,
%% library(llm)'s two key defaults and each variable that a generator of
%% this process read its key from (`--key-env' names one) from a child's
%% environment. Prefix is empty when there is nothing to remove; otherwise
%% it ends with a space, ready to stand before the command. It holds for
%% one command: text of a caller's that can be several goes behind it as
%% `sh -c TEXT'.
codegen_env_prefix(KeyVar, Prefix) :-
    codegen_env_keys(KeyVar, Keys),
    codegen_env_unset(Keys, Options),
    (   Options == ''
    ->  Prefix = ''
    ;   format(atom(Prefix), 'env ~s ', [Options])
    ).

%% codegen_env_key_used(+KeyVar): a generator points its provider at this
%% variable, so no program that it runs after this sees it.
:- dynamic codegen_env_key/1.

codegen_env_key_used(KeyVar) :-
    (   codegen_env_key(KeyVar) -> true ; assertz(codegen_env_key(KeyVar)) ).

codegen_env_keys(KeyVar, Keys) :-
    findall(K, ( ( K = KeyVar ; codegen_env_key(K) ), atom(K), K \== '' ), Keys0),
    append(Keys0,
           ['CODING_ENDPOINT_KEY_ENV', 'CODING_ENDPOINT_TOKEN', 'CODING_ENDPOINT_IR_KEY',
            'REASON_LIVE_KEY', 'LOCAL_API_KEY', 'ANTHROPIC_API_KEY', 'OPENAI_API_KEY'],
           Keys1),
    sort(Keys1, Keys).

codegen_env_unset([], '').
codegen_env_unset([Key|Rest], Options) :-
    codegen_shell_quote(Key, QKey),
    codegen_env_unset(Rest, RestOptions),
    format(atom(Options), '-u ~w ~s', [QKey, RestOptions]).

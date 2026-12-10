%% tools/answer/sample.pl -- sample lines for tools/answer/support.pl that
%% ANOTHER HAND wrote: a language model, asked three times (since 1.234.0;
%% library(reasoning/live)).
%%
%%     COCOLOG_LIBRARY="$(dirname "$PWD"):$PWD/../cocolog/library" \
%%         ../cocolog/cocolog -s tools/answer/sample.pl
%%
%% It prints `+ S' for each true sentence the model wrote, `- S' for each
%% false one and `~ N | S | ?' for each noun and its sentence; the word
%% of the right sense's gloss, after the last bar, is the reader's to
%% fill in from WordNet. The replies are in the repository's cache of model
%% replies (cache/), keyed by the request, so a run with no key prints
%% the same lines; a first run wants REASON_LIVE_KEY and its kin (lesson
%% 13's header). tools/answer/support2.txt holds the lines as they were
%% printed, the labels read and the gloss words filled in (each sample's
%% header says by whom).
%% With sample files after `--' the model is told not to use their
%% subjects and nouns again: tools/answer/support3.txt is the run
%% `-- tools/answer/support.txt tools/answer/support2.txt' with
%% REASON_LIVE_MAX_TOKENS=9000 (the limit is a part of the request, and
%% so of the cache's key; at 4000 that run's replies had no text, and the
%% second sample's run was at 4000). tools/answer/support4.txt is the run
%% after the three files, at 9000 too, and support5.txt the run after the
%% four, where the nouns' reply was cut off at 9000 after three lines:
%% count the lines of each kind before a sample is used. Since 1.237.0
%% the tool counts them: a kind with fewer whole lines than its prompt
%% asks for (50, 50 and 24; a noun's line is whole with its bar) gets a
%% `# SHORT' line after it, and the limit is to be raised. A kind named
%% before the files (true, false or nouns) asks for that kind alone, so
%% that one short kind is asked again at a higher limit and the others
%% are not.

:- use_module(library(reasoning/live)).

sample_system('You write test sentences for a program that reads plain English. Write only the lines asked for, one a line, with no numbers, no headings and no other text.').

sample_prompt(true, 'Write 50 short TRUE sentences in plain English. Each sentence says what a common thing does or has, as a general fact: a subject with a or an (A dog ...), one verb in the simple present, and an object or one short phrase. Use 50 different subjects: animals, plants, tools, machines, vehicles, parts of the body, people named by their work, and things of nature. Use common words only. Use no pronouns, no commas and no names.').
sample_prompt(false, 'Write 50 short FALSE sentences in plain English. Each sentence has a subject with a or an (A fish ...), one verb in the simple present, and an object or one short phrase. Each takes a common subject and says of it what a different kind of thing does or has, so that every reader knows that the sentence is false (A fish climbs trees.). Use 50 different subjects: animals, plants, tools, machines, vehicles, parts of the body, people named by their work, and things of nature. Use common words only. Use no pronouns, no commas, no names and not the word not.').
sample_prompt(nouns, 'Write 24 lines of the form NOUN | SENTENCE. Each NOUN is a common English noun with two or more different meanings (bank, bat, seal). The SENTENCE is short and true, uses the noun once, and makes one of its meanings clear. For half of the lines choose a meaning that is not the most frequent one. Use 24 different nouns. The sentence has a subject, one verb in the simple present and what follows it. Use no pronouns, no commas and no names.').

main :-
    sample_system(S),
    current_prolog_flag(argv, [_|Args]),
    partition([A]>>memberchk(A, [true, false, nouns]), Args, Kinds, Files),
    sample_used(Files, Subjects, Nouns),
    forall(( sample_prompt(Kind, P0), ( Kinds == [] -> true ; memberchk(Kind, Kinds) ) ),
           (   sample_without(Kind, Subjects, Nouns, P0, P),
               catch(live:lv_ask(sample, S, P, R), E, ( print_message(error, E), fail )), atom(R)
           ->  atomic_list_concat(Lines, '\n', R),
               findall(L, ( member(L0, Lines), sample_trim(L0, L), L \== '', sample_whole(Kind, L) ), Ls),
               forall(member(L, Ls), sample_line(Kind, L)),
               length(Ls, N), sample_wanted(Kind, W),
               (   N < W
               ->  format("# SHORT: ~w of ~w ~w lines; the reply was cut off or the model wrote fewer (raise REASON_LIVE_MAX_TOKENS)~n", [N, W, Kind])
               ;   true
               )
           ;   format("# no reply for the ~w lines~n", [Kind])
           )).

sample_wanted(true, 50).
sample_wanted(false, 50).
sample_wanted(nouns, 24).

%% A whole line: a noun's has its bar (a reply cut off at the token limit
%% ends in half a line).
sample_whole(nouns, L) :- !, sub_atom(L, _, 1, _, '|').
sample_whole(_, _).

%% A LATER SAMPLE (-- FILE ...): the subjects and the nouns of the sample
%% files named are not to be used again, so the model writes new lines
%% (and the request, the cache's key, is a new one).
sample_used(Files, Subjects, Nouns) :-
    findall(L, ( member(F, Files), read_file_to_codes(F, Cs), atom_codes(A, Cs),
                 atomic_list_concat(Ls, '\n', A), member(L, Ls) ), Lines),
    findall(W, ( member(L, Lines), ( sub_atom(L, 0, 2, _, '+ ') ; sub_atom(L, 0, 2, _, '- ') ),
                 atomic_list_concat([_, _, W0|_], ' ', L), downcase_atom(W0, W) ), Ss0),
    sort(Ss0, Subjects),
    findall(W, ( member(L, Lines), sub_atom(L, 0, 2, _, '~ '),
                 atomic_list_concat([_, W|_], ' ', L) ), Ns0),
    sort(Ns0, Nouns).

sample_without(nouns, _, Nouns, P0, P) :- Nouns \== [], !,
    atomic_list_concat(Nouns, ', ', T), format(atom(P), '~w Do not use these nouns: ~w.', [P0, T]).
sample_without(Kind, Subjects, _, P0, P) :- Kind \== nouns, Subjects \== [], !,
    atomic_list_concat(Subjects, ', ', T), format(atom(P), '~w Do not use these subjects: ~w.', [P0, T]).
sample_without(_, _, _, P, P).

sample_line(true, L) :- format("+ ~w~n", [L]).
sample_line(false, L) :- format("- ~w~n", [L]).
sample_line(nouns, L) :- format("~~ ~w | ?~n", [L]).

sample_trim(L0, L) :-
    atom_codes(L0, Cs0), sample_strip(Cs0, Cs1), reverse(Cs1, R1), sample_strip(R1, R2), reverse(R2, Cs),
    atom_codes(L, Cs).

sample_strip([C|Cs], Out) :- code_type(C, space), !, sample_strip(Cs, Out).
sample_strip(Cs, Cs).

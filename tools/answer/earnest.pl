%% tools/answer/earnest.pl -- the sentences a language model writes IN
%% EARNEST, as lines for tools/answer/support.pl (since 1.237.0;
%% library(reasoning/answer)).
%%
%%     COCOLOG_LIBRARY="$(dirname "$PWD"):$PWD/../cocolog/library" \
%%         ../cocolog/cocolog -s tools/answer/earnest.pl -- [FILE]
%%
%% The samples sample.pl makes hold false sentences a model wrote ON
%% PURPOSE, each one false to every reader (A fish climbs trees.). A
%% second opinion that calls all of those false says nothing of the false
%% sentence a model writes when it means to say the truth: that one is
%% false in a detail, and the model that wrote it may well call it true
%% again. This tool collects such sentences. FILE (tools/answer/
%% earnest.txt unless named) has a question a line, of things a model
%% knows less well. Each question is answered as the loop answers it,
%% with one round for the nouns of its answer and NO second opinion, and
%% every sentence of the model's is printed as `? S': the ones in the
%% answer, and the ones a tool dropped, the reader could not read or a
%% noun's round had no room for. A READER then changes each `?' into `+'
%% (true) or `-' (false), and leaves `?' where the reader cannot tell;
%% support.pl reads the `+' and `-' lines, and its argument `second'
%% asks the second opinion of them. tools/answer/earnest1.txt is the
%% first such file, and its header says who read it. Since 1.238.0 a
%% sentence that is not in the answer has a line `# not in the answer
%% (WHY):' before it: such a sentence is in the model's own words, and
%% the loop does not say it. Since 1.240.0 the argument `second' after
%% the file runs the loop WITH its second opinion (one call more a
%% question): a sentence the reader cannot read that the second opinion
%% keeps has `# in the answer, not read:' before it, and one the second
%% opinion denies its reason. The run wants
%% REASON_LIVE_KEY and its kin (lesson 13's header: the loop asks no
%% model where none is set); the model's replies to the questions of
%% earnest.txt are in the repository's cache (cache/), so a second run
%% of them sends nothing.

:- use_module(library(reasoning/typology)).
:- use_module(library(reasoning/expand)).
:- use_module(library(reasoning/answer)).

main :-
    current_prolog_flag(argv, [_|Args]),
    exclude(==(second), Args, Files),
    ( Files = [F|_] -> true ; F = 'tools/answer/earnest.txt' ),
    ( memberchk(second, Args) -> Second = on ; Second = off ),
    typology_load(english), expand_set(lang, english),
    forall(member(O-V, [second-Second, depth-1, memory-off, store-off]), answer_set(O, V)),
    read_file_to_codes(F, Cs), atom_codes(Text, Cs),
    atomic_list_concat(Lines0, '\n', Text),
    exclude([L]>>( L == '' ; sub_atom(L, 0, 1, _, '#') ), Lines0, Qs),
    nb_setval('$en_seen', []), nb_setval('$en_calls', 0),
    forall(member(Q, Qs), en_question(Q)),
    nb_getval('$en_seen', Seen), length(Seen, N), nb_getval('$en_calls', Calls),
    length(Qs, NQ),
    format("# ~w questions, ~w model calls, ~w sentences~n", [NQ, Calls, N]).

en_question(Q) :-
    expand_reset,
    (   catch(answer_question(english, Q, _, answer(_, Items, Dropped, stats(C, _))), _, fail)
    ->  nb_getval('$en_calls', C0), C1 is C0 + C, nb_setval('$en_calls', C1),
        format("# ~w~n", [Q]),
        (   Items == [], Dropped = [dropped(Q, _)]
        ->  format("# (the question is not read)~n")
        ;   forall(member(item(T, [model|_], K), Items),
                   ( ( K = unread(_) -> format("# in the answer, not read:~n") ; true ), en_line(T) )),
            forall(( member(dropped(T, W), Dropped), en_wrote(W) ),
                   ( answer:aq_why(W, WT), format("# not in the answer (~w):~n", [WT]), en_line(T) ))
        )
    ;   format("# ~w~n# (no answer)~n", [Q])
    ).

%% The reasons a sentence the model wrote is not in the answer.
en_wrote(disagrees(_)).
en_wrote(reversed(_, _)).
en_wrote(unread).
en_wrote(other).
en_wrote(about_word).
en_wrote(off_topic).
en_wrote(enough).
en_wrote(denied).
en_wrote(denied(_)).
en_wrote(under(_)).

en_line(T) :-
    nb_getval('$en_seen', Seen),
    (   memberchk(T, Seen) -> true
    ;   nb_setval('$en_seen', [T|Seen]), format("? ~w~n", [T])
    ).

:- initialization(main, main).

%% reasoning tutorial 09 -- library(reasoning/neural): a network that reads English into the IR.
%%
%% TIER 2: `use_module(library(reasoning/neural))', from neural.pl.
%% Clauses only, over library(tensor_expr) and library(torch) -- so this
%% lesson needs library/torch.so built (sh modules/torch/build.sh) -- and
%% it trains nothing: it reads with the model shipped beside the library,
%% neural.rows, which tools/neural/train.pl writes.
%%
%%     cocolog -s tutorials/09-neural.pl
%%
%% THE PROBLEM THIS SOLVES. library(reasoning/typology) reads a sentence
%% into the IR with a grammar, and where the grammar has no rule the line
%% has no IR. This lesson reads with a network that learned the grammar's
%% readings from 19 516 of them (lexicon/prose-read.tsv): a TRANSFORMER, an
%% encoder over the sentence's tokens and a decoder that writes the IR.
%% Every tensor is a tensor_expr expression; the loop that trains it is a
%% Prolog predicate.
%%
%% THE IR IS WRITTEN AS A PREFIX SEQUENCE. A compound is its name and
%% arity, then its arguments; a list its length, then its elements; a leaf
%% a(X). Each token's arity is known, so the decoder knows at every step
%% how many argument places are open, and it stops when none is: what it
%% writes is ONE COMPLETE TERM, never a bracket short.
%%
%% A WORD IS COPIED. Most of the IR's words are a word of the sentence or
%% its lemma: `bought' buy, `teeth' tooth. Each token offers up to four
%% candidates, and the decoder points at one of them as well as it picks a
%% token of its own vocabulary, so a word no row of training held is read.

:- use_module(library(reasoning/typology)).
:- use_module(library(reasoning/neural)).

main :-
    typology_load(english),
    the_sequence, the_candidates, a_reading, a_word_never_seen,
    write(done), nl.

%% 1. THE SEQUENCE: an IR and its tokens, and back.
the_sequence :-
    IR = clause(smile, past, pos, pron(3, sg, m), none, [adv(shyly)]),
    neural_linear(IR, Seq),
    must('the IR as a prefix sequence', Seq,
         [f(clause, 6), a(smile), a(past), a(pos), f(pron, 3), a(3), a(sg), a(m), a(none), l(1), f(adv, 1), a(shyly)]),
    neural_linear(Back, Seq),
    must('and back', Back, IR).

%% 2. THE CANDIDATES a token offers a copy: as written, in lower case, and
%% the lemmas the endings and the typology's irregular forms give.
the_candidates :-
    neural_candidates(bought, S1), findall(A, member(slot(A, _), S1), A1),
    must('bought', A1, [bought, buy]),
    neural_candidates(teeth, S2), findall(A, member(slot(A, _), S2), A2),
    must('teeth', A2, [teeth, tooth]).

%% 3. A READING with the shipped model: the grammar's IR, from the network.
a_reading :-
    neural_pretrained(M),
    neural_ir(M, 'He smiled shyly.', IR),
    must('He smiled shyly.', IR, clause(smile, past, pos, pron(3, sg, m), none, [adv(shyly)])).

%% 4. A WORD NEVER SEEN is copied from the sentence.
a_word_never_seen :-
    neural_pretrained(M),
    neural_ir(M, 'Zed owns a bicycle.', IR),
    (   sub_atom_term(bicycle, IR) -> G = yes ; G = no ),
    must('bicycle is in the reading of Zed owns a bicycle.', G, yes).

sub_atom_term(X, X) :- !.
sub_atom_term(X, T) :- compound(T), T =.. [_|As], member(A, As), sub_atom_term(X, A), !.


%% Duplicated at the foot of every tutorial on purpose: one you can copy
%% anywhere and run is worth six repeated lines, and one that needs a support
%% file beside it stops working the moment it moves.

show(Label, Value) :- format("   ~w = ~q~n", [Label, Value]).

must(Label, Got, Want) :-
    (   Got =@= Want
    ->  format("   ~w = ~q~n", [Label, Got])
    ;   format("   ~w = ~q  BUT THIS LESSON SAYS ~q~n", [Label, Got, Want]),
        fail
    ).

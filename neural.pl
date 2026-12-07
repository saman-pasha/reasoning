%% cocolog -- library(reasoning/neural): a network that reads an English
%% sentence into the IR library(reasoning/typology) reads it into.
%%
%%     :- use_module(library(reasoning/neural)).
%%     ?- neural_pretrained(M), neural_ir(M, 'He smiled shyly.', IR).
%%     IR = clause(smile, past, pos, pron(3, sg, m), none, [adv(shyly)]).
%%
%% TIER 2, clauses only, over library(tensor_expr) and library(torch), as
%% library(reasoning/tagger) is. It LOADS where torch is absent -- the
%% tokens, the copy candidates, the IR as a sequence and back, and the
%% vocabularies are pure, and test/neural.pl proves them on any box -- and a
%% goal that touches a tensor then throws torch's existence_error.
%%
%% WHAT IT IS. A TRANSFORMER, an encoder over the sentence's tokens and a
%% decoder that writes the IR, trained on the pairs the grammar made:
%% lexicon/prose-read.tsv, the lines of the goal's two sets the typology
%% reads into an IR and a Cocolog. It learns the grammar's readings, and it
%% gives an IR where the grammar gives none -- a guess a reader of meaning
%% (tools/logic/meaning.pl) or the grammar's own checks must judge.
%%
%% THE IR IS WRITTEN AS A PREFIX SEQUENCE (neural_linear/2): a compound is
%% its name and arity, f(Name, N), then its N arguments; a list l(N) then
%% its elements; an atomic a(X); the K-th variable met v(K) (a code text's
%% compound c(N) and its name a leaf a(F), so a name is copied too, and a
%% variable f('$nr_var', 1) and its name). Each token's
%% arity is known, so the decoder knows at every step how many argument
%% places are open (a feature of its input), and the greedy decoder stops
%% when none is: whatever it writes is ONE COMPLETE TERM, never a
%% bracket short.
%%
%% A WORD IS COPIED, NOT GENERATED. 96 % of the IR's open-class atoms are
%% a word of the sentence or its lemma (`bought' buy, `goats' goat, `teeth'
%% tooth). Each token offers up to four candidates (neural_candidates/2): as
%% written, in lower case, and the lemmas the endings and the typology's
%% irregular verbs and nouns give, those the typology knows first. The
%% output is a class among the vocabulary's tokens AND the candidate slots
%% of the sentence (a pointer: the decoder's state against each slot's
%% key, the token's encoding plus the candidate's kind), so `Zed owns a
%% bicycle' copies zed and bicycle where no row ever held them. An atom
%% seen 200 times or more is always the vocabulary's (tense, number,
%% determiner, the common prepositions), never a copy.
%%
%% ---- THE SURFACE ------------------------------------------------------
%%
%%     neural_train(+Name, +Options)
%%         Trains on the pairs and saves under Name -- the parameters through
%%         params_save/2, the vocabularies and the shape as '$nr_vocab'/3.
%%         Options: pairs_file(F) (lexicon/prose-read.tsv beside the
%%         library), steps(S) (6000), batch(N) (32), lr(R) (0.0008),
%%         d(D) (128), heads(H) (4), layers(E, Dc) (2, 2), seed(S) (191),
%%         eval(K) (an evaluation on the dev set every K steps, 1000),
%%         verbose(true) prints the loss.
%%     neural_load(+Name, -Model)        the parameters back, and the vocabularies
%%     neural_free(+Model)
%%     neural_ir(+Model, +Sentence, -IR) the greedy reading, ONE complete term; fails
%%                                       where it would need a token it has no row for
%%     neural_ir_all(+Model, +Sentences, -IRs)   many sentences, one batch: none where it fails
%%     neural_evaluate(+Model, +Pairs, -Report)  report(Exact, Complete, N) over S-IR pairs: the share
%%                                       read exactly, the share read into one complete term
%%     neural_pretrained(-Model)         the model in this knowledge base under `neural', else
%%                                       the one shipped beside the library, neural.rows
%%     neural_export(+Name, +File)       the model's rows, one canonical term a line
%%
%%   pure, and proved without torch:
%%
%%     neural_tokens(+Sentence, -Tokens)    words (an inner ' or - kept) and marks
%%     neural_candidates(+Token, -Slots)    slot(Atom, Kind) each, four at most
%%     neural_linear(?IR, ?Seq)             the IR and its prefix sequence
%%     neural_pairs(+File, -Pairs)          the S-IR pairs of a read file
%%     neural_split(+Pairs, -Train, -Dev, -Test)    by a hash of the sentence: 2.5 % and 5 %
%%
%% A SECOND KIND OF TEXT (since 1.215.0): text(code), an option of
%% neural_train/2 kept in the model, reads English that holds Cocolog's
%% own names and terms -- library(reasoning/explain)'s, corpus/cocolog/
%% clauses.tsv's first column -- into the Cocolog clause of its second
%% (STATUS.md, THE REVERSE-ENGINEERING GOAL, step 6). Its tokens keep a
%% name whole (`with_local_clauses', `'$store_mute'', `=..';
%% neural_code_tokens/2), a token offers the atom or the number it spells
%% as its copy (neural_code_candidates/2), a variable of the clause is
%% '$nr_var'(Name) while it is a sequence, its name copied from the
%% English and made a variable again as it is read, and the dev and test
%% sets are whole predicates, by a hash of the clause's predicate. The
%% model's kind is the process's kind of text from its training or its
%% load on; options lmax(L) and tmax(T) size the sentence and the
%% sequence (24 and 80 unless given).
%%
%%     neural_code_tokens(+Text, -Tokens)
%%     neural_code_candidates(+Token, -Slots)
%%     neural_code_pretrained(-Model)    the model in this knowledge base under
%%                                       `code', else the one shipped beside the
%%                                       library, code.rows (COCOLOG_CODE_MODEL
%%                                       names another); neural_ir/3 with it
%%                                       reads English into a Cocolog clause

:- use_module(library(torch)).
:- use_module(library(tensor_expr)).
:- use_module(library(reasoning/typology)).

:- dynamic '$nr_vocab'/3.

%% ---- the tokens ---------------------------------------------------------------

neural_tokens(Text, Tokens) :-
    atom_codes(Text, Cs),
    phrase(nr_toks(Ts), Cs),
    findall(T, ( member(T0, Ts), atom_codes(T, T0) ), Tokens).

nr_toks([]) --> [].
nr_toks(Ts) --> [C], { code_type(C, space) }, !, nr_toks(Ts).
nr_toks([[C|Cs]|Ts]) --> [C], { nr_wc(C) }, !, nr_word(Cs), nr_toks(Ts).
nr_toks([[C]|Ts]) --> [C], nr_toks(Ts).

nr_word([Q, C|Cs]) --> [Q, C], { ( Q == 0'' ; Q == 0'- ), nr_wc(C) }, !, nr_word(Cs).
nr_word([C|Cs]) --> [C], { nr_wc(C) }, !, nr_word(Cs).
nr_word([]) --> [].

nr_wc(C) :- code_type(C, alnum).

%% ---- the kind of text ----------------------------------------------------------
%% english, the default, or code: the process reads by the kind of the
%% model last trained, loaded or read with.

nr_text(K) :- ( catch(nb_getval('$nr_text', K0), _, fail), atom(K0), K0 \== [] -> K = K0 ; K = english ).
nr_text_set(Cfg) :- ( memberchk(text-K, Cfg) -> true ; K = english ), nb_setval('$nr_text', K).

nr_tokens(S, Ts) :- ( nr_text(code) -> neural_code_tokens(S, Ts) ; neural_tokens(S, Ts) ).
nr_cands(T, Sl) :- ( nr_text(code) -> neural_code_candidates(T, Sl) ; neural_candidates(T, Sl) ).

%% A code text's tokens: a quoted atom or string whole, a name of letters,
%% digits and `_' (and a `'' inside a word, as `it's'), a run of symbol
%% characters, any other character alone.
neural_code_tokens(Text, Tokens) :-
    atom_codes(Text, Cs),
    phrase(nr_ctoks(Ts), Cs),
    findall(T, ( member(T0, Ts), atom_codes(T, T0) ), Tokens).

nr_ctoks([]) --> [].
nr_ctoks(Ts) --> [C], { code_type(C, space) }, !, nr_ctoks(Ts).
nr_ctoks([[Q|Qs]|Ts]) --> [Q], { ( Q == 0'' ; Q == 0'" ) }, !, nr_cquoted(Q, Qs), nr_ctoks(Ts).
nr_ctoks([[C|Cs]|Ts]) --> [C], { nr_cid(C) }, !, nr_cid_rest(Cs), nr_ctoks(Ts).
nr_ctoks([[C|Cs]|Ts]) --> [C], { nr_csym(C) }, !, nr_csym_rest(Cs), nr_ctoks(Ts).
nr_ctoks([[C]|Ts]) --> [C], nr_ctoks(Ts).

nr_cquoted(Q, [0'\\, C|Cs]) --> [0'\\, C], !, nr_cquoted(Q, Cs).
nr_cquoted(Q, [Q, Q|Cs]) --> [Q, Q], !, nr_cquoted(Q, Cs).
nr_cquoted(Q, [Q]) --> [Q], !.
nr_cquoted(Q, [C|Cs]) --> [C], !, nr_cquoted(Q, Cs).
nr_cquoted(_, []) --> [].

nr_cid_rest([0'', C|Cs]) --> [0'', C], { code_type(C, alpha) }, !, nr_cid_rest(Cs).
nr_cid_rest([C|Cs]) --> [C], { nr_cid(C) }, !, nr_cid_rest(Cs).
nr_cid_rest([]) --> [].

nr_csym_rest([C|Cs]) --> [C], { nr_csym(C) }, !, nr_csym_rest(Cs).
nr_csym_rest([]) --> [].

nr_cid(C) :- code_type(C, alnum), !.
nr_cid(0'_).

nr_csym(C) :- memberchk(C, `#$&*+-./:<=>?@^~\\`).

%% A code token's copy: a quoted atom the atom, a name the atom, a number
%% the number (and its text), a run of symbols or a mark the atom. Kinds:
%% 2 a name, 4 a quoted atom, 6 a number, 8 symbols, 10 a mark.
neural_code_candidates(T, Slots) :-
    atom_codes(T, Cs),
    (   Cs = [0''|_] -> ( catch(term_to_atom(X, T), _, fail), atom(X) -> Slots = [slot(X, 4)] ; Slots = [] )
    ;   Cs = [0'"|_] -> Slots = []
    ;   Cs = [C|_], code_type(C, digit) -> ( catch(atom_number(T, N), _, fail) -> Slots = [slot(N, 6), slot(T, 2)] ; Slots = [slot(T, 2)] )
    ;   Cs = [C|_], nr_cid(C) -> Slots = [slot(T, 2)]
    ;   Cs = [C|_], nr_csym(C) -> Slots = [slot(T, 8)]
    ;   Slots = [slot(T, 10)]
    ).

%% the shape of a token: 1 lower, 2 capitalised first word, 3 capitalised
%% inside, 4 all capitals, 5 a number in it, 6 a mark
nr_shape(T, _, 6) :- atom_codes(T, [C]), \+ nr_wc(C), !.
nr_shape(T, _, 5) :- atom_codes(T, Cs), member(C, Cs), code_type(C, digit), !.
nr_shape(T, _, 4) :- atom_length(T, L), L > 1, upcase_atom(T, T), downcase_atom(T, D), D \== T, !.
nr_shape(T, 0, 2) :- sub_atom(T, 0, 1, _, F), upcase_atom(F, F), downcase_atom(F, D), D \== F, !.
nr_shape(T, _, 3) :- sub_atom(T, 0, 1, _, F), upcase_atom(F, F), downcase_atom(F, D), D \== F, !.
nr_shape(_, _, 1).

nr_suffix(T, S) :-
    downcase_atom(T, L),
    (   sub_atom(L, _, 3, 0, S0) -> S = S0 ; S = L ).

%% ---- the candidates a token offers a copy ----------------------------------------
%% Kinds: 1 as written, 2 lower case, 3 -s, 4 -es, 5 -ies y, 6 -ed, 7 -d,
%% 8 -ied y, 9 -ed of a doubled consonant, 10 -ing, 11 -ing e, 12 -ing of a
%% doubled consonant, 13 's, 14 an irregular verb's form, 15 an irregular
%% noun's plural, 16 -ves f, 17 -ves fe, 18 -men man. The slot's kind id is
%% Kind * 2 + 1 when the typology knows the atom, Kind * 2 when it does not.

%% the copy slots a token: four of English, two of code (a name, or a
%% number and its text)
nr_k(K) :- ( nr_text(code) -> K = 2 ; K = 4 ).

neural_candidates(T, Slots) :-
    (   atom_codes(T, [C]), \+ nr_wc(C)
    ->  Slots = []
    ;   downcase_atom(T, L),
        findall(A-K, nr_cand(T, L, A, K), All),
        nr_cand_order(All, Ordered),
        nr_first_unique(Ordered, [], 4, Slots)
    ).

nr_cand(T, _, T, 1).
nr_cand(T, L, L, 2) :- L \== T.
nr_cand(_, L, A, K) :- nr_rule(L, A, K), A \== '', \+ sub_atom(A, _, 1, 0, '\'').
nr_cand(_, L, A, 14) :- ty_irregular_verb(english, A, _, _, Parts), member(_-L, Parts).
nr_cand(_, L, A, 15) :- ty_noun(english, A, _, _, _, L), A \== L.

nr_rule(L, A, 3) :- atom_concat(A, s, L), \+ atom_concat(_, s, A).
nr_rule(L, A, 4) :- atom_concat(A, es, L).
nr_rule(L, A, 5) :- atom_concat(B, ies, L), atom_concat(B, y, A).
nr_rule(L, A, 6) :- atom_concat(A, ed, L).
nr_rule(L, A, 7) :- atom_concat(A, d, L), atom_concat(_, e, A).
nr_rule(L, A, 8) :- atom_concat(B, ied, L), atom_concat(B, y, A).
nr_rule(L, A, 9) :- atom_concat(B, ed, L), nr_doubled(B, A).
nr_rule(L, A, 10) :- atom_concat(A, ing, L).
nr_rule(L, A, 11) :- atom_concat(B, ing, L), atom_concat(B, e, A).
nr_rule(L, A, 12) :- atom_concat(B, ing, L), nr_doubled(B, A).
nr_rule(L, A, 13) :- atom_concat(A, '\'s', L).
nr_rule(L, A, 16) :- atom_concat(B, ves, L), atom_concat(B, f, A).
nr_rule(L, A, 17) :- atom_concat(B, ves, L), atom_concat(B, fe, A).
nr_rule(L, A, 18) :- atom_concat(B, men, L), atom_concat(B, man, A).

nr_doubled(B, A) :- atom_length(B, N), N > 2, N1 is N - 1, sub_atom(B, N1, 1, 0, X), sub_atom(B, _, 1, 1, X), sub_atom(B, 0, N1, _, A).

%% as written and lower case first, then what the typology knows, then the rest
nr_cand_order(All, Ordered) :-
    findall(A-K2, ( member(A-K, All), K =< 2, nr_kind_id(A, K, K2) ), First),
    findall(A-K2, ( member(A-K, All), K > 2, nr_known(A), K2 is K * 2 + 1 ), Known),
    findall(A-K2, ( member(A-K, All), K > 2, \+ nr_known(A), K2 is K * 2 ), Rest),
    append([First, Known, Rest], Ordered).

nr_kind_id(A, K, K2) :- ( nr_known(A) -> K2 is K * 2 + 1 ; K2 is K * 2 ).

nr_first_unique([], _, _, []) :- !.
nr_first_unique(_, _, 0, []) :- !.
nr_first_unique([A-K|R], Seen, N, Slots) :-
    (   memberchk(A, Seen)
    ->  nr_first_unique(R, Seen, N, Slots)
    ;   Slots = [slot(A, K)|Slots1], N1 is N - 1,
        nr_first_unique(R, [A|Seen], N1, Slots1)
    ).

nr_known(A) :- ty_noun(english, A, _, _, _, _), !.
nr_known(A) :- ty_noun_in(english, A, _, _, _, _), !.
nr_known(A) :- ty_verb_in(english, A, _, _), !.
nr_known(A) :- ty_irregular_verb(english, A, _, _, _), !.
nr_known(A) :- ty_adjective(english, A, _, _, _), !.
nr_known(A) :- ty_adverb(english, A, _), !.

%% ---- the IR as a prefix sequence ---------------------------------------------------

neural_linear(IR, Seq) :-
    nonvar(Seq), var(IR), !,
    phrase(nr_unlin(T0), Seq),
    nr_vars(T0, IR).
neural_linear(IR, Seq) :-
    copy_term(IR, C), term_variables(C, Vs), nr_name_vars(Vs, 0),
    phrase(nr_lin(C), Seq).

nr_name_vars([], _).
nr_name_vars(['$nr_v'(K)|Vs], K) :- K1 is K + 1, nr_name_vars(Vs, K1).

nr_lin('$nr_v'(K)) --> !, [v(K)].
nr_lin(X) --> { atomic(X), X \== [] }, !, [a(X)].
nr_lin(L) --> { is_list(L) }, !, { length(L, N) }, [l(N)], nr_lins(L).
nr_lin('$nr_var'(N)) --> { nr_text(code) }, !, [f('$nr_var', 1), a(N)].
nr_lin(T) --> { nr_text(code) }, !, { compound_name_arguments(T, F, As), length(As, N) }, [c(N), a(F)], nr_lins(As).
nr_lin(T) --> { T =.. [F|As], length(As, N) }, [f(F, N)], nr_lins(As).
nr_lins([]) --> [].
nr_lins([X|Xs]) --> nr_lin(X), nr_lins(Xs).

nr_unlin('$nr_v'(K)) --> [v(K)], !.
nr_unlin(X) --> [a(X)], !.
nr_unlin(L) --> [l(N)], !, nr_unlins(N, L).
nr_unlin(T) --> [c(N)], !, [a(F)], { atom(F) }, nr_unlins(N, As), { compound_name_arguments(T, F, As) }.
nr_unlin(T) --> [f(F, N)], nr_unlins(N, As), { T =.. [F|As] }.
nr_unlins(0, []) --> !.
nr_unlins(N, [X|Xs]) --> nr_unlin(X), { N1 is N - 1 }, nr_unlins(N1, Xs).

%% '$nr_v'(K) placeholders to fresh variables, one a number
nr_vars(T0, T) :- nr_vars(T0, T, [], _).
nr_vars('$nr_v'(K), V, M0, M) :- !, ( memberchk(K-V0, M0) -> V = V0, M = M0 ; M = [K-V|M0] ).
nr_vars(X, X, M, M) :- atomic(X), !.
nr_vars(T0, T, M0, M) :- T0 =.. [F|As0], nr_vars_list(As0, As, M0, M), T =.. [F|As].
nr_vars_list([], [], M, M).
nr_vars_list([X0|Xs0], [X|Xs], M0, M) :- nr_vars(X0, X, M0, M1), nr_vars_list(Xs0, Xs, M1, M).

nr_arity(a(_), 0).
nr_arity(v(_), 0).
nr_arity(l(N), N).
nr_arity(f(_, N), N).
nr_arity(c(N), A) :- A is N + 1.

%% ---- the pairs ----------------------------------------------------------------

neural_pairs(File, Pairs) :-
    read_file_to_codes(File, Cs), atom_codes(A, Cs),
    atomic_list_concat(Lines, '\n', A),
    findall(S-IR, ( member(L, Lines), L \== '',
                    atomic_list_concat([S, IRt|_], '\t', L), S \== none,
                    nr_pair_term(IRt, IR) ), Pairs).

%% A pair's term: a code pair's clause its variables '$nr_var'(Name).
nr_pair_term(T, IR) :-
    nr_text(code), !,
    catch(read_term_from_atom(T, IR, [variable_names(Vs)]), _, fail),
    maplist([N=V]>>( V = '$nr_var'(N) ), Vs).
nr_pair_term(T, IR) :- catch(term_to_atom(IR, T), _, fail).

%% '$nr_var'(Name) variables again, one a name.
nr_unvar(T0, T) :- nr_unvar(T0, T, [], _).
nr_unvar(X, X, M, M) :- var(X), !.
nr_unvar('$nr_var'(N), V, M0, M) :- !, ( memberchk(N-V0, M0) -> V = V0, M = M0 ; M = [N-V|M0] ).
nr_unvar(X, X, M, M) :- atomic(X), !.
nr_unvar(T0, T, M0, M) :- T0 =.. [F|As0], nr_unvar_list(As0, As, M0, M), T =.. [F|As].
nr_unvar_list([], [], M, M).
nr_unvar_list([X0|Xs0], [X|Xs], M0, M) :- nr_unvar(X0, X, M0, M1), nr_unvar_list(Xs0, Xs, M1, M).

neural_split(Pairs, Train, Dev, Test) :-
    findall(P, ( member(P, Pairs), nr_part(P, train) ), Train),
    findall(P, ( member(P, Pairs), nr_part(P, dev) ), Dev),
    findall(P, ( member(P, Pairs), nr_part(P, test) ), Test).

nr_part(S-IR, Part) :-
    ( nr_text(code), nr_code_key(IR, K) -> Key = K ; Key = S ),
    atom_codes(Key, Cs), foldl(nr_hash_step, Cs, 5381, H), B is H mod 40,
    (   B =< 1 -> Part = test ; B =:= 2 -> Part = dev ; Part = train ).
nr_hash_step(C, H0, H) :- H is (H0 * 33 + C) mod 1000000007.

%% A code pair's predicate, so that a predicate's clauses fall in one set.
nr_code_key(X, _) :- var(X), !, fail.
nr_code_key((H :- _), K) :- !, nr_code_key(H, K).
nr_code_key((H --> _), K) :- !, nr_code_key(H, K).
nr_code_key((H => _), K) :- !, nr_code_key(H, K).
nr_code_key(mode(H, _), K) :- !, nr_code_key(H, K).
nr_code_key(mode(H), K) :- !, nr_code_key(H, K).
nr_code_key(test(N/A), K) :- !, format(atom(K), '~w/~w', [N, A]).
nr_code_key(_:H, K) :- !, nr_code_key(H, K).
nr_code_key(H, K) :- callable(H), functor(H, N, A), format(atom(K), '~w/~w', [N, A]).

nr_default_pairs(F) :-
    nr_library_dir(D), atom_concat(D, '/reasoning/lexicon/prose-read.tsv', F), exists_file(F), !.
nr_default_pairs('lexicon/prose-read.tsv').

nr_library_dir(D) :-
    (   getenv('COCOLOG_LIBRARY', P) -> atomic_list_concat(Ds, ':', P) ; Ds = [] ),
    member(D, Ds), D \== ''.

%% ---- the vocabularies -----------------------------------------------------------
%% words: lower case, seen twice; suffixes: seen five times; tokens: the
%% targets that are no copy, seen twice. Ids 0 padding, 1 the start (tokens)
%% or unknown (words, suffixes), 2 unknown (tokens), 3 a copied atom the
%% vocabulary has no row for (an input of the decoder, never a target).

nr_freq_limit(200).

nr_build_vocab(Train, vocab(WordsA, SufsA, TokA, TokList, Freq)) :-
    findall(L, ( member(S-_, Train), nr_tokens(S, Ts), member(T, Ts), downcase_atom(T, L) ), Ws),
    nr_counted(Ws, 2, WordList), nr_assoc_from(WordList, 2, WordsA),
    findall(X, ( member(S-_, Train), nr_tokens(S, Ts), member(T, Ts), nr_suffix(T, X) ), Ss),
    nr_counted(Ss, 5, SufList), nr_assoc_from(SufList, 2, SufsA),
    findall(X, ( member(_-IR, Train), neural_linear(IR, Seq), member(a(X), Seq), atom(X) ), As),
    msort(As, AsS), clumped(AsS, AsC), nr_freq_limit(Lim),
    findall(X, ( member(X-C, AsC), C >= Lim ), FreqL), list_to_assoc_set(FreqL, Freq),
    findall(Tok, ( member(S-IR, Train), nr_example_targets(S, IR, Freq, Targets), member(tok(Tok), Targets) ), Toks),
    nr_counted(Toks, 2, TokList0),
    append([pad, start, unk, copy], TokList0, TokList),
    nr_assoc_from(TokList, 0, TokA).

list_to_assoc_set(L, A) :- findall(X-t, member(X, L), P), list_to_assoc(P, A).

nr_counted(Xs, Min, Kept) :-
    msort(Xs, S), clumped(S, C),
    findall(X, ( member(X-N, C), N >= Min ), Kept).

nr_assoc_from(List, From, Assoc) :-
    findall(X-I, ( nth0(I0, List, X), I is I0 + From ), P),
    list_to_assoc(P, Assoc).

%% an example's targets: tok(Token) or copy(I, K)
nr_example_targets(S, IR, Freq, Targets) :-
    nr_tokens(S, Ts),
    findall(Sl, ( member(T, Ts), nr_cands(T, Sl) ), Slots),
    neural_linear(IR, Seq),
    findall(Tg, ( member(Tok, Seq), nr_target(Tok, Slots, Freq, Tg) ), Targets).

nr_target(a(X), Slots, Freq, copy(I, K)) :-
    (   atom(X) -> \+ get_assoc(X, Freq, _) ; number(X), nr_text(code) ),
    nth0(I, Slots, Sl), nth0(K, Sl, slot(X0, _)), X0 == X, !.
nr_target(Tok, _, _, tok(Tok)).

%% ---- an example, encoded ----------------------------------------------------------
%% ex(Words, Sufs, Shapes, Slots, Ins, Copies, Rems, Targets, Seq): the
%% encoder's three ids a token, the slot kinds a token (four, 0 for none),
%% and per step of the decoder its input token id, the token a copy came
%% from (-1 for none), the open places before it, and the class it must
%% give (-1 where no row holds it).

nr_encode_sentence(V, S, enc(Ts, Wids, Sids, Shids, SlotRows)) :-
    V = vocab(WordsA, SufsA, _, _, _),
    nr_tokens(S, Ts),
    findall(Id, ( member(T, Ts), downcase_atom(T, L), ( get_assoc(L, WordsA, Id0) -> Id = Id0 ; Id = 1 ) ), Wids),
    findall(Id, ( member(T, Ts), nr_suffix(T, X), ( get_assoc(X, SufsA, Id0) -> Id = Id0 ; Id = 1 ) ), Sids),
    findall(Id, ( nth0(I, Ts, T), nr_shape(T, I, Id) ), Shids),
    findall(Sl, ( member(T, Ts), nr_cands(T, Sl) ), SlotRows).

nr_example(V, Cfg, S-IR, ex(E, Ins, Copies, Rems, Targets)) :-
    V = vocab(_, _, TokA, _, Freq),
    nr_cfg(Cfg, lmax, LMax), nr_cfg(Cfg, tmax, TMax), nr_k(K),
    nr_encode_sentence(V, S, E), E = enc(Ts, _, _, _, SlotRows),
    length(Ts, NT), NT =< LMax,
    nr_example_targets_rows(S, IR, SlotRows, Freq, Tgs),
    length(Tgs, NS), NS =< TMax,
    neural_linear(IR, Seq),
    nr_steps(Seq, Tgs, TokA, K, start, -1, 1, Ins, Copies, Rems, Targets).

nr_example_targets_rows(_, IR, Slots, Freq, Targets) :-
    neural_linear(IR, Seq),
    findall(Tg, ( member(Tok, Seq), nr_target(Tok, Slots, Freq, Tg) ), Targets).

nr_steps([], [], _, _, _, _, _, [], [], [], []).
nr_steps([Tok|Toks], [Tg|Tgs], TokA, K, Prev, PrevCopy, Open, [In|Ins], [PrevCopy|Cs], [R|Rs], [Cl|Cls]) :-
    nr_input_id(Prev, TokA, In),
    R is min(Open, 15),
    nr_class(Tg, TokA, K, Cl),
    ( Tg = copy(I, _) -> Copy = I ; Copy = -1 ),
    nr_arity(Tok, A), Open1 is Open - 1 + A,
    nr_steps(Toks, Tgs, TokA, K, Tok, Copy, Open1, Ins, Cs, Rs, Cls).

nr_input_id(start, _, 1) :- !.
nr_input_id(Tok, TokA, Id) :- ( get_assoc(Tok, TokA, Id0) -> Id = Id0 ; Tok = a(_) -> Id = 3 ; Id = 2 ).

nr_class(tok(Tok), TokA, _, C) :- !, ( get_assoc(Tok, TokA, C0), C0 > 3 -> C = tok(C0) ; C = -1 ).
nr_class(copy(I, K0), _, K, slot(J)) :- J is I * K + K0.

%% ---- the shape of the network --------------------------------------------------

nr_cfg(Cfg, Key, V) :- memberchk(Key-V, Cfg).
nr_cfg_drop(Cfg, P) :- ( memberchk(drop-P0, Cfg) -> P = P0 ; P = 0.0 ).

nr_default_cfg([d-128, heads-4, enc-2, dec-2, lmax-24, tmax-80, rem-16, kinds-40, shapes-8]).

%% the parameters, in one order: embeddings, the encoder's layers, its
%% norm, the decoder's layers, its norm, the output. A layer's norms are
%% one tensor, a row a gain or a bias, and its queries, keys and values one
%% matrix: tensor_grad/3 takes 64 parameters at most, and two encoder and
%% two decoder layers are 47 this way.
nr_new_params(Cfg, Sizes, Ps) :-
    nr_cfg(Cfg, d, D), nr_cfg(Cfg, enc, NE), nr_cfg(Cfg, dec, ND),
    nr_cfg(Cfg, lmax, LM), nr_cfg(Cfg, tmax, TM), nr_cfg(Cfg, rem, NR), nr_cfg(Cfg, kinds, NK), nr_cfg(Cfg, shapes, NSh),
    Sizes = sizes(NW, NS, NV),
    F is 4 * D,
    findall(P, ( member(R, [NW, NS, NSh, LM, NK, NV, TM, NR]), nr_emb(R, D, P) ), Embs),
    findall(L, ( between(1, NE, _), nr_enc_layer_params(D, F, L) ), EncL), append(EncL, EncPs),
    nr_norm_params(D, 1, EncN),
    findall(L, ( between(1, ND, _), nr_dec_layer_params(D, F, L) ), DecL), append(DecL, DecPs),
    nr_norm_params(D, 1, DecN),
    Wout := parameter(glorot(D, NV)), Bout := parameter(zeros([1, NV])), Wp := parameter(glorot(D, D)),
    append([Embs, EncPs, [EncN], DecPs, [DecN], [Wout, Bout, Wp]], Ps).

nr_emb(R, D, P) :- P := parameter(randn([R, D]) * 0.1).
%% K norms: rows gain, bias, gain, bias ...
nr_norm_params(D, K, P) :-
    findall(X, ( between(1, K, _), member(X, [ones([1, D]), zeros([1, D])]) ), Xs),
    P := parameter(cat(Xs, 0)).
nr_ffn_params(D, F, [W1, C1, W2, C2]) :-
    W1 := parameter(glorot(D, F)), C1 := parameter(zeros([1, F])),
    W2 := parameter(glorot(F, D)), C2 := parameter(zeros([1, D])).
nr_enc_layer_params(D, F, [N, Wqkv, Wo|Ff]) :-
    nr_norm_params(D, 2, N),
    D3 is 3 * D, Wqkv := parameter(glorot(D, D3)), Wo := parameter(glorot(D, D)),
    nr_ffn_params(D, F, Ff).
nr_dec_layer_params(D, F, [N, Wqkv, Wo, Cq, Ckv, Co|Ff]) :-
    nr_norm_params(D, 3, N),
    D2 is 2 * D, D3 is 3 * D,
    Wqkv := parameter(glorot(D, D3)), Wo := parameter(glorot(D, D)),
    Cq := parameter(glorot(D, D)), Ckv := parameter(glorot(D, D2)), Co := parameter(glorot(D, D)),
    nr_ffn_params(D, F, Ff).

%% the parameters by name: m(Embs, EncLayers, EncNorm, DecLayers, DecNorm, Out)
nr_unpack(Cfg, Ps, m(Embs, EncLs, EncN, DecLs, DecN, Out)) :-
    nr_cfg(Cfg, enc, NE), nr_cfg(Cfg, dec, ND),
    length(Embs, 8), append(Embs, R1, Ps),
    nr_take_layers(NE, 7, R1, EncLs, R2),
    R2 = [EncN|R3],
    nr_take_layers(ND, 10, R3, DecLs, R4),
    R4 = [DecN|Out],
    length(Out, 3).

nr_take_layers(0, _, R, [], R) :- !.
nr_take_layers(N, W, Ps, [L|Ls], R) :-
    length(L, W), append(L, R1, Ps), N1 is N - 1, nr_take_layers(N1, W, R1, Ls, R).

%% ---- the network, as procedures ----------------------------------------------------

%% the norm of the K-th pair of rows of N
nr_ln(N, K, X, Y) --> { G is 2 * K, G1 is G + 1, B1 is G + 2 },
    Y = layer_norm(X) * rows(N, G, G1) + rows(N, G1, B1).

%% attention, Q from X and K, V from M; QKV is X's three at once (self) or
%% q(Q, KV) for Q from X and K, V from M (cross)
nr_attn(Ws, Wo, X, M, Mask, H, Dh, Out) -->
    { D is H * Dh, D2 is 2 * D, D3 is 3 * D, Scale is 1.0 / sqrt(Dh) },
    nr_qkv(Ws, X, M, D, D2, D3, Q, K, V),
    nr_heads(0, H, Dh, Scale, Q, K, V, Mask, Os),
    Out = cat(Os, 1) matmul Wo.

nr_qkv(self(Wqkv), X, _, D, D2, D3, Q, K, V) -->
    QKV = X matmul Wqkv, Q = cols(QKV, 0, D), K = cols(QKV, D, D2), V = cols(QKV, D2, D3).
nr_qkv(cross(Cq, Ckv), X, M, D, D2, _, Q, K, V) -->
    Q = X matmul Cq, KV = M matmul Ckv, K = cols(KV, 0, D), V = cols(KV, D, D2).

nr_heads(H, H, _, _, _, _, _, _, []) --> !.
nr_heads(I, H, Dh, Scale, Q, K, V, Mask, [O|Os]) -->
    { F is I * Dh, T is F + Dh },
    S = (cols(Q, F, T) matmul transpose(cols(K, F, T))) * Scale + Mask,
    A = softmax(S),
    O = A matmul cols(V, F, T),
    { I1 is I + 1 },
    nr_heads(I1, H, Dh, Scale, Q, K, V, Mask, Os).

nr_ffn([W1, C1, W2, C2], X, Y) --> Y = gelu(X matmul W1 + C1) matmul W2 + C2.

%% DROPOUT (training only): a share P of X's values set to zero and the rest
%% scaled by 1/(1-P). tensor_expr has no comparison, so the 0/1 mask is
%% relu(R - P) / (abs(R - P) + 1e-9) of a uniform R. P is '$nr_drop', which
%% the fit loop sets around a training step and nothing else does.
nr_dropout(X, Y) -->
    { nr_drop_p(P) },
    (   { P =< 0.0 }
    ->  { Y = X }
    ;   { Keep is 1.0 / (1.0 - P), NP is -P },
        S = shape(X),
        R = rand(S) + NP,
        Y = X * (relu(R) / (abs(R) + 1.0e-9)) * Keep
    ).

nr_drop_p(P) :- ( catch(nb_getval('$nr_drop', P0), _, fail), number(P0) -> P = P0 ; P = 0.0 ).

nr_enc_layer([N, Wqkv, Wo|Ff], X, Mask, H, Dh, Y) -->
    nr_ln(N, 0, X, Xn),
    nr_attn(self(Wqkv), Wo, Xn, Xn, Mask, H, Dh, A0),
    nr_dropout(A0, A),
    X2 = X + A,
    nr_ln(N, 1, X2, Xn2),
    nr_ffn(Ff, Xn2, Fo0),
    nr_dropout(Fo0, Fo),
    Y = X2 + Fo.

nr_dec_layer([N, Wqkv, Wo, Cq, Ckv, Co|Ff], X, Enc, SelfMask, CrossMask, H, Dh, Y) -->
    nr_ln(N, 0, X, Xn),
    nr_attn(self(Wqkv), Wo, Xn, Xn, SelfMask, H, Dh, A0),
    nr_dropout(A0, A),
    X2 = X + A,
    nr_ln(N, 1, X2, Xn2),
    nr_attn(cross(Cq, Ckv), Co, Xn2, Enc, CrossMask, H, Dh, A20),
    nr_dropout(A20, A2),
    X3 = X2 + A2,
    nr_ln(N, 2, X3, Xn3),
    nr_ffn(Ff, Xn3, Fo0),
    nr_dropout(Fo0, Fo),
    Y = X3 + Fo.

nr_enc_layers([], X, _, _, _, X) --> [].
nr_enc_layers([L|Ls], X, Mask, H, Dh, Y) --> nr_enc_layer(L, X, Mask, H, Dh, X1), nr_enc_layers(Ls, X1, Mask, H, Dh, Y).
nr_dec_layers([], X, _, _, _, _, _, X) --> [].
nr_dec_layers([L|Ls], X, Enc, SM, CM, H, Dh, Y) -->
    nr_dec_layer(L, X, Enc, SM, CM, H, Dh, X1), nr_dec_layers(Ls, X1, Enc, SM, CM, H, Dh, Y).

%% nr_encode(+Cfg, +Ps, +EB, -Enc, -Keys, -SE): the sentences' tokens to their
%% encodings [N*L, D], the slots' keys [N*L*K, D], and the tokens' one-hot
%% sentence rows [N*L, N] the decoder's masks are made from.
nr_encode(Cfg, Ps, eb(N, Wid, Sid, Shid, Pid, SeqE, ValidE, SlotPos, SlotKind, _, _, _), Enc, Keys, SE) -->
    { nr_unpack(Cfg, Ps, m([Ew, Es, Esh, Ep, Ek, _, _, _], EncLs, EncN, _, _, _)),
      nr_cfg(Cfg, heads, H), nr_cfg(Cfg, d, D), Dh is D // H },
    SE = index_rows(eye(N), SeqE),
    Mask = ((SE matmul transpose(SE)) * ValidE - 1.0) * 1.0e9,
    X00 = index_rows(Ew, Wid) + index_rows(Es, Sid) + index_rows(Esh, Shid) + index_rows(Ep, Pid),
    nr_dropout(X00, X0),
    nr_enc_layers(EncLs, X0, Mask, H, Dh, X),
    nr_ln(EncN, 0, X, Enc),
    Keys = index_rows(Enc, SlotPos) + index_rows(Ek, SlotKind).

%% nr_decode_logits(+Cfg, +Ps, +EB, +Enc, +Keys, +SE, +DB, -Logits): the
%% decoder over T steps of N sentences, [N*T, V + L*K]: the vocabulary's
%% tokens, then the slots of the sentence the row is in.
nr_decode_logits(Cfg, Ps, eb(N, _, _, _, _, _, ValidE, _, _, SeqS, Local, SlotValid), Enc, Keys, SE,
                 db(Din, CopyPos, Dpos, Drem, SeqD, Pq, Pk), Logits) -->
    { nr_unpack(Cfg, Ps, m([_, _, _, _, _, Et, Epd, Er], _, _, DecLs, DecN, [Wout, Bout, Wp])),
      nr_cfg(Cfg, heads, H), nr_cfg(Cfg, d, D), Dh is D // H, nr_cfg(Cfg, lmax, LM), nr_k(K),
      LK is LM * K, PScale is 1.0 / sqrt(D) },
    SD = index_rows(eye(N), SeqD),
    CrossMask = ((SD matmul transpose(SE)) * ValidE - 1.0) * 1.0e9,
    Dd = Pk - Pq,
    Fut = relu(Dd) - relu(Dd - 1.0),
    SelfMask = ((SD matmul transpose(SD)) * (1.0 - Fut) - 1.0) * 1.0e9,
    EncZ = cat([Enc, zeros([1, D])], 0),
    Y00 = index_rows(Et, Din) + index_rows(EncZ, CopyPos) + index_rows(Epd, Dpos) + index_rows(Er, Drem),
    nr_dropout(Y00, Y0),
    nr_dec_layers(DecLs, Y0, Enc, SelfMask, CrossMask, H, Dh, Y),
    nr_ln(DecN, 0, Y, Hd),
    VL = Hd matmul Wout + Bout,
    SS = index_rows(eye(N), SeqS),
    Fold = index_rows(eye(LK), Local),
    PL = (((Hd matmul Wp) matmul transpose(Keys)) * PScale * (SD matmul transpose(SS))) matmul Fold
         + ((SD matmul SlotValid) - 1.0) * 1.0e9,
    Logits = cat([VL, PL], 1).

nr_forward(Cfg, Ps, EB, DB, Logits) -->
    nr_encode(Cfg, Ps, EB, Enc, Keys, SE),
    nr_decode_logits(Cfg, Ps, EB, Enc, Keys, SE, DB, Logits).

%% ---- a batch as tensors --------------------------------------------------------------
%% nr_enc_batch(+Cfg, +Encs, -EB): N encoded sentences, each padded to LMAX
%% tokens; the slots K a token.

nr_enc_batch(Cfg, Encs, eb(N, Wid, Sid, Shid, Pid, SeqE, ValidE, SlotPos, SlotKind, SeqS, Local, SlotValid)) :-
    nr_cfg(Cfg, lmax, LM), nr_k(K), length(Encs, N), LM1 is LM - 1, K1 is K - 1,
    findall(W, ( member(enc(_, Ws, _, _, _), Encs), nr_padded(Ws, LM, 0, P), member(W, P) ), WL),
    findall(W, ( member(enc(_, _, Ss, _, _), Encs), nr_padded(Ss, LM, 0, P), member(W, P) ), SL),
    findall(W, ( member(enc(_, _, _, Hs, _), Encs), nr_padded(Hs, LM, 0, P), member(W, P) ), HL),
    findall(I, ( between(1, N, _), between(0, LM1, I) ), PL),
    findall(Nn, ( between(0, N, Nn), Nn < N, between(0, LM1, _) ), SeqL),
    findall(F, ( member(enc(Ts, _, _, _, _), Encs), length(Ts, NT), between(0, LM1, I), ( I < NT -> F = 1.0 ; F = 0.0 ) ), VL),
    findall(Pos, ( between(0, N, Nn), Nn < N, between(0, LM1, I), between(0, K1, _), Pos is Nn * LM + I ), SPL),
    findall(Kd, ( member(enc(_, _, _, _, Rows), Encs), nr_padded(Rows, LM, [], PR), member(Row, PR), between(0, K1, Kk), ( nth0(Kk, Row, slot(_, Kd0)) -> Kd = Kd0 ; Kd = 0 ) ), SKL),
    findall(Nn, ( between(0, N, Nn), Nn < N, between(0, LM1, _), between(0, K1, _) ), SeqSL),
    findall(J, ( between(1, N, _), between(0, LM1, I), between(0, K1, Kk), J is I * K + Kk ), LocL),
    findall(Row, ( member(enc(_, _, _, _, Rows), Encs), nr_padded(Rows, LM, [], PR),
                   findall(F, ( member(R, PR), between(0, K1, Kk), ( nth0(Kk, R, _) -> F = 1.0 ; F = 0.0 ) ), Row) ), SVL),
    Wid := WL, Sid := SL, Shid := HL, Pid := PL, SeqE := SeqL, ValidE := [VL],
    SlotPos := SPL, SlotKind := SKL, SeqS := SeqSL, Local := LocL, SlotValid := SVL.

nr_padded(L, N, Pad, P) :- length(L, Len), Fill is N - Len, Fill >= 0, length(F, Fill), maplist(=(Pad), F), append(L, F, P).

%% nr_dec_batch(+Cfg, +Steps, +T, -DB): N sentences' decoder inputs, each
%% padded to T steps; Steps is s(Ins, Copies, Rems) a sentence, a copy the
%% token it came from or -1
nr_dec_batch(Cfg, Steps, T, db(Din, CopyPos, Dpos, Drem, SeqD, Pq, Pk)) :-
    nr_cfg(Cfg, lmax, LM), length(Steps, N), T1 is T - 1, None is N * LM,
    findall(X, ( member(s(Ins, _, _), Steps), nr_padded(Ins, T, 0, P), member(X, P) ), DinL),
    findall(X, ( nth0(Nn, Steps, s(_, Cs, _)), nr_padded(Cs, T, -1, P), member(C, P), ( C < 0 -> X = None ; X is Nn * LM + C ) ), CpL),
    findall(X, ( between(1, N, _), between(0, T1, X) ), PosL),
    findall(X, ( member(s(_, _, Rs), Steps), nr_padded(Rs, T, 0, P), member(X, P) ), RemL),
    findall(Nn, ( between(0, N, Nn), Nn < N, between(0, T1, _) ), SeqL),
    findall([F], ( member(X, PosL), F is float(X) ), PqL),
    findall(F, ( member(X, PosL), F is float(X) ), PkL),
    Din := DinL, CopyPos := CpL, Dpos := PosL, Drem := RemL, SeqD := SeqL, Pq := PqL, Pk := [PkL].

nr_free_batch(EB, DB) :-
    EB =.. [_, _|Ts1], DB =.. [_|Ts2], append(Ts1, Ts2, Ts), free_all(Ts).

%% ---- training ----------------------------------------------------------------------

neural_train(Name, Options) :-
    typology_load(english),
    nr_default_cfg(Cfg0), nr_options_cfg(Options, Cfg0, Cfg),
    nr_text_set(Cfg),
    ( memberchk(pairs_file(PF), Options) -> true ; nr_default_pairs(PF) ),
    neural_pairs(PF, Pairs), neural_split(Pairs, Train, Dev, _),
    nr_build_vocab(Train, V),
    V = vocab(WordsA, SufsA, _, TokList, _),
    assoc_to_keys(WordsA, WK), length(WK, NW0), NW is NW0 + 2,
    assoc_to_keys(SufsA, SK), length(SK, NS0), NS is NS0 + 2,
    length(TokList, NV),
    findall(E, ( member(P, Train), nr_example(V, Cfg, P, E) ), Exs),
    length(Exs, NEx),
    ( memberchk(batch(N), Options) -> true ; N = 32 ),
    ( memberchk(steps(Steps), Options) -> true ; Steps = 6000 ),
    ( memberchk(lr(LR), Options) -> true ; LR = 0.0008 ),
    ( memberchk(seed(Seed), Options) -> true ; Seed = 191 ),
    ( memberchk(eval(EvalK), Options) -> true ; EvalK = 1000 ),
    ( memberchk(verbose(true), Options) -> Verb = true ; Verb = false ),
    nr_batches(Exs, N, Batches), length(Batches, NB), Bt =.. [b|Batches],
    format("neural: ~d pairs, ~d to train on (~d batches of ~d), ~d words, ~d suffixes, ~d tokens~n",
           [NEx, NEx, NB, N, NW, NS, NV]),
    torch_seed(Seed),
    Sizes = sizes(NW, NS, NV),
    nr_new_params(Cfg, Sizes, Ps0), adam_init(Ps0, St0),
    nr_cfg(Cfg, lmax, LM), nr_k(K), C is NV + LM * K,
    EyeZ := cat([eye(C), zeros([1, C])], 0),
    Model0 = model(Cfg, none, V, Sizes),
    nr_fit(1, Steps, Ps0, St0, ctx(Model0, Bt, NB, EyeZ, C, LR, Verb, EvalK, Dev, Name), Ps),
    tensor_free(EyeZ),
    neural_save(Name, model(Cfg, Ps, V, Sizes)).

nr_options_cfg([], Cfg, Cfg).
nr_options_cfg([O|Os], Cfg0, Cfg) :-
    (   O = d(D) -> nr_set(d, D, Cfg0, Cfg1)
    ;   O = heads(H) -> nr_set(heads, H, Cfg0, Cfg1)
    ;   O = layers(E, Dc) -> nr_set(enc, E, Cfg0, Cx), nr_set(dec, Dc, Cx, Cfg1)
    ;   O = dropout(P) -> nr_set(drop, P, Cfg0, Cfg1)
    ;   O = lmax(L) -> nr_set(lmax, L, Cfg0, Cfg1)
    ;   O = tmax(T) -> nr_set(tmax, T, Cfg0, Cfg1)
    ;   O = text(K) -> nr_set(text, K, Cfg0, Cfg1)
    ;   Cfg1 = Cfg0
    ),
    nr_options_cfg(Os, Cfg1, Cfg).
nr_set(K, V, Cfg0, [K-V|Cfg1]) :- ( select(K-_, Cfg0, Cfg1) -> true ; Cfg1 = Cfg0 ).

%% batches of examples of like length, the last one short dropped
nr_batches(Exs, N, Batches) :-
    findall(L-E, ( member(E, Exs), E = ex(_, Ins, _, _, _), length(Ins, L) ), Keyed),
    msort(Keyed, Sorted), findall(E, member(_-E, Sorted), Ordered),
    nr_chunks(Ordered, N, Batches).
nr_chunks(Xs, N, [C|Cs]) :- length(C, N), append(C, R, Xs), !, nr_chunks(R, N, Cs).
nr_chunks(_, _, []).

nr_fit(Step, Steps, Ps, _, _, Ps) :- Step > Steps, !.
nr_fit(Step, Steps, Ps, St, Ctx, PsF) :-
    Ctx = ctx(Model0, Bt, NB, EyeZ, C, LR, Verb, EvalK, Dev, Name),
    Model0 = model(Cfg, _, _, sizes(_, _, NV)),
    I is ((Step * 7919) mod NB) + 1, arg(I, Bt, Exs),
    nr_train_batch(Cfg, Step, Exs, NV, C, EB, DB, TgL),
    Tg := TgL,
    nr_cfg_drop(Cfg, P), nb_setval('$nr_drop', P),
    exec(nr_forward(Cfg, Ps, EB, DB, Logits)),
    nb_setval('$nr_drop', 0.0),
    OH := index_rows(EyeZ, Tg),
    L := cross_entropy(Logits, OH),
    Gs := grad(L, Ps),
    nr_rate(Step, Steps, LR, LRt),
    adam_step(Ps, Gs, St, LRt, Ps2, St2),
    (   Verb == true, Step mod 50 =:= 0
    ->  Lv := item(L), format("   step ~d, loss ~4f~n", [Step, Lv]), flush_output
    ;   true
    ),
    free_all([Logits, OH, L, Tg]), nr_free_batch(EB, DB),
    (   Step mod EvalK =:= 0
    ->  nr_eval_dev(model(Cfg, Ps2, _, _), Model0, Dev, Step),
        nr_checkpoint(Name, Model0, Ps2)
    ;   true
    ),
    Step1 is Step + 1,
    nr_fit(Step1, Steps, Ps2, St2, Ctx, PsF).

%% the rate: up over the first 400 steps, then down to a tenth by the last
nr_rate(Step, Steps, LR, LRt) :-
    (   Step =< 400 -> LRt is LR * Step / 400
    ;   F is (Step - 400) / max(1, Steps - 400), LRt is LR * (1.0 - 0.9 * F)
    ).

nr_eval_dev(model(Cfg, Ps, _, _), model(_, _, V, Sizes), Dev, Step) :-
    length(Dev, ND), Take is min(ND, 256), length(Sub, Take), append(Sub, _, Dev),
    neural_evaluate(model(Cfg, Ps, V, Sizes), Sub, report(Ex, Dec, Nn)),
    format("   step ~d: dev exact ~4f, complete ~4f, of ~d~n", [Step, Ex, Dec, Nn]), flush_output.

nr_checkpoint(Name, model(Cfg, _, V, Sizes), Ps) :-
    atom_concat(Name, '_checkpoint', CN),
    neural_save(CN, model(Cfg, Ps, V, Sizes)).

%% a batch's encoder and decoder tensors, and its targets as class ids:
%% a token's own id, a slot V + J, and C (the zero row) where nothing is
%% to be learned. Of the training batches a word in twenty is unknown,
%% so the network learns to read a word it has no row for.
nr_train_batch(Cfg, Step, Exs, NV, C, EB, DB, TgL) :-
    findall(E, ( nth0(J, Exs, ex(E0, _, _, _, _)), nr_drop(Step, J, E0, E) ), Encs),
    nr_enc_batch(Cfg, Encs, EB),
    findall(L, ( member(ex(_, Ins, _, _, _), Exs), length(Ins, L) ), Ls), max_list(Ls, T),
    findall(s(Ins, Cs, Rs), member(ex(_, Ins, Cs, Rs, _), Exs), Steps),
    nr_dec_batch(Cfg, Steps, T, DB),
    findall(Id, ( member(ex(_, _, _, _, Tgs), Exs), nr_padded(Tgs, T, -1, P), member(X, P), nr_class_id(X, NV, C, Id) ), TgL).

nr_class_id(tok(I), _, _, I) :- !.
nr_class_id(slot(J), NV, _, I) :- !, I is NV + J.
nr_class_id(_, _, C, C).

nr_drop(Step, J, enc(Ts, Ws0, Ss, Hs, Rows), enc(Ts, Ws, Ss, Hs, Rows)) :-
    findall(W, ( nth0(I, Ws0, W0), H is (Step * 131 + J * 31 + I * 17) mod 20, ( H =:= 0 -> W = 1 ; W = W0 ) ), Ws).

%% ---- reading ----------------------------------------------------------------------

neural_ir(Model, S, IR) :-
    neural_ir_all(Model, [S], [R]), R \== none, IR = R.

neural_ir_all(_, [], []) :- !.
neural_ir_all(Model, Ss, IRs) :-
    nr_chunk(C), length(Ss, N), N > C, !,
    length(A, C), append(A, B, Ss),
    neural_ir_all(Model, A, IA), neural_ir_all(Model, B, IB), append(IA, IB, IRs).
neural_ir_all(Model, Ss, IRs) :-
    Model = model(Cfg, _, V, _),
    nr_text_set(Cfg),
    nr_cfg(Cfg, lmax, LM),
    findall(R, ( member(S, Ss), ( nr_encode_sentence(V, S, E), E = enc(Ts, _, _, _, _), length(Ts, NT), NT =< LM -> R = E ; R = none ) ), Encs0),
    findall(E, ( member(E, Encs0), E \== none ), Encs),
    (   Encs == []
    ->  findall(none, member(_, Ss), IRs)
    ;   nr_greedy(Model, Encs, Seqs),
        nr_merge(Encs0, Seqs, IRs)
    ).

nr_merge([], _, []).
nr_merge([none|Es], Seqs, [none|IRs]) :- !, nr_merge(Es, Seqs, IRs).
nr_merge([_|Es], [Seq|Seqs], [IR|IRs]) :-
    (   Seq == none -> IR = none
    ;   nr_text(code) -> ( catch(neural_linear(IR0, Seq), _, fail) -> nr_unvar(IR0, IR) ; IR = none )
    ;   neural_linear(IR, Seq) ),
    nr_merge(Es, Seqs, IRs).

%% THE SENTENCES ARE READ EIGHT AT A TIME: the decoder's attention is over
%% the whole batch, its masks [N*T, N*T], so a batch costs the square of
%% its sentences, and 64 at a time took ten minutes over 256 lines.
nr_chunk(C) :- ( catch(nb_getval('$nr_chunk', C0), _, fail), integer(C0) -> C = C0 ; C = 8 ).

%% the greedy decoder over N sentences: the encoder once, then a step at a
%% time, each step the decoder over every place so far; a sentence is done
%% when no argument place is open, and a sentence that would run past
%% TMAX is held to leaves for as many steps as places are open
nr_greedy(Model, Encs, Seqs) :-
    Model = model(Cfg, Ps, V, sizes(_, _, NV)),
    V = vocab(_, _, TokA, TokList, _),
    nr_cfg(Cfg, lmax, LM), nr_cfg(Cfg, tmax, TM), nr_k(K), C is NV + LM * K,
    nr_enc_batch(Cfg, Encs, EB),
    exec(nr_encode(Cfg, Ps, EB, Enc, Keys, SE)),
    nr_masks(TokList, C, Normal, Leaf),
    length(Encs, N),
    findall(st([1], [-1], [1], [], 1), member(_, Encs), St0),
    nr_greedy_steps(0, TM, Cfg, Ps, EB, Enc, Keys, SE, Normal, Leaf, TokA, TokList, NV, K, Encs, N, St0, StF),
    findall(Seq, ( member(st(_, _, _, Rev, Open), StF), ( Open =:= 0 -> reverse(Rev, Seq) ; Seq = none ) ), Seqs),
    free_all([Enc, Keys, SE, Normal, Leaf]),
    EB =.. [_, _|Ts], free_all(Ts).

nr_greedy_steps(T, TM, _, _, _, _, _, _, _, _, _, _, _, _, _, _, St, St) :-
    ( T >= TM ; \+ ( member(st(_, _, _, _, O), St), O > 0 ) ), !.
nr_greedy_steps(T, TM, Cfg, Ps, EB, Enc, Keys, SE, Normal, Leaf, TokA, TokList, NV, K, Encs, N, St, StF) :-
    T1 is T + 1,
    findall(s(Ins, Cs, Rs), ( member(st(Ins0, Cs0, Rs0, _, _), St), reverse(Ins0, Ins), reverse(Cs0, Cs), reverse(Rs0, Rs) ), Steps),
    nr_dec_batch(Cfg, Steps, T1, DB),
    exec(nr_decode_logits(Cfg, Ps, EB, Enc, Keys, SE, DB, Logits)),
    findall(R, ( between(0, N, Nn), Nn < N, R is Nn * T1 + T ), RowL),
    findall([F], ( member(st(_, _, _, _, O), St), ( O + T1 >= TM -> F = 1.0 ; F = 0.0 ) ), SelL),
    Rows := RowL, Sel := SelL,
    Got0 := list(argmax(index_rows(Logits, Rows) + Normal + Sel * (Leaf - Normal), 1)),
    free_all([Logits, Rows, Sel]), DB =.. [_|DTs], free_all(DTs),
    nr_advance(St, Got0, Encs, TokA, TokList, NV, K, St1),
    nr_greedy_steps(T1, TM, Cfg, Ps, EB, Enc, Keys, SE, Normal, Leaf, TokA, TokList, NV, K, Encs, N, St1, StF).

nr_advance([], [], [], _, _, _, _, []).
nr_advance([S|Ss], [G0|Gs], [E|Es], TokA, TokList, NV, K, [S1|Ss1]) :-
    S = st(Ins, Cs, Rs, Rev, Open),
    (   Open =:= 0
    ->  S1 = st([0|Ins], [-1|Cs], [0|Rs], Rev, 0)
    ;   G is round(G0),
        nr_class_token(G, E, TokList, NV, K, Tok, Copy),
        nr_input_id(Tok, TokA, In),
        nr_arity(Tok, A), Open1 is Open - 1 + A, R is min(Open1, 15),
        S1 = st([In|Ins], [Copy|Cs], [R|Rs], [Tok|Rev], Open1)
    ),
    nr_advance(Ss, Gs, Es, TokA, TokList, NV, K, Ss1).

nr_class_token(G, _, TokList, NV, _, Tok, -1) :- G < NV, !, nth0(G, TokList, Tok).
nr_class_token(G, enc(_, _, _, _, Rows), _, NV, K, a(A), I) :-
    J is G - NV, I is J // K, Kk is J mod K,
    nth0(I, Rows, Row), nth0(Kk, Row, slot(A, _)).

%% the two masks a row of logits is given: never the four specials, and,
%% where the steps are running out, no token with arguments
nr_masks(TokList, C, Normal, Leaf) :-
    length(TokList, NV), C1 is C - 1,
    findall(F, ( between(0, C1, I), ( I < 4 -> F = -1.0e9 ; F = 0.0 ) ), NL),
    findall(F, ( between(0, C1, I), ( I < 4 -> F = -1.0e9 ; I < NV, nth0(I, TokList, Tok), nr_arity(Tok, A), A > 0 -> F = -1.0e9 ; F = 0.0 ) ), LL),
    Normal := [NL], Leaf := [LL].

neural_evaluate(Model, Pairs, report(Exact, Complete, N)) :-
    findall(S, member(S-_, Pairs), Ss),
    neural_ir_all(Model, Ss, IRs),
    length(Pairs, N),
    findall(x, ( nth0(I, Pairs, _-G0), nr_unvar(G0, G), nth0(I, IRs, R), R \== none, R =@= G ), Xs), length(Xs, NX),
    findall(x, ( member(R, IRs), R \== none ), Cs), length(Cs, NC),
    ( N > 0 -> Exact is NX / N, Complete is NC / N ; Exact = 0, Complete = 0 ).

%% ---- the model, kept ----------------------------------------------------------------

neural_save(Name, model(Cfg, Ps, vocab(WordsA, SufsA, _, TokList, Freq), Sizes)) :-
    retractall('$te_param'(Name, _, _)), retractall('$te_chunk'(Name, _, _, _)),
    params_save(Name, Ps),
    retractall('$nr_vocab'(Name, _, _)),
    assertz('$nr_vocab'(Name, cfg, Cfg)),
    assertz('$nr_vocab'(Name, sizes, Sizes)),
    nr_save_list(Name, words, WordsA), nr_save_list(Name, sufs, SufsA),
    nr_save_chunks(Name, toks, TokList, 0),
    assoc_to_keys(Freq, FK), nr_save_chunks(Name, freq, FK, 0).

nr_save_list(Name, Key, Assoc) :-
    assoc_to_list(Assoc, P), findall(I-X, member(X-I, P), IP), msort(IP, S), findall(X, member(_-X, S), Xs),
    nr_save_chunks(Name, Key, Xs, 0).

nr_save_chunks(_, _, [], _) :- !.
nr_save_chunks(Name, Key, Xs, Seq) :-
    length(Xs, L), Take is min(L, 400), length(C, Take), append(C, R, Xs),
    KS =.. [Key, Seq], assertz('$nr_vocab'(Name, KS, C)),
    Seq1 is Seq + 1, nr_save_chunks(Name, Key, R, Seq1).

nr_load_list(Name, Key, Xs) :-
    findall(Seq-C, ( '$nr_vocab'(Name, KS, C), KS =.. [Key, Seq] ), P), msort(P, S),
    findall(X, ( member(_-C, S), member(X, C) ), Xs).

neural_load(Name, model(Cfg, Ps, vocab(WordsA, SufsA, TokA, TokList, Freq), Sizes)) :-
    (   '$nr_vocab'(Name, cfg, Cfg) -> true
    ;   throw(error(existence_error(neural, Name), neural_load/2))
    ),
    '$nr_vocab'(Name, sizes, Sizes),
    nr_text_set(Cfg),
    typology_load(english),
    nr_load_list(Name, words, Ws), nr_assoc_from(Ws, 2, WordsA),
    nr_load_list(Name, sufs, Ss), nr_assoc_from(Ss, 2, SufsA),
    nr_load_list(Name, toks, TokList), nr_assoc_from(TokList, 0, TokA),
    nr_load_list(Name, freq, FL), list_to_assoc_set(FL, Freq),
    params_load(Name, Ps).

neural_free(model(_, Ps, _, _)) :- free_all(Ps).

neural_export(Name, File) :-
    findall(R, nr_model_row(Name, R), Rows),
    (   Rows == [] -> throw(error(existence_error(neural, Name), neural_export/2)) ; true ),
    open(File, write, Out, [encoding(utf8)]),
    call_cleanup(forall(member(R, Rows), nr_write_row(Out, R)), close(Out)).

nr_model_row(Name, '$nr_vocab'(Name, K, V)) :- '$nr_vocab'(Name, K, V).
nr_model_row(Name, '$te_param'(Name, I, Shape)) :- '$te_param'(Name, I, Shape).
nr_model_row(Name, '$te_chunk'(Name, I, Seq, Chunk)) :- '$te_chunk'(Name, I, Seq, Chunk).

nr_write_row(Out, '$te_chunk'(Name, I, Seq, Chunk)) :- !,
    format(Out, "'$te_chunk'(~q,~w,~w,[", [Name, I, Seq]), nr_write_numbers(Out, Chunk), format(Out, "]).~n", []).
nr_write_row(Out, R) :- writeq(Out, R), write(Out, '.'), nl(Out).

nr_write_numbers(_, []).
nr_write_numbers(Out, [X]) :- !, format(Out, "~5f", [X]).
nr_write_numbers(Out, [X|Xs]) :- format(Out, "~5f,", [X]), nr_write_numbers(Out, Xs).

%% the model in this knowledge base under `neural', else the rows shipped
%% beside the library, neural.rows, consulted into the knowledge base
neural_pretrained(Model) :-
    (   catch(nb_getval('$nr_pretrained', M0), _, M0 = none), M0 \== none
    ->  Model = M0
    ;   (   catch(neural_load(neural, M1), error(existence_error(neural, _), _), fail)
        ->  true
        ;   nr_model_file(File),
            retractall('$nr_vocab'(neural, _, _)), retractall('$te_param'(neural, _, _)), retractall('$te_chunk'(neural, _, _, _)),
            consult(File), neural_load(neural, M1)
        ),
        nb_setval('$nr_pretrained', M1),
        Model = M1
    ),
    Model = model(Cfg, _, _, _), nr_text_set(Cfg).

%% the code model (since 1.216.0), as neural_pretrained/1 is the English one
neural_code_pretrained(Model) :-
    (   catch(nb_getval('$nr_code_pretrained', M0), _, M0 = none), M0 \== none
    ->  Model = M0
    ;   (   catch(neural_load(code, M1), error(existence_error(neural, _), _), fail)
        ->  true
        ;   nr_code_model_file(File),
            retractall('$nr_vocab'(code, _, _)), retractall('$te_param'(code, _, _)), retractall('$te_chunk'(code, _, _, _)),
            consult(File), neural_load(code, M1)
        ),
        nb_setval('$nr_code_pretrained', M1),
        Model = M1
    ),
    Model = model(Cfg, _, _, _), nr_text_set(Cfg).

nr_code_model_file(File) :-
    getenv('COCOLOG_CODE_MODEL', File), File \== '', exists_file(File), !.
nr_code_model_file(File) :-
    nr_library_dir(D), atom_concat(D, '/reasoning/code.rows', File), exists_file(File), !.
nr_code_model_file(_) :-
    throw(error(existence_error(neural, code_pretrained),
                context(neural_code_pretrained/1, 'no model named code here and no code.rows beside the library: tools/neural/train.pl -- pairs=corpus/cocolog/clauses.tsv text=code name=code out=code.rows writes it'))).

nr_model_file(File) :-
    getenv('COCOLOG_NEURAL_MODEL', File), File \== '', exists_file(File), !.
nr_model_file(File) :-
    nr_library_dir(D), atom_concat(D, '/reasoning/neural.rows', File), exists_file(File), !.
nr_model_file(_) :-
    throw(error(existence_error(neural, pretrained),
                context(neural_pretrained/1, 'no model named neural here and no neural.rows beside the library: tools/neural/train.pl writes it'))).

%% coding/endpoint/reasoning_core.pl -- the endpoint's reasoning reading.
%%
%%     endpoint_reason(+Text, -Obligations, -Contract, -Terms)
%%     endpoint_reason(+Language, +Text, -Obligations, -Contract, -Terms)
%%     endpoint_about(+Terms, -Concepts, -Topics)
%%     endpoint_ir(+Text, -IRs)
%%
%% Text is an atom or codes. Obligations come from the language's keyword
%% reader, Contract from coding/contract.pl's controlled English for C and
%% cocolog, and Terms from library(reasoning/reason)'s parser. A reader
%% that fails contributes an empty list; a request never fails because one
%% did.
%%
%% endpoint_about/3 is the reasoner's own answer to what the text is
%% ABOUT: reason_concepts/2 ranks what it mentions and reason_topics/2
%% groups what is said about each subject. At most six of each, the most
%% mentioned first; both empty when the text did not parse.
%%
%% endpoint_ir/2 is the TRANSLATOR's reading: library(reasoning/typology)'s
%% IR of each sentence, read by the English template (typology_read/3),
%% the intermediate representation every language of the typology is
%% written from (since 2.0.0; through 1.245.0 translate.pl's reason_ir/2).
%% A sentence the template does not read adds nothing, and a text none of
%% whose sentences reads gives the empty list.

:- use_module('coding/obligations.pl').
:- use_module('coding/contract.pl').
:- use_module('coding/python/obligations.pl').
:- use_module(library(reasoning/reason)).
:- use_module(library(reasoning/typology)).
:- use_module('coding/endpoint/ir_repair.pl').

endpoint_reason(Text, Obs, CObs, Terms) :-
    endpoint_reason(c, Text, Obs, CObs, Terms).

endpoint_reason(Language, Text, Obs, CObs, Terms) :-
    endpoint_obligations(Language, Text, Obs),
    endpoint_contract(Language, Text, CObs),
    (   catch(reason_grammar(reason_text(Text, Terms0)), _, fail)
    ->  true
    ;   Terms0 = []
    ),
    (   length(Terms0, N), N > 20
    ->  length(Terms, 20)
    ;   Terms = Terms0
    ).

endpoint_obligations(c, Text, Obs) :-
    (   catch(codegen_obligations(Text, Obs0), _, fail)
    ->  Obs = Obs0
    ;   Obs = []
    ).
endpoint_obligations(cocolog, Text, Obs) :-
    endpoint_obligations(c, Text, Obs).
endpoint_obligations(python, Text, Obs) :-
    (   catch(codegen_python_obligations(Text, Obs0), _, fail)
    ->  true
    ;   Obs0 = []
    ),
    (   catch(codegen_python_sanity_checks(Sanity), _, fail)
    ->  true
    ;   Sanity = []
    ),
    append(Obs0, Sanity, Obs).

endpoint_contract(c, Text, CObs) :-
    (   catch(codegen_contract_obligations(Text, CObs0), _, fail)
    ->  CObs = CObs0
    ;   CObs = []
    ).
endpoint_contract(cocolog, Text, CObs) :-
    endpoint_contract(c, Text, CObs).
endpoint_contract(python, _, []).

%% The reasoner's concepts and topics, six at most of each: what the
%% request is about, for the note the endpoint adds to the guide.
endpoint_about(Terms, Concepts, Topics) :-
    (   catch(reason_concepts(Terms, Concepts0), _, fail)
    ->  ep_cap_six(Concepts0, Concepts)
    ;   Concepts = []
    ),
    (   catch(reason_topics(Terms, Topics0), _, fail)
    ->  ep_cap_six(Topics0, Topics)
    ;   Topics = []
    ).

ep_cap_six(List, Capped) :-
    (   length(List, N),
        N > 6
    ->  length(Capped, 6),
        append(Capped, _, List)
    ;   Capped = List
    ).

%% The template's IR of the text's sentences that read, at most three. A
%% sentence it cannot read -- a word no table has, or a shape the grammar
%% does not read -- is passed by; no sentence read is no IR note.
endpoint_ir(Text, IRs) :-
    ep_english_template,
    (   catch(typology_sentences(Text, Ss), _, fail)
    ->  true
    ;   Ss = []
    ),
    findall(IR, ( member(S, Ss), ep_ir_try(S, [IR]) ), IRs0),
    (   length(IRs0, N),
        N > 3
    ->  length(IRs, 3),
        append(IRs, _, IRs0)
    ;   IRs = IRs0
    ).

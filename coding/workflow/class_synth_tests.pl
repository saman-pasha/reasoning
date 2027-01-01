%% coding/workflow/class_synth_tests.pl -- the self-test of the class synthesis.
%%
%%     cocolog -s coding/workflow/class_synth_tests.pl      from this repository's root
%%
%% The checks stand in test/bugyguard/class_synth.pl, beside those of the
%% class kernel and the class libraries; this file runs them, and the exit
%% status is that file's. It writes under one temporary directory, which goes
%% at the end.

:- use_module('test/bugyguard/class_synth.pl').

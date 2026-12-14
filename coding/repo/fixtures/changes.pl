%% coding/repo/fixtures/changes.pl -- STAGE 2'S ACCEPTANCE SET
%% (REPOSITORY-PLAN.md): Cocolog commits whose change is known, each
%% written by hand from its message as the change the model is asked to
%% predict the files of. test/repo.pl scores each (repo_score/4).
%%
%%     known_change(Commit, Change)

%% the two tasks of the branch reasoning-coding-test, from NOTDONE.md
known_change('1c4418c', change(module(thread), [(thread_initialization)/1], [from(notdone)])).
known_change(db360be, change(module(thread), [thread_create/3], [from(notdone)])).
%% master: notes, a tutorial, engine changes, new libraries
known_change(b323c42, change(notes(['README.md']), [])).
known_change('8e5c335', change(notes(['NOTDONE.md']), [])).
known_change('27656e0', change(notes(['NOTDONE.md']), [])).
known_change('180921e', change(notes(['NOTDONE.md']), [])).
known_change('3c30c7e', change(notes(['NOTDONE.md']), [])).
known_change('8917d68', change(tutorial('tutorials/library/18-thread.pl'), [])).
known_change('7964e96', change(engine, [retractall/1])).
known_change('5068578', change(engine, [retractall/1])).
known_change('7bb297b', change(engine, [predicate_property/2])).
known_change('2c1dd60', change(engine, [nb_setarg/3, nb_getval/2])).
known_change('099c630', change(engine, [read_term/2])).
known_change('4212193', change(engine, [stamp_date_time/3, date_time_stamp/2, format_time/3])).
known_change('87c6ce5', change(engine, [predsort/3, locale_sort/2])).
known_change('83a6d02', change(engine, [aggregate_all/3])).
known_change('82f245c', change(engine, [call_with_depth_limit/3])).
known_change('633f590', change(engine, [b_getval/2])).
known_change(bd339cc, change(engine, [setarg/3, nb_setarg/3, b_setval/2])).
known_change(f59a346, change(engine, [call/2])).
known_change('6f7d168', change(library(distribute), [])).
known_change('8cb5e6d', change(library(replicate), [])).

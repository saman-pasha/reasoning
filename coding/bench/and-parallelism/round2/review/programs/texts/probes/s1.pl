%% Q's STATUS.md: "`atom_string(abc, S), async_run((go(true(S), F), await(F, R)))' answered `true([97,98,99])' on 3.92.4"
main :-
    catch(( atom_string(abc, S), async_run((go(true(S), F), await(F, R))), print(answered(R)), nl ), E, ( print(raised(E)), nl )),
    catch(( atom_string(abc, S2), async_run((go(true(S2), F2), await(F2, R2)), (_, await(_, R3))), print(answered(R2, R3)), nl ), E2, ( print(raised(E2)), nl )).

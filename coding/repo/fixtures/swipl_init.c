/* An excerpt of SWI-Prolog 9.0.4 (src/pl-init.c), BSD-2-Clause, Copyright
   (c) the SWI-Prolog authors: PL_initialise(), swipl's start-up, which
   runs before any goal, cut to its lines 1168-1173, where the main thread
   takes its alias; the lines before and after are left out, and a
   return stands for its end. The kept lines are as swipl has them. coding/repo/swipl_ir.pl reads it
   (swipl_startup_entries/3) for what swipl's start-up puts in its
   tables. Read with O_PLMT defined. */

int
PL_initialise(int argc, char **argv)
{ if ( !setupProlog() )
    return FALSE;
#ifdef O_PLMT
  aliasThread(PL_thread_self(), ATOM_thread, ATOM_main);
  enableThreads(!GD->options.nothreads);
#endif

  return TRUE;
}

/* coding/repo/fixtures/cvt_get.c -- swipl's own PL_get_text() with any
   flags (2.81.0): cvt_get(+Term, +Flags, -String) reads Term with Flags
   through PL_get_nchars(), the API's door to PL_get_text(), and gives the
   text as a string; it fails where the call does and raises what it
   raises. test/repo.pl builds it with swipl-ld and holds the reasoning's
   helpers of each set of flags to it. CVT_VARNOFAIL is not asked here:
   PL_get_nchars() reads no text where PL_get_text() returns 2. */

#include <SWI-Prolog.h>

static foreign_t
cvt_get(term_t t, term_t fl, term_t out)
{ int flags;
  char *s;
  size_t len;

  if ( !PL_get_integer(fl, &flags) )
    return FALSE;
  if ( !PL_get_nchars(t, &len, &s, (unsigned)flags|REP_UTF8|BUF_STACK) )
    return FALSE;
  return PL_unify_chars(out, PL_STRING|REP_UTF8, len, s);
}

install_t
install_cvt_get(void)
{ PL_register_foreign("cvt_get", 3, cvt_get, 0);
}

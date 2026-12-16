/* Excerpts of SWI-Prolog 9.0.4 (src/os/pl-ctype.c), BSD-2-Clause, Copyright (c)
   the SWI-Prolog authors: normalize_space/2 and the helpers of its file it
   calls, which test/repo.pl reads for the general acceptance (its lines
   684-757, as they stand). */

static void
skip_separators(PL_chars_t *t, size_t *i)
{ for(;;)
  { size_t at = *i;
    int c  = get_chr_from_text(t, &at);

    if ( c == -1 )
      return;

    if ( unicode_separator(c) )
      *i=at;
    else
      return;
  }
}


static int
copy_non_separators(IOSTREAM *out, PL_chars_t *t, size_t *i)
{ for(;;)
  { size_t at = *i;
    int c  = get_chr_from_text(t, &at);

    if ( c == -1 )
      return TRUE;

    if ( !unicode_separator(c) )
    { *i=at;
      if ( Sputcode(c, out) < 0 )
	return FALSE;
    } else
      return TRUE;
  }
}


static int
write_normalize_space(IOSTREAM *out, term_t in)
{ GET_LD
  PL_chars_t tin;
  size_t i = 0, end;

  if ( !PL_get_text(in, &tin, CVT_ATOMIC|CVT_EXCEPTION) )
    return FALSE;

  end = tin.length;
  skip_separators(&tin, &i);
  while( i<end )
  { copy_non_separators(out, &tin, &i);
    skip_separators(&tin, &i);
    if ( i < end )
    { if (  Sputcode(' ', out) < 0 )
	return FALSE;
    }
  }

  return TRUE;
}


static
PRED_IMPL("normalize_space", 2, normalize_space, 0)
{ redir_context ctx;
  word rc;

  if ( (rc = setupOutputRedirect(A1, &ctx, FALSE)) )
  { if ( (rc = write_normalize_space(ctx.stream, A2)) )
      rc = closeOutputRedirect(&ctx);
    else
      discardOutputRedirect(&ctx);
  }

  return rc;
}

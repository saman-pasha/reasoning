"""Running statistics over a list of integers."""


def running_max(xs):
    """Return a list whose i-th element is max(xs[0..i]).

    BUG: the running best starts at 0, so lists whose early elements are
    negative get 0 instead of their real running maximum.
    """
    if not xs:
        return []
    best = 0
    out = []
    for x in xs:
        if x > best:
            best = x
        out.append(best)
    return out

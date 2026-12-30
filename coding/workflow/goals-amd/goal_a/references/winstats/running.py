"""Running statistics over a list of integers."""


def running_max(xs):
    """Return a list whose i-th element is max(xs[0..i])."""
    if not xs:
        return []
    best = xs[0]
    out = []
    for x in xs:
        if x > best:
            best = x
        out.append(best)
    return out

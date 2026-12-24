#!/bin/sh
# coding/endpoint/closed.sh -- a command without the descriptors that it would inherit (2.106.0).
#
#   closed.sh COMMAND ARG...
#
# A process that the endpoint starts inherits its sockets. Held open, the agent's connection has no end, and the port is
# taken when the endpoint starts again. So what runs for longer than a moment is started here (keepalive.pl, claims.pl):
# all but the standard three are closed first, by bash. sh may know descriptors of one digit alone, and closes these
# where there is no bash.
unset BASH_ENV
if command -v bash >/dev/null 2>&1; then
  exec bash -c 'set +f; for d in /dev/fd/*; do d=${d##*/}; case $d in [012]|*[!0-9]*) ;; *) eval "exec $d>&-" ;; esac; done
                exec "$@"' closed "$@"
fi
exec 3>&- 4>&- 5>&- 6>&- 7>&- 8>&- 9>&-
exec "$@"

# cache/ -- the API's replies, kept

Since reasoning 1.182.0 every reply a model API gives this library is kept
here, so the same request is never paid for twice. Live mode
(`live.pl`) and the coding endpoint's IR check
(`coding/endpoint/ir_repair.pl`) ask this directory before each call
(`reason_api_cache_file/3` in `reason.pl`).

* A file is `XX/HASH.json`. HASH is the SHA-256 of the call's URL, a
  newline and the request's body, the JSON text sent. XX is the first two
  characters of HASH. The API key is a header, and is not in the hash or in
  the file.
* The file holds the reply as the API gave it. Only a reply of status 2xx
  is kept.
* A request is the same when its URL, its model, its prompt, its limits
  and, in a conversation, every turn before it are the same. Then the reply
  comes from the file, with no call and no tokens.
* `REASON_API_CACHE=DIR` keeps the replies in DIR. `REASON_API_CACHE=off`
  keeps none and reads none.
* It needs cocolog's `library(sha)` (`make modules`, with ZiguratIP
  built). Without it every request is a call.

A file with a `rebuilt` field was not written by the call itself:
`tools/logic/live.pl -- cache=LOG,...` (since 1.183.0) made it from a run's
log. The log keeps each turn's last message and the reply's content
blocks, so the request is rebuilt byte for byte where the run had this
code's system text and tools, and the file holds the content blocks
alone (no usage, no id). The 4 512 tool turns of 1.181.0's run are such
files.

Commit the files: they are what the API was paid for, and the next
machine's run reads them.

# Not done

The tasks that are open, newest first. Each entry says where it came from.
When a release does one, it goes to that release's entry in STATUS.md and
out of this file; when a release finds a new one, it comes here.

- **A task that names no function** (2.24.15, the run on a real
  repository in coding/endpoint/README.md). Method B derives nothing for
  it, and the endpoint passes each of the agent's turns to the backend
  model: in that run 137 calls, and the reasoning added no check. The
  agent's one fault there was a wrong reading of a source it had quoted
  (swipl's `( call(Goal) -> fail ; fail )` as a loop over all the
  answers), and its own test held the wrong reading. What the reasoning
  can add to such a task is not decided.

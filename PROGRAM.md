# Bugyguard program plan

**Tool name: bugyguard.** Bugyguard is the reasoning-owned coding tool built
in this repository: it receives a prompt or task charter, asks a model only
for facts/knowledge, constructs the program or patch through reasoning and
compiler rules, checks proof obligations and reference execution, and reports
evidence statuses. It is not the OpenCode agent, not a generic chat-forwarding
endpoint, and not the M benchmark harness; those remain separate.

### Integrated plan: Reasoning + PMBOK for Goals A and B

I would manage this as one engineering program with two distinct outcomes, rather than two unrelated projects.

The central idea is to combine:

* Reasoning's problem-solving workflow: acquire knowledge, formalize it, derive solutions, execute, verify, learn from counterexamples, and repair.

* PMBOK's project-management discipline: define scope, decompose work, manage dependencies and risks, establish acceptance criteria, control changes, measure progress, and formally close deliverables.

The distinction between the goals is important:

| Goal                           | Intended outcome                                                               | What success means                                                                                                                                                                                               |
| ------------------------------ | ------------------------------------------------------------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| A — Improve coding agents      | Make existing coding agents more efficient and reliable.                       | Agents use fewer resources, understand repositories better, produce better implementations, and catch more defects.                                                                                              |
| B — Make Reasoning an engineer | Make Reasoning independently capable of completing software-engineering tasks. | Reasoning selects a NOTDONE task, acquires verified facts, constructs the implementation, modifies the repository, tests it, repairs failures, and completes the task without an LLM writing the implementation. |

Goal A improves the human/LLM coding process. Goal B develops a different capability: an engineering system that can do the work itself.

These goals can share infrastructure, experiments, and evidence, but they must have separate acceptance criteria. A successful endpoint-assisted task does not prove Goal B.

### 1\. Management structure: one program, two workstreams

I recommend a hybrid approach based on the PMBOK Eighth Edition: retain its value focus, governance, performance domains, and project-control discipline, while using iterative engineering cycles for implementation. The Eighth Edition emphasizes value delivery, quality, accountability, and seven performance domains: governance, scope, schedule, finance, stakeholders, resources, and risk. Project Management Institute +1

### Program: Reasoning Engineering Capability

Shared foundation

Repository understanding · knowledge acquisition · task decomposition · formal specifications · IR · verification · durable state · evidence and metrics

Workstream A

Coding-agent effectiveness

* Repository-aware endpoint

* Better task planning

* Better tool orchestration

* Independent review

* Cost and defect reduction

Deliverable: a measurably better coding-agent workflow.

Workstream B

Reasoning as an engineer

* Acquire verified facts

* Derive implementations

* Generate patches

* Execute tests

* Diagnose and repair

Deliverable: autonomous completion of repository tasks without LLM-written implementation.

Shared outcome

A durable engineering system that accumulates verified knowledge, reusable implementation methods, tests, and repair experience.

The most important management decision: A and B must never share a success metric that hides which system did the work. For example, an endpoint task where an LLM writes the patch counts toward A, not B.

### 2\. The common engineering lifecycle

This is where the Reasoning workflow and PMBOK fit together. PMBOK controls the project; Reasoning controls the technical problem-solving process.

```mermaid

flowchart TD
    G["Program goals and value"] --> S["Select and authorize task"]
    S --> D["Discover repository and dependencies"]
    D --> R["Define scope, specification and acceptance criteria"]
    R --> K["Acquire knowledge and evidence"]
    K --> F["Formalize concepts, invariants and constraints"]
    F --> P["Plan implementation and proof obligations"]
    P --> I["Derive implementation and generate patch"]
    I --> X["Build, execute and test"]
    X --> V{"Acceptance criteria satisfied?"}
    V -->|No| C["Diagnose counterexample or failure"]
    C --> B["Create repair branch / revise hypothesis"]
    B --> F
    V -->|Yes| Q["Independent verification and review"]
    Q --> A{"Approved?"}
    A -->|No| C
    A -->|Yes| L["Preserve verified knowledge and artifacts"]
    L --> CL["Close task and update metrics"]
```

Each stage should create an explicit artifact. That prevents Reasoning from confusing a plausible explanation with verified engineering knowledge.

| Stage     | Reasoning output                       | PMBOK control              |
| --------- | -------------------------------------- | -------------------------- |
| Select    | Candidate task and repository context  | Scope and governance       |
| Discover  | Dependency and impact map              | Requirements and planning  |
| Specify   | Behavior, invariants, acceptance tests | Scope baseline             |
| Acquire   | Sourced, tested facts                  | Resource and risk planning |
| Formalize | Logical model and proof obligations    | Quality planning           |
| Plan      | WBS and implementation sequence        | Schedule baseline          |
| Construct | IR and source patch                    | Execution                  |
| Verify    | Test results, oracle comparisons       | Quality assurance          |
| Repair    | Counterexamples and corrected branches | Change control             |
| Close     | Accepted patch and reusable knowledge  | Formal closure             |

A critical rule: facts should have evidence and a status. Bugyguard now uses
explicit provenance levels:

* `proposed`: suggested by a model or discovered by inference.

* `consistent`: generated IR agrees with the model-supplied examples (not
  independent verification).

* `target_equivalent`: compiled target agrees with the IR/reference outcomes.

* `externally_verified`: a configured external test suite passed (missing
  tests are `not_configured`, tests that were given and did not run are
  `skipped`, and neither is treated as passing). It says that the command
  passed. The semantic reviewer asks whether the command also passes without the
  change, and only a command that does not is an independent oracle.

* `adversarially_reviewed`: the separate semantic reviewer ran new probes and
  external tests passed that fail without the change, finding no unresolved
  defect.

* `rejected`: contradicted by a check or test.

Reasoning must not silently promote model-supplied facts to independently
verified knowledge, and closure review checks claims, not semantics.

### 3\. Work breakdown structure

I would establish the following WBS as the program's initial scope baseline.

The numbers are work-package identifiers, not a claim that every task must be completed sequentially.

| WBS  | Work package                       | Primary goal | Deliverable                                                    |
| ---- | ---------------------------------- | ------------ | -------------------------------------------------------------- |
| 1.0  | Program governance and measurement | A + B        | Goals, metrics, task selection and release gates               |
| 2.0  | Repository intelligence            | A + B        | Repository model, dependency graph, NOTDONE understanding      |
| 3.0  | Task specification                 | A + B        | Machine-readable task charter and acceptance criteria          |
| 4.0  | Knowledge acquisition              | B            | Evidence-backed facts and reference behavior                   |
| 5.0  | Formal reasoning                   | B            | Invariants, constraints, transformations and proof obligations |
| 6.0  | Implementation derivation          | B            | Implementation plan and generated patch                        |
| 7.0  | Verification and repair            | A + B        | Test, oracle, fault diagnosis and repair system                |
| 8.0  | Endpoint and agent optimization    | A            | Better agent workflow and benchmark results                    |
| 9.0  | Autonomous engineering loop        | B            | End-to-end task completion by Reasoning                        |
| 10.0 | Knowledge accumulation             | A + B        | Reusable verified engineering knowledge                        |

The WBS should be decomposed further into small, independently verifiable work packages. A task should not be considered complete merely because its source file changed.

### 4\. Workstream A — Improve coding agents

Objective: Improve the quality and efficiency of model-assisted coding, especially in repository-level tasks.

Your AND-parallelism benchmark already gives us an important starting point. In the second round, blind review found one serious fault for E2 (endpoint + model), compared with six for M2 (model-only). The ordinary acceptance suite had shown 49/51 versus 50/51, so the deeper review exposed a difference that the normal tests almost completely concealed.

That suggests a key principle for Goal A:

Do not optimize coding agents only for whether they pass the tests they were given. Optimize for how many serious defects they leave undiscovered.

### A work packages

| Package | Work                         | Acceptance evidence                                                           |
| ------- | ---------------------------- | ----------------------------------------------------------------------------- |
| A1      | Establish benchmark baseline | Same model, effort, task, and budget conditions                               |
| A2      | Improve repository discovery | Correct identification of affected files, tests, dependencies and conventions |
| A3      | Improve task decomposition   | Small, independently verifiable implementation units                          |
| A4      | Improve agent execution      | Fewer unnecessary model calls and tool operations                             |
| A5      | Improve verification         | Independent reviewers, generated probes, regression and load tests            |
| A6      | Improve repair               | Findings become reproducible failures and corrected patches                   |
| A7      | Repeat benchmark             | Improvements reproduced across tasks and runs                                 |

### Goal A metrics

Measure these independently:

* Serious defects per completed task.

* Serious + medium defects per task.

* Defects discovered by ordinary tests versus blind review.

* Percentage of findings reproduced and fixed.

* Regression rate after repair.

* Model calls, tokens, cost and elapsed time.

* Percentage of tasks completed without human intervention.

Keep the endpoint and model-only comparison fair: same model, same effort, equivalent task specifications, and repeated runs. Use blind review with executable reproductions wherever possible.

A is achieved when the endpoint repeatedly improves the quality-to-cost ratio of coding agents across a representative task set, not just one successful implementation.

### 5\. Workstream B — Make Reasoning an engineer

This is the more ambitious goal. It needs a stricter definition of autonomy.

The LLM may answer questions about concepts, APIs, algorithms, and reference behavior. It must not write the implementation that Reasoning claims to have derived.

### B work packages

| Package | Work                     | Required output                                                             |
| ------- | ------------------------ | --------------------------------------------------------------------------- |
| B1      | Task selection           | One bounded NOTDONE task with known acceptance criteria                     |
| B2      | Repository understanding | Files, definitions, dependencies, tests, version constraints                |
| B3      | Specification            | Preconditions, postconditions, invariants, failure behavior                 |
| B4      | Knowledge acquisition    | Verified facts from documentation, reference implementation and experiments |
| B5      | Formalization            | Logical representation of facts and required behavior                       |
| B6      | Derivation               | Candidate algorithm or transformation derived from facts                    |
| B7      | Code construction        | Reasoning-generated IR and compiler-generated patch                         |
| B8      | Verification             | Build, tests, oracle comparison and independent review                      |
| B9      | Fault diagnosis          | Minimal counterexample and identified violated obligation                   |
| B10     | Repair                   | New branch, revised derivation and regression tests                         |
| B11     | Closure                  | Accepted patch, documentation, commit and reusable knowledge                |

### The most important B capability: invariant-based engineering

The B-Tree example is an excellent model of the capability you need to build.

Reasoning should not simply ask an LLM to describe a B-Tree and then attempt to write one. It should acquire and represent:

* Valid tree-state constraints.

* Key ordering and child-range constraints.

* Node occupancy constraints.

* Equal leaf-depth constraints.

* Insertion transformations.

* Deletion transformations.

* Root split and root contraction behavior.

* The proof obligations associated with every transformation.

For each transformation, Reasoning should ask:

* What was true before?

* What changes?

* What must remain true?

* What new condition must become true?

* How can a counterexample disprove the transformation?

For example, a split operation should have a formal obligation that the resulting nodes and promoted key preserve key ordering, occupancy, and subtree relationships.

This changes the engineering problem from:

> Ask a model to write a B-Tree.

To:

> Construct transformations that preserve the properties of every valid B-Tree state.

That is a much stronger target for Goal B.

### B autonomy rules

I would establish these rules from the beginning:

* LLMs can supply knowledge, explanations, examples, and candidate facts.

* Reasoning must validate facts against independent evidence.

* Reasoning must derive its own implementation plan.

* The IR and compiler backend must produce the source implementation.

* A model must not silently supply missing implementation code during a repair.

* Every repair must create a regression test or strengthen an existing proof obligation.

* Human intervention must be recorded as an intervention, not counted as autonomous success.

This gives you a clean way to distinguish genuine reasoning capability from LLM-assisted coding.

### 6\. Execution roadmap: 12-week initial program

I recommend a 12-week initial execution cycle. This is a proposed planning horizon, not a prediction that both goals will be fully achieved in 12 weeks. The purpose is to deliver measurable milestones and discover which capabilities are still missing.

### 12-week roadmap

* Weeks 1–2: Initiate and establish baselines

    * Define the Goal A and Goal B acceptance criteria.

    * Inspect current Reasoning, Cocolog and Cicilang capabilities.

    * Select representative benchmark tasks.

    * Record current endpoint/model-only results.

    * Select one small Cocolog NOTDONE task for the first Goal B pilot.

    Milestone 1 — Approved project baseline

* Weeks 3–4: Build the common project foundation

    * Improve repository discovery and impact analysis.

    * Make task specifications machine-readable.

    * Introduce explicit task charters, WBS, dependencies and acceptance tests.

    * Add evidence provenance and fact status.

    * Connect durable Reasoning state to task progress and recovery.

    Milestone 2 — Reusable engineering workflow

* Weeks 5–6: Strengthen knowledge and formal reasoning

    * Acquire reference facts from documentation and executable oracles.

    * Formalize preconditions, postconditions and invariants.

    * Represent implementation transformations.

    * Attach proof obligations to transformations.

    * Preserve counterexamples and failed hypotheses.

    Milestone 3 — Reasoning can specify and derive a bounded solution

* Weeks 7–8: Complete the first autonomous implementation

    * Derive an implementation without model-written code.

    * Generate IR and source through the compiler backend.

    * Build and execute the patch.

    * Compare behavior with the reference.

    * Diagnose and repair failures through Reasoning branches.

    Milestone 4 — First Goal B candidate completion

* Weeks 9–10: Improve verification and agent quality

    * Run independent blind review.

    * Generate additional tests and counterexamples.

    * Compare endpoint and model-only workflows.

    * Improve regression detection and repair.

    * Track resource use and defect severity.

    Milestone 5 — Quality evidence for Goal A and B

* Weeks 11–12: Replicate and evaluate

    * Run additional Goal A benchmark tasks.

    * Attempt another Goal B task of comparable or slightly greater complexity.

    * Test recovery after interruption.

    * Check that no LLM-written implementation entered the Goal B workflow.

    * Review risks, metrics and unfinished work.

    * Decide whether to expand to Cicilang.

    Milestone 6 — Program review and next release decision

### Why start with Cocolog?

I would use Cocolog for the first autonomous engineering pilot because it is a more natural environment for Reasoning's logic-based implementation approach. It also lets you test the repository-level workflow before adding the complexity of Cicilang's compiler, type system, ownership rules and LLVM lowering.

After Reasoning can complete a bounded Cocolog task, introduce progressively harder tasks:

* A small isolated function or predicate.

* A task involving multiple predicates and shared state.

* A task involving resource management or concurrency.

* A task requiring changes across multiple files.

* A compiler-related Cicilang task.

The B-Tree experiment should be a separate formal-reasoning benchmark. It tests whether Reasoning can derive and preserve nontrivial invariants, while repository tasks test whether it can engineer within a real codebase.

### 7\. PMBOK controls: how to keep the program on track

The seven performance domains can be translated into concrete controls for this program.

| PMBOK domain | Application to Reasoning                                                                                   |
| ------------ | ---------------------------------------------------------------------------------------------------------- |
| Governance   | Define who or what can approve a task, patch, release and knowledge promotion.                             |
| Scope        | Every task has a bounded specification and explicit exclusions.                                            |
| Schedule     | Work packages have dependencies, milestones and completion criteria.                                       |
| Finance      | Track model cost, compute, testing and human review effort.                                                |
| Stakeholders | Define the responsibilities of the developer, Reasoning, LLMs, reviewers and maintainers.                  |
| Resources    | Track available models, tools, reference implementations, test infrastructure and compute.                 |
| Risk         | Track semantic errors, false facts, incomplete tests, regressions, resource exhaustion and agent failures. |

### The task charter

Every NOTDONE item should be converted into a task charter before implementation.

A task charter should contain:

```text
Task ID:
Repository:
Repository revision:
Objective:
Business/engineering value:

Scope:
  Included:
  Excluded:

Current behavior:
Expected behavior:

Dependencies:
Affected files:
Relevant definitions:

Preconditions:
Postconditions:
Invariants:

Acceptance criteria:
Regression criteria:
Reference oracle:

Knowledge requirements:
Implementation strategy:
Proof obligations:

Risks:
Resource budget:
Estimated effort:

Completion requirements:
  Build:
  Tests:
  Independent review:
  Documentation:
  Commit:
```

This is the bridge between project management and technical reasoning.

### Change control

A major danger is that Reasoning discovers a larger problem while implementing a small task.

PMBOK-style change control should prevent uncontrolled expansion:

* A new requirement becomes a proposed change.

* Reasoning records its impact on scope, dependencies, schedule and risk.

* The current task is either completed within its original scope or formally re-baselined.

* New work becomes a separate task or work package.

Do not let the system silently turn one NOTDONE item into a large refactoring project.

### 8\. The verification strategy

This is probably the most important part of the entire program.

Your recent blind-review results show why ordinary acceptance tests are insufficient. E2 and M2 were close on the original acceptance suite, but the blind review exposed a substantially larger number of serious problems in M2.

I would establish three verification layers.

Layer 1 — Specification verification

Does the implementation satisfy the intended behavior?

* Preconditions and postconditions.

* Invariants.

* API contracts.

* Error and concurrency semantics.

Layer 2 — Executable verification

Does the implementation actually behave correctly?

* Unit and integration tests.

* Reference-oracle comparisons.

* Randomized and property-based tests.

* Sanitizers and resource limits.

* Failure injection and recovery.

Layer 3 — Independent adversarial verification

Can an independent reviewer discover a problem that the implementation process missed?

* Blind review.

* Generated counterexamples.

* Boundary and load testing.

* Mutation testing.

* Regression testing of previous findings.

For Goal B, these layers must be independent enough that Reasoning cannot simply validate its own assumptions.

A particularly useful mechanism would be a counterexample repository. Every confirmed defect should become a permanent test case with:

* The original task and repository revision.

* The input or execution sequence that exposed it.

* The violated invariant or acceptance criterion.

* The minimal reproduction.

* The repair.

* The regression test.

* The knowledge learned.

This is how the system accumulates engineering experience instead of repeatedly making the same mistakes.

### 9\. Risk register

These are the initial program risks I would track.

| Risk                                                      | Impact                    | Response                                             |
| --------------------------------------------------------- | ------------------------- | ---------------------------------------------------- |
| LLM supplies incorrect facts                              | Incorrect derivation      | Independent oracle and evidence provenance           |
| Reasoning confuses plausible IR with correct IR           | Invalid implementation    | Formal constraints and executable checks             |
| Compiler backend cannot express a required transformation | Blocks Goal B             | Expand IR/backend capabilities in bounded increments |
| Tests miss semantic defects                               | False acceptance          | Blind review and generated counterexamples           |
| Repair fixes one test but breaks another                  | Regressions               | Full regression suite and branch comparison          |
| Task scope expands during execution                       | Schedule instability      | Task charter and formal change control               |
| Endpoint success is counted as autonomous success         | Invalid Goal B claim      | Separate execution logs and acceptance gates         |
| Reasoning depends on an LLM during implementation         | Autonomy not demonstrated | Freeze acquired knowledge before construction        |
| Repository changes invalidate acquired knowledge          | Incorrect implementation  | Pin repository revision and revalidate assumptions   |

One additional risk deserves special attention: verification itself can be wrong. A test suite that encodes the same mistaken assumption as the implementation does not provide independent evidence. That is why reference implementations, external specifications and adversarial tests matter.

### 10\. Program scorecard and acceptance gates

I would maintain one scorecard with separate Goal A and Goal B results.

| Metric                    | Goal A                                              | Goal B                                                 |
| ------------------------- | --------------------------------------------------- | ------------------------------------------------------ |
| Serious defects per task  | Repeated reduction against baseline                 | Independent review finds no unresolved serious defects |
| Medium defects per task   | Repeated reduction against baseline                 | All material findings resolved or explicitly accepted  |
| Implementation authorship | Model/endpoint workflow measured                    | No LLM-written implementation code                     |
| Repository understanding  | Correct affected-file and dependency identification | Reasoning independently identifies task impact         |
| Verification              | Independent review and regression results           | Build, oracle, regression and adversarial checks pass  |
| Repair                    | Higher repair success with lower cost               | Reasoning diagnoses and repairs its own failures       |
| Efficiency                | Cost, tokens, time and human effort                 | Resource use per autonomously accepted task            |

### Gate definitions

* Gate A1 — Agent improvement demonstrated: repeated benchmark evidence shows better quality, efficiency or both.

* Gate A2 — Agent improvement generalized: improvement appears across multiple repositories and task types.

* Gate B1 — Autonomous implementation demonstrated: Reasoning completes one bounded task with no LLM-written implementation.

* Gate B2 — Autonomous engineering demonstrated: Reasoning can independently select, implement, verify and repair multiple tasks.

* Gate B3 — Engineering capability generalized: the workflow succeeds across Cocolog and Cicilang, including more complex tasks, with reproducible results.

I would not declare Goal B achieved after one successful task. One task proves a capability can exist; repeated tasks demonstrate a reliable engineering process.

### 11\. The architecture I would build toward

The final architecture should have a clear separation between project management, reasoning and execution.

```mermaid

flowchart TB
    PM["Program / Project Manager"]
    PM --> GOALS["Goals, scope, WBS, risks, milestones"]
    GOALS --> TASK["Task charter and acceptance criteria"]
    TASK --> ENGINE["Reasoning Engineering Engine"]

    subgraph ENGINE["Reasoning Engineering Engine"]
      DISC["Repository discovery"]
      KNOW["Knowledge acquisition"]
      FORM["Formal specification and invariants"]
      PLAN["Planning and decomposition"]
      DERIVE["Implementation derivation"]
      VERIFY["Verification and fault diagnosis"]
      REPAIR["Branch repair and learning"]
      DISC --> KNOW --> FORM --> PLAN --> DERIVE --> VERIFY
      VERIFY -->|Failure| REPAIR
      REPAIR --> FORM
    end

    DERIVE --> IR["Program IR"]
    IR --> COMP["Cicilang / compiler backend"]
    COMP --> PATCH["Repository patch"]
    PATCH --> TEST["Build, tests and oracle"]
    TEST --> REVIEW["Independent review"]
    REVIEW --> ACCEPT["Acceptance and closure"]
    ACCEPT --> MEMORY["Verified knowledge and experience"]
    MEMORY --> KNOW
    ACCEPT --> PM
```

I would keep PMBOK's management responsibilities outside the core inference engine, but represent project state as durable data that Reasoning can inspect and update. Cocolog can manage the task's state transitions, hypotheses, dependencies, evidence and repair branches.

That gives you two distinct forms of intelligence:

* Project intelligence: What should be done, why, in what order, within what constraints?

* Engineering intelligence: What is true, what must be implemented, how can it be derived, and how do we know it works?

The two must cooperate without becoming confused.

### 12\. My strongest recommendation: build one complete vertical slice first

Do not start by implementing every WBS package. Start with one task and take it through the entire process.

First program objective

Reasoning independently completes one small Cocolog NOTDONE task, using LLMs only for knowledge acquisition, not implementation.

The demonstration must show:

* Reasoning selects the task.

* It understands the repository and its revision.

* It creates a task charter.

* It acquires and verifies required facts.

* It formalizes behavior and invariants.

* It derives an implementation.

* Its IR/compiler produces the patch.

* It builds and tests the patch.

* It discovers a defect if one exists.

* It repairs the defect without asking an LLM to write code.

* Independent verification accepts the result.

* It commits the work and preserves the verified knowledge.

If this vertical slice fails, you will know exactly which capability is missing. If it succeeds, you have a repeatable pattern to improve rather than a collection of disconnected features.

The strategic distinction is this: Goal A teaches the system how to make coding agents better. Goal B teaches Reasoning how to become the engineer. The long-term value comes when Goal B can use the knowledge, verification methods and lessons accumulated through Goal A, while no longer depending on an LLM to perform the implementation.

The next concrete artifact should be a `PROGRAM.md` containing the charter, WBS, milestones, risk register, scorecard, acceptance gates and the first vertical-slice task. That can become the management baseline for the Reasoning repository itself.

---

## Program status snapshot — 2026-12-28

Results marked with `~/cocolog-bench/` are the author's record; their files are
not in this repository.

Each entry tells the tool of its own version and date, and its numbers are of
that day. Where 3.1.0 changed what an entry says, the entry names the change.
`coding/workflow/README.md` tells what the tool does now.

Baseline actions completed in the reasoning repository (`coding-tasks`):

- **Management baseline saved**: this `PROGRAM.md` is the program plan;
  `GOALS.md` links it.
- **Low model effort everywhere**: default effort is `low` in `live.pl`,
  the endpoint routing/derive/IR paths, `coding/options.pl` code generators
  (including auto-case effort), benchmark configs and local M-bench client
  configs; explicit `none`/`high` overrides remain possible but are not
  defaults.
- **Bugyguard prompt workflow**: `coding/workflow/prompt_workflow.pl` runs
  arbitrary function-task prompts without a hand-written task domain:
  model facts only → sheets/IR → Cocolog/Python/C sources → proof → reference
  execution → counterexamples. `run_prompt.pl` is its CLI. The endpoint's
  `workflow_derive_one/4` bridge uses the same path for method B.
- **Bugyguard direct coding endpoint**: `POST /v1/bugyguard/code` (alias `/v1/code`) in
  `coding/endpoint/httpd_core.pl` runs the prompt workflow and returns the
  generated sources, quality, tokens, artifacts and evidence statuses. Live
  verification with default `bonsai-9b-q2`: `is_positive(n: int) -> bool`
  returned 7/7 examples in Cocolog, Python and C in 6.26 s, one fact-only
  model call (2,155 prompt + 173 completion tokens); artifacts in
  `~/cocolog-bench/endpoint-code-test-20261228-000911/`.
- **Bugyguard fact evidence and statuses**: workflow artifacts now include
  `evidence.json` with `proposed`, `consistent`, `target_equivalent`,
  `externally_verified`, `adversarially_reviewed` and `rejected` statuses.
  Model definitions/facts checked against supplied examples are `consistent`
  (`independent: false`); compiled target checks are `target_equivalent`;
  external test suites are `externally_verified` only when configured and
  passing (`rejected` where they fail, `skipped` where the run fails before them,
  `not_configured` where none is given); semantic review is a separate artifact.
- **Bugyguard free-form prompt charter (VP-2, 2026-12-28)**:
  `prompt_workflow.pl` now extracts a structured task charter (`charter.json`,
  function name/params/result/description, status proposed) for prompts
  without a signature line, re-asks with exact faults, and feeds the
  canonical task text to the planning rules; `coding/workflow/bugyguard.pl`
  and `POST /v1/bugyguard/code` (alias `/v1/code`, response field
  `tool: bugyguard`) are the named tool entry points. Live free-form prompt
  verification: `Write a Python function is_positive that takes an integer n
  and returns true when n > 0, false otherwise.` -> ok true, 5/5 examples in
  Python, 2 model fact calls (charter + derive), 4,458 prompt + 3,276
  completion tokens, 81.5 s; artifacts in
  `~/cocolog-bench/bugyguard-free-prompt-20261228-003110/`.
- **Bugyguard workspace output (VP-3, 2026-12-28)**: `workflow_prompt_run`
  accepts `write_dir(Dir)`; the generated Cocolog/Python/C sources are
  written into the workspace and reported in `quality.written` and top-level
  `written`. `POST /v1/bugyguard/code` accepts `"write_dir"` and `bugyguard.pl`
  accepts `--write-dir DIR`. Live check: signature prompt `is_positive`
  returned ok true, 5/5 Python cases, 17.48 s, wrote
  `workspace/is_positive.py` (1,381 bytes) which imported and passed
  `[-2,0,3] -> [false,false,true]`; artifacts in
  `~/cocolog-bench/bugyguard-write-20261228-003804/`.
- **Bugyguard independent workspace verification (VP-4, 2026-12-28)**:
  when `write_dir` is set, the actual written workspace files are copied to an
  isolated verification directory (since 3.1.0 a file is run where it stands,
  after the test command and on every example, edge and random case, and only the
  driver has a directory of its own), compiled/run with the
  language drivers on the example calls, and compared with the IR reference
  outcomes;
  `quality.workspace_pass` and `quality.workspace_verification` report each
  target, and `workspace_verification.json` is an artifact. Live check:
  `is_positive` endpoint write_dir produced `workspace_pass: true`, 7/7
  cases in Python, artifact directory
  `~/cocolog-bench/bugyguard-write-20261228-004127/`.
- **Bugyguard supplied charters, safe apply and run history (VP-5,
  2026-12-28)**: `workflow_prompt_run` accepts a caller-provided charter
  (`charter(Json)` / endpoint `"charter"`) or `charter_file(File)` /
  `--charter-file` and marks it supported without a model charter call.
  Workspace writes are conflict-safe: unchanged files report `same`, a
  differing existing file is a `conflict` (not overwritten, overall pass
  false) unless `replace(true)` / endpoint `"replace": true` / `--replace`
  is given, in which case the old file is replaced and a unified diff is
  written under artifacts `patches/<file>.diff`; `quality.applied`,
  `quality.conflicts` and top-level reply fields report the result. Each
  run appends one JSON line to `~/.local/state/bugyguard/history.jsonl`
  (override `BUGYGUARD_HISTORY` / `history_file(File)` / `--history-file`,
  disable with `--no-history`). Live endpoint check
  (`~/cocolog-bench/bugyguard-apply-20261228-004908/`): `is_positive` with
  supplied charter wrote the workspace (ok true, applied 1), a modified
  file caused a conflict (ok false, file preserved), `replace: true`
  replaced it with a diff patch (ok true, applied 1) and history recorded
  all three runs.
- **Bugyguard verified knowledge cache (VP-6, 2026-12-28)**: after a
  successful prompt workflow run, bugyguard stores the verified plans
  (method A sheets or method B concepts) in a content-hash cache under
  `~/.local/state/bugyguard/cache/` (override `BUGYGUARD_CACHE_DIR` /
  `cache_dir(Dir)` / `--cache-dir`; disable with `cache(off)` /
  `--no-cache`; force a new model run with `refresh_cache(true)` /
  `--refresh-cache`; endpoint `"cache": false` and `"refresh_cache": true`).
  Since 3.1.0 an entry goes where the external test ran and failed and every
  other check passed.
  A cache hit rebuilds and rechecks the program with zero model calls,
  reports `knowledge_source: cache`, `cache.status: hit`, writes `cache.json`,
  and records `cache_status` in history; stale/corrupt entries fall back to
  the model and are replaced. Live endpoint check
  (`~/cocolog-bench/bugyguard-cache-20261228-005657/`): first `is_positive`
  derive used the model (1 call, cache `written`), repeat hit the cache
  (`source: cache`, 0 calls, 0.05 s), `cache: false` used the model again
  (cache `off`).
- **Bugyguard external test oracle (VP-7, 2026-12-28)**: `test_cmd(Cmd)` /
  endpoint `"test_cmd"` / `--test-cmd CMD` runs a shell command in the
  workspace after apply; the exit status, command, directory, timeout and
  log are reported in `quality.test` / `quality.test_pass`, artifacts
  `tests.json` and `tests.log`, endpoint top-level `test`/`test_pass`, and
  history; a failure makes overall pass false and is preserved under
  `counterexamples/`. Live endpoint check: passing command `test_pass: true,
  exit: 0`; failing command `test_pass: false, exit: 5`, `ok: false`, with
  `tests.log`/`tests.json` written. Test `test/workflow.pl` covers cache
  hit/refresh/off/stale/free-form and passing/failing test commands.
- **Bugyguard caller-supplied plan sheets (VP-8, 2026-12-28)**:
  `sheets(Json)` / `sheet_file(File)` / endpoint `"sheets"` / CLI
  `--sheet-file FILE` supplies the `{"functions":[...]}` fact sheets directly;
  bugyguard runs method A plan rules, proof, target execution and workspace
  verification with **zero model calls**, reports `knowledge_source:
  supplied`, skips the cache, and forces `method: plan` in the reply. Invalid
  sheets fail with explicit faults and no model call. Live endpoint check
  (`~/cocolog-bench/bugyguard-sheets-embed-20261228-010306/`): `double` with
  supplied sheets returned `ok: true`, `method: plan`, `source: supplied`,
  `cache: off`, 0 calls, 0.06 s; CLI `bugyguard.pl --sheet-file` exited 0 with
  `source=supplied cache=off` and 0 model calls.
- **Bugyguard workspace embed (VP-9, 2026-12-28)**: `embed(true)` / endpoint
  `"embed": true` / `--embed` inserts generated code into an existing
  workspace file as a marked block (`bugyguard:begin NAME` /
  `bugyguard:end NAME`, comment syntax per target) preserving surrounding
  user code. A new block reports `embedded`, an update reports
  `embedded_updated` with a unified diff under `patches/`, and a malformed or
  unterminated block is a conflict that leaves the file untouched (since 3.1.0 a
  block with the same text is `same`, and a name that the file defines too, or a
  Python file that Python does not read, is a conflict as well). Live
  endpoint check: existing `double.py` with helper code embedded `double`
  (`ok: true`, test passed, workspace verification passed), second run updated
  the block (`embedded_updated`, one marker, helper preserved); CLI with
  `--embed` embedded and tested successfully.
- **Bugyguard edge-case verification across targets (VP-10, 2026-12-28)**:
  `plan_edge_calls/2` exposes the generated boundary inputs for every sheet;
  bugyguard now runs the examples plus up to 256 edge calls (skipping
  oversized or non-finite ones) through every compiled target and through
  `write_dir` workspace verification against the IR reference. Reports
  `quality.edge_cases` / `edge_cases_skipped`, execution `examples`,
  `edge_cases`, `calls = examples + edge_cases`, and proof `edges_total`.
  Live endpoint supplied-sheet check
  (`~/cocolog-bench/bugyguard-edge-rollback-20261228-010813/`): `is_positive`
  checked 12 edge cases (15 total calls) in Cocolog, Python and C, each
  target 15/15 right in execution and workspace verification.
- **Bugyguard workspace rollback on failure (VP-11, 2026-12-28)**: before
  writing workspace targets, existing files are snapshotted into
  `artifacts/backup/` and recorded in `backup.json`; with
  `rollback_on_failure(true)` / endpoint `"rollback_on_failure": true` /
  `--rollback-on-fail`, a failed run restores existing files, removes files
  it created, reports `quality.rolled_back` / `quality.rollback`, writes
  `rollback.json`, and records `rolled_back` in history. Since 3.1.0 a file that
  the test command or a person changed after the run wrote it is given back too,
  and its changed text is kept as `backup/FILE.changed-N`. Live endpoint check:
  failing test command after replacing `is_positive.py` returned `ok: false`,
  `rolled_back: true`, restored the original user file with helper, and wrote
  `backup/is_positive.py` + `rollback.json`; a passing three-target run left
  the generated file and reported `rolled_back: false`. Test
  `test/workflow.pl` covers restore, new-file removal, no-rollback, and
  passing-run no-rollback.
- **Bugyguard task bundles (VP-12, 2026-12-28)**: `workflow_bundle_run/3`
  runs an ordered `{"tasks":[...]}` list with shared workspace/test options
  and per-task prompt/name/method/repairs/targets/charter/sheets/replace/embed
  overrides. Each task gets its own artifacts under `tasks/task-N/`; the
  bundle writes `report.json`, runs one bundle-level `test_cmd`, stops on the
  first failed task, and on failure with `rollback_on_failure` restores the
  earliest workspace snapshot across all tasks (restoring pre-existing files
  and removing newly created ones) and writes `rollback.json`. History logs
  each task and a `kind: bundle` summary. New CLI `bugyguard_tasks.pl
  --file FILE`, endpoint `POST /v1/bugyguard/tasks`, and docs/tests. Live
  endpoint check (`~/cocolog-bench/bugyguard-bundle-20261228-011123/`):
  supplied-sheet `double`+`triple` bundle passed 2/2 tasks, wrote both files,
  test passed, 0 model calls, task artifacts/report present; failing bundle
  test with `replace`+`rollback_on_failure` restored the original `double.py`,
  removed new `triple.py`, reported `rolled_back: true` with 2 rollback rows;
  CLI bundle exited 0 with 2/2 tasks and both files. History recorded task
  runs plus bundle summaries (pass true and pass false/rolled_back true).
- **Bugyguard custom target paths (VP-13, 2026-12-28)**: `paths(Json)` /
  endpoint `"paths": {"python":"src/pkg/mod.py", ...}` / CLI `--python-path`
  `--c-path` `--cocolog-path` / bundle per-task `paths` map targets to safe
  relative paths. Nested directories are created for artifacts, workspace
  writes, embed blocks, diffs, snapshots/backups and rollback; absolute or
  `..` paths are refused. Live endpoint check
  (`~/cocolog-bench/bugyguard-paths-20261228-011345/`): supplied-sheet
  `is_positive` with python `src/pkg/is_positive.py` and C
  `native/is_positive.c` returned `ok: true`, workspace verification passed,
  12 edge cases, artifacts and workspace files nested; embed into existing
  nested `src/pkg/is_positive.py` preserved helper (`embedded`, 1 marker);
  bundle with per-task paths `lib/double.py` + `lib/triple.py` passed 2/2
  tasks and wrote nested files/task artifacts; CLI `--python-path` wrote and
  tested nested `src/pkg/double.py` with exit 0.
- **Bugyguard git evidence and optional commit (VP-14, 2026-12-28)**:
  single-task runs probe whether `write_dir` is inside a git repository,
  record `repo_root`, `head_before`, `head_after`, `changed` files and status
  in `git.json` / `quality.git`, and with `commit_message(Text)` /
  endpoint `"commit_message"` / CLI `--commit-message MSG` stage and commit
  the applied workspace files after a passing run (`git_committed`,
  report `head_after` as commit hash, history `git_committed`/`commit_hash`).
  Failed runs do not commit (`git.status: not_attempted`), commit outside a
  repository fails, and bundle tasks keep commits disabled unless handled
  separately. Live endpoint check
  (`~/cocolog-bench/bugyguard-git-20261228-011620/`): committed
  `src/is_positive.py` with message `bugyguard: add is_positive`, advanced
  HEAD, clean status, `git.json` written; failing run with rollback kept HEAD
  and removed new file; CLI offline `--commit-message 'cli commit triple'`
  committed `src/triple.py` with exit 0.
- **Bugyguard bundle git closure and test log evidence (VP-15/VP-16,
  2026-12-28)**: bundles now probe git under `write_dir`, write `git.json`
  and `quality.git`, and with `commit_message` / endpoint `"commit_message"`
  / CLI `--commit-message MSG` commit all applied files from all tasks after
  the bundle test passes; failed bundles do not commit
  (`git.status: not_attempted`) and can roll back. Bundle history records
  `git_committed` and `commit_hash`. Test failures now carry `log_chars` and
  `log_tail` in `tests.json`, include the tail in the failure counterexample,
  and bundle test failures are preserved under `counterexamples/`. Live
  endpoint check (`~/cocolog-bench/bugyguard-bundle-git-20261228-012043/`):
  two-task bundle committed `lib/double.py` + `lib/triple.py` with message
  `bundle git commit`, HEAD advanced, git status clean, `git.json` written;
  failing bundle test printed `bundle boom detail`, reported
  `git_committed: false`/`status: not_attempted`, kept HEAD, rolled back new
  files, and preserved the boom detail in `test.log_tail` and
  `counterexamples/exec-1.json`; CLI `--commit-message` committed
  `cli/double.py` + `cli/triple.py` with exit 0.
- **Bugyguard reasoning and verification controls (VP-17, 2026-12-28)**:
  `questions(N)`, `probes(N)`, `infer(Bool)`, `infer_seconds(S)` pass
  through to method B; `check_edges(Bool)` turns off planning edge checks,
  cached-plan edge rebuilds and compiled-target edge verification;
  `edge_limit(N)` caps compiled edge calls (default 256). Controls are
  exposed via workflow options, endpoint fields, bundle shared/task
  overrides, and CLI flags (`--questions`, `--probes`, `--no-infer`,
  `--infer-seconds`, `--no-edges`, `--edge-limit`); `quality.limits`,
  `knowledge.json`, `proof.json` and endpoint response `limits` record them.
  Live endpoint check (`~/cocolog-bench/bugyguard-controls-20261228-012436/`):
  `check_edges: false` returned 0 edges and 3 example calls; `edge_limit: 4`
  with derive options recorded `3/1/false/5/true/4` produced 4 edges and 7/7
  cases; bundle shared `check_edges:false` + `edge_limit:2` propagated to its
  task (0 edges) and bundle limits.
- **Bugyguard cache inspection CLI (VP-18, 2026-12-28)**: new
  `coding/workflow/bugyguard_cache.pl -- [--dir DIR] [--list|--stats|--clear]`
  lists verified knowledge cache entries with method/kind/short task, reports
  plan/derive counts, and clears only `.pl` cache entries. Verified with a
  fixture cache in the controls live run: list 2 entries, stats plan 1 /
  derive 1, clear 2 leaving none.
- **Bugyguard test-failure fact repair (VP-19, 2026-12-28)**:
  `test_repairs(N)` / endpoint `"test_repairs"` / CLI `--test-repairs N`
  retries a failed external test by asking the model only for corrected
  method-A fact sheets (task, current reasoning IR, test command/exit/log
  tail), validating with `program_plan_given`, restoring the workspace from
  the pre-run backup snapshot, and rerunning plan/apply/workspace/test.
  Repair attempts are bounded, accepted only when sheets pass plan rules,
  cumulative tokens/time cover repair calls (including rejected replies), and
  `repairs.json` records requested/used attempts with faults, reply and test
  evidence; endpoint returns `repairs`. Live endpoint check
  (`~/cocolog-bench/bugyguard-repair-20261228-013009/`): `positive_even` with
  wrong supplied formula `n > 0` failed an external test asserting 3 is not
  positive-even; the model returned `(n > 0) and ((n rem 2) == 0)` with edge
  examples, accepted as repair attempt 1, rerun passed (`ok: true`,
  `test_pass: true`, 1 model call, `repairs.used: 1`), and the workspace test
  passed (`rc 0`). Unit tests cover accepted repair and rejected invalid
  repair with counted tokens.
- **Bugyguard repository task charter runner (VP-20, 2026-12-28)**:
  `workflow_repo_task_run/3` runs a repository task spec (`id`, `objective`,
  `repo`, `test_cmd`, optional `write_dir`, `revision`, `select`/`notdone_file`,
  single `prompt` or `tasks`, task options, `commit_message`, budgets). It
  validates the git repository and optional HEAD revision, selects a matching
  NOTDONE item, writes `charter.json`, `selection.json`, and `task.json`
  closure evidence (repo, revision/branch/status before/after, bundle tasks,
  test, git commit, tokens), and delegates execution/tests/commit/rollback to
  the task-bundle runner. Exposed via CLI `bugyguard_task.pl --file TASK.json`
  and endpoint `POST /v1/bugyguard/task`. Live endpoint check
  (`~/cocolog-bench/bugyguard-repo-task-20261228-013539/`): fixture repo with
  NOTDONE selection, supplied-sheet `is_positive`, test script and
  `commit_message` returned `ok: true`, `kind: repo-task`, selection matched,
  revision advanced, 1/1 task, test passed, commit contains
  `src/is_positive.py`, closure/charter/selection artifacts written; a
  revision-mismatch spec returned `ok: false`, 0 tasks, error naming revision,
  HEAD unchanged, closure written; CLI task spec committed
  `src/triple.py` with exit 0. Tests cover pass/closure/NOTDONE/Git commit and
  revision mismatch.
- **Bugyguard repository discovery and impact map (VP-21, 2026-12-28)**:
  repository task runs now build `discovery.json` and embed it in
  `charter.json`, `task.json` closure, quality and endpoint response: tracked
  file count, task symbols, target files with existing/new status, related
  files from symbol references/name matches, test files, and dependency/build
  manifests (`requirements.txt`, `pyproject.toml`, `package.json`, `Cargo.toml`,
  `go.mod`, Makefile, CI workflows, etc.). Live endpoint check
  (`~/cocolog-bench/bugyguard-repo-task-20261228-013748/`): fixture repo
  discovery returned `tracked_count: 3`, `symbols: [is_positive]`,
  `test_files: [test_is_positive.py]`, `discovery.json` present and returned
  top-level in the response; revision-mismatch refusal and CLI repo task still
  passed. Unit tests cover tracked count, symbol, manifest, test file,
  related reference file and target file discovery.
- **Bugyguard acceptance-check matrix (VP-22, 2026-12-28)**: repository
  tasks accept an `acceptance` list of command strings or
  `{"name":...,"cmd":...,"expect_exit":...}` objects in addition to
  `test_cmd`. The runner executes the base test and all acceptance checks
  through a generated `acceptance/run.sh` wrapper (so bundle test/commit/
  rollback ordering is preserved), records per-check logs, exit codes and
  log tails in `acceptance.json`, and embeds `acceptance` /
  `acceptance_pass` / `acceptance_count` / `acceptance_failed` in quality,
  charter and closure; endpoint returns top-level `acceptance`. A failing
  acceptance check fails the run, skips commit, and rolls back when enabled.
  Live endpoint check (`~/cocolog-bench/bugyguard-repo-task-20261228-014056/`):
  fixture repo with base test plus two acceptance checks returned
  `acceptance: {count: 3, passed: 3, failed: 0, pass: true}` and wrote
  `acceptance.json`; unit tests cover 3/3 pass, named checks, and a failing
  acceptance check with rollback, no commit, and preserved `acceptance boom`
  log tail.
- **Bugyguard randomized differential verification (VP-23, 2026-12-28)**:
  `plan_random_calls/3` generates deterministic pseudo-random inputs within
  each parameter's type/range (lengths capped for speed); `random_cases(N)`
  (default 0) and `random_seed(S)` (default 20261228) are exposed through
  workflow options, endpoint fields, task-bundle/task-spec options and CLI
  flags (`--random-cases`, `--random-seed`). The prompt stage appends random
  calls after examples and edges, executes them on every compiled target and
  written workspace file against the IR reference, and reports
  `quality.random_cases` / `random_cases_skipped`, execution/proof fields and
  `limits.random_cases` / `random_seed`. Live endpoint check
  (`~/cocolog-bench/bugyguard-random-20261228-014505/`): supplied `is_positive`
  with `check_edges` default, `edge_limit: 0`, `random_cases: 6`,
  `random_seed: 4242` returned 0 edges, 6 random cases, 9/9 calls passed,
  workspace pass, limits recorded; bundle shared `random_cases: 3`,
  `random_seed: 77` propagated to its task. Tests cover random count/calls,
  limits, execution artifact and CLI parsing.
- **Bugyguard independent artifact review (VP-24, 2026-12-28)**:
  `workflow_review_run/3` (`coding/workflow/review.pl`) reviews completed prompt,
  bundle and repository-task run directories from their artifacts and git
  evidence, without a model: report pass flags are checked against component,
  conflict and git flags; `proof.json`, `execution.json`,
  `workspace_verification.json`, `transformations.json` (artifact/workspace
  contents and embed markers), `formal_representation.json`/`knowledge.json`,
  `evidence.json` (no rejected facts), `tests.json`/log, counterexample
  analysis, `git.json` plus real commit object/tree membership and path prefix;
  bundle task rows are matched against each task report and recursively
  reviewed; repository tasks additionally verify closure agreement,
  acceptance logs and regenerated `.rc` return codes, discovery/selection/
  charter artifacts and repository revisions. It writes `review.json` with
  `mode`, `verdict` (`accepted`/`rejected`), `claimed_pass`, per-check
  results and findings. Exposed as CLI `bugyguard_review.pl -- --run DIR
  [--out FILE]` and endpoint `POST /v1/bugyguard/review` (body `run` or
  `run_dir`, optional `out_file`); tool version `0.18.0`. Live endpoint check
  (`~/cocolog-bench/bugyguard-review-20261228-015336/`): prompt artifact review
  accepted 14/14 checks; tampering `proof.json` `pass` to false gave
  `verdict: rejected` with `proof_artifact` false; bundle review accepted
  21/21 checks (14 prefixed task checks); repo-task review accepted 30/30
  including acceptance checks, and CLI review of the repo task exited 0 with
  30/30 accepted. Unit tests cover genuine acceptance, tampered proof, fake
  commit hash, stale workspace file, honest failed-run rejection, recursive
  bundle task tamper, acceptance `.rc` tamper, missing run directory and CLI
  exit statuses.
- **Bugyguard unified change patch (VP-25, 2026-12-28)**: every run with a
  workspace now writes `changes.patch` and `patch.json` (enabled, path, bytes,
  files, skipped) into its artifact directory. New files diff from `/dev/null`
  (`old: added`); replaced and embedded files diff against the pre-write
  snapshot (`old: modified`); each entry records `file`, `target`, `old`,
  `status`, workspace `path` and `diff_chars`, and the patch applies from the
  workspace root with `git apply` or `patch -p1`. Prompt quality carries
  `patch`; bundles aggregate task patches in order with a `task` field on each
  row and expose top-level/quality `patch`; repository task closure, charter
  and quality embed `patch`; endpoint replies for code, tasks and task include
  `patch`, and the CLIs print the patch path. Runs without `write_dir` write a
  disabled empty patch artifact. `review.pl` validates patch metadata against
  transformations, task patches and closure (`patch_artifact` /
  `patch_closure`). Live endpoint check
  (`~/cocolog-bench/bugyguard-patch-20261228-020342/`): prompt patch enabled
  with 1 file (1634 bytes) applied cleanly and reproduced the workspace file;
  bundle patch carried tasks 1/2 (`is_positive.py`, `is_even.py`, 3258 bytes)
  and applied cleanly reproducing both; repo-task patch (1 file, 1634 bytes)
  applied cleanly reproducing `src/is_positive.py`, closure patch equaled
  `patch.json`, and independent review accepted 33/33 checks including
  `patch_closure`, `bundle:patch_artifact` and `bundle:task-1:patch_artifact`.
  Unit tests apply generated patches to clean copies for new, replaced and
  embedded files, bundles and repo tasks, check disabled no-workspace
  artifacts, and verify review patch checks.
- **Bugyguard repository task dry-run (VP-26, 2026-12-28)**: repository task
  specs accept `dry_run` (or `patch_only`) and `workflow_repo_task_run/3`
  accepts `dry_run(Bool)`. A dry run requires a clean target repository,
  clones it under `<artifacts>/work/repo`, removes the clone's origin remote,
  maps the workspace (and relative `write_dir`) into the clone, runs the
  bundle, tests and acceptance checks there without committing, and leaves
  the target repository untouched; closure `task.json`/charter/quality record
  `dry_run`, `target_unchanged`, `work_repo`, `workspace`,
  `target_workspace`, `patch_apply_dir` and `git_committed: false`, and the
  endpoint returns those fields at top level while the CLI prints dry-run/
  target-unchanged status. `changes.patch` applies to the target repository
  root (or the subdirectory named by `patch_apply_dir`, for `write_dir`
  subdirectories). Independent review adds `dry_run_evidence` checking target
  HEAD/revision equality and clone evidence. Dirty repositories are refused
  before edits. Live endpoint check
  (`~/cocolog-bench/bugyguard-dryrun-20261228-020928/`): dry-run root task
  returned `ok: true`, `dry_run: true`, `target_unchanged: true`,
  `git_committed: false`, target HEAD unchanged/clean with no generated file,
  work clone had the file, patch (1 file, 1622 bytes) applied cleanly to a
  fresh clone and passed the task test, review accepted 34/34 checks including
  `dry_run_evidence`, `patch_closure`, `bundle:patch_artifact`; subdirectory
  dry-run recorded `patch_apply_dir: sub` and its patch applied under `sub/`
  reproducing the file. Tests cover clean target/unchanged HEAD/clean status,
  review, patch handoff, subdirectory mapping, dirty refusal and normal
  non-dry-run behavior.
- **Bugyguard patch application (VP-27, 2026-12-28)**: `workflow_patch_apply/3`
  (`coding/workflow/patch_apply.pl`) applies a source run's `changes.patch`
  and `patch.json` to a clean target git repository. It inherits
  `apply_dir` from the source repo-task closure (or accepts an override),
  snapshots touched files under `backup/`, runs `git apply --check` then
  `git apply`, verifies applied files against source workspace files when
  available, runs `test_cmd` and acceptance checks through the acceptance
  wrapper (since 3.1.0 at least one check is required), optionally commits,
  rolls back applied files on failure (since 3.1.0 unless
  `rollback_on_failure` is false), and writes `apply.json`/`report.json`,
  `tests.json`, `acceptance.json`, `git.json`, `rollback.json`,
  `backup.json`, `patch.json` and `changes.patch` plus apply history.
  Exposed as CLI `bugyguard_apply.pl -- --file SPEC.json [--out DIR]` and
  endpoint `POST /v1/bugyguard/apply`; tool version `0.21.0`. Independent
  review adds `patch-apply` mode with files/source verification, tests,
  acceptance, git commit/tree, rollback and artifact checks. Live endpoint
  check (`~/cocolog-bench/bugyguard-apply-20261228-021811/`): dry-run source
  left target clean/HEAD unchanged; root apply returned `ok: true`,
  `kind: patch-apply`, `version: 0.21.0`, `applied: true`, `verified: true`,
  `test_pass: true`, `acceptance_pass: true`, `rolled_back: false`,
  `git_committed: true`, revision advanced/matched target HEAD, applied file
  matched the source work file and commit contained `src/double.py`; review
  accepted `patch-apply` 11/11 checks including `files_artifact`,
  `git_commit`, `acceptance_checks`, `apply_artifacts`; a failing-test apply
  with rollback returned `ok: false`, `applied: true`, `test_pass: false`,
  `rolled_back: true`, `git_committed: false`, removed the new file, kept
  HEAD unchanged and target clean. Unit tests cover added/modified file
  apply and commit, conflict refusal, new/existing-file rollback, dirty target
  refusal, inherited subdirectory `apply_dir`, apply review acceptance and
  rejection, and CLI execution/options.
- **Bugyguard repository task acceptance repair (VP-28, 2026-12-28)**:
  repository task specs now honor `test_repairs(N)`. When all tasks derive and
  pass but the bundle test/acceptance matrix fails, the runner extracts the
  failing check command/exit/log tail, chooses the single task (or the task
  named in the failing command/log), restores task snapshots, asks the model
  only for corrected method-A fact sheets through the existing bounded
  `test_repairs` repair question, validates them with the plan rules, updates
  that task's sheets, and reruns the bundle/acceptance in the same workspace
  (clone for dry-run or target repo) up to the budget. Accepted attempts rerun
  and commit if requested; rejected attempts leave the run failed and still
  count the model call. `repairs.json` records requested/used attempts, task,
  faults, reply and failing test evidence; repairs are embedded in
  `task.json`/charter/quality and endpoint response/CLI output, repair calls
  are added to task tokens/usage, and independent review checks
  `repairs_artifact` against the closure and final acceptance. Tool version
  `0.22.0`. Live endpoint check
  (`~/cocolog-bench/bugyguard-repo-repair-20261228-022431/`): dry-run repo task
  with supplied wrong `positive_even` formula `n > 0` failed the external test
  asserting `positive_even(3)` is false; the model returned
  `(n > 0) and ((n rem 2) == 0)` with examples, attempt 1 was accepted,
  rerun passed (`ok: true`, `dry_run: true`, `test_pass: true`), repairs
  requested/used 1, attempts 1 accepted, faults empty, usage calls 1,
  generated file contained `_rem(n, 2) == 0`, target HEAD stayed unchanged and
  clean, and review accepted 35/35 checks including `repairs_artifact` and
  `acceptance_checks`. Unit tests cover accepted dry-run repair, rejected
  repair with counted call and faults, zero repair budget with no call, and
  normal repository repair that removes the failed file, reruns, commits the
  corrected file, and reviews with `repairs_artifact`.
- **Bugyguard review-gated patch application (VP-29, 2026-12-28)**:
  `workflow_patch_apply/3` now runs the independent artifact review of the
  source run before touching the target by default (`review_source: true`,
  alias `require_review`; `review_source: false` bypasses and records the
  review as skipped). A rejected source review aborts preparation with an
  explicit error naming the failed checks and leaves the target repository
  untouched; an accepted source review is stored as
  `source-review.json` and embedded as `source_review` /
  `source_review_required` in `apply.json`/endpoint response/CLI output.
  Independent review of apply closures adds `source_review_artifact`
  checking the artifact matches the closure and was accepted (or explicitly
  skipped when bypassed). Tool version `0.23.0`. Live endpoint check
  (`~/cocolog-bench/bugyguard-apply-gate-20261228-023108/`): tampering the
  source dry-run `tasks/task-1/proof.json` made apply return `ok: false`,
  `error` beginning `source review rejected (2 failed)`, target clean and
  target file absent; restoring the proof and applying returned `ok: true`,
  `version: 0.23.0`, `source_review_required: true`,
  `source_review: {pass: true, verdict: accepted}`, `git_committed: true`,
  and review accepted 12/12 checks including `source_review_artifact`,
  `files_artifact`, `git_commit`, `apply_artifacts`; applying with
  `review_source: false` succeeded with `source_review_required: false`,
  `source_review: {skipped: true, pass: false}` and target file written.
  Unit tests cover tampered source refusal, clean/unchanged target, explicit
  bypass with skipped source-review closure and review acceptance, plus
  existing apply/rollback/subdir/CLI checks.
- **Bugyguard benchmark campaign runner (VP-30, 2026-12-28)**:
  `workflow_campaign_run/3` (`coding/workflow/campaign.pl`) runs a JSON suite
  of bugyguard prompt and repository-task specs repeat times with per-task
  independent review (default on), optional cache, and optional baseline
  comparison. Each row records task/review pass, quality flags
  (proof/execution/workspace/test/acceptance), cases right/total,
  examples/edges/random, review verdict, calls/prompt/completion tokens,
  model/total seconds and artifacts; task summaries aggregate repeats and
  `pass_at_1`; totals sum quality/tokens/time/repairs. Writes
  `campaign.json`, `campaign.md`, `rows.jsonl` and per-run artifacts under
  `runs/`. A baseline `campaign.json` produces per-task and aggregate deltas
  (pass/passed_runs/tokens/seconds/cases). Exposed as CLI
  `bugyguard_bench.pl -- --file SUITE.json [--repeat N] [--baseline FILE]
  [--no-review]` and endpoint `POST /v1/bugyguard/bench`; tool version
  `0.24.0`. Live endpoint check
  (`~/cocolog-bench/bugyguard-campaign-20261228-023720/`): supplied-sheet
  suite of two prompt tasks repeated twice returned `ok: true`,
  `kind: campaign`, `version: 0.24.0`, task count 2, total tasks 4, passed 4,
  failed 0; summaries `double` and `is_positive` each runs 2/passed 2/
  `pass_at_1: true`/review accepted; 4 rows, 0 model calls/tokens, 58/58
  cases, `campaign.json`/`campaign.md`/`rows.jsonl` written. A repeat-1 run
  with the first campaign as baseline matched 2 tasks, each
  `passed_runs_delta: -1`, `calls_delta: 0`, `prompt_tokens_delta: 0`, and
  aggregate `passed` delta -2, `calls` delta 0. Unit tests cover repeat rows
  and summaries, metrics/tokens/quality, artifacts/markdown, baseline
  per-task and aggregate deltas, failing-task campaign/review rejection,
  repository-task campaign dry-run row, CLI run/options and baseline math.
- **Bugyguard campaign E vs M arm (VP-31, 2026-12-28)**: campaigns accept
  `kind: "m"` tasks (model-only arm: direct `lv_ask(m_codegen, ...)` for a
  complete program in the task `language`, fenced or raw code extraction,
  write to `path` under the task workspace, run `test_cmd`, measure
  calls/tokens/model/total seconds) and `kind: "pair"` tasks, which expand
  into an E reasoning task plus an M model-only task sharing `test_cmd` and
  inferred `paths`/`m_prompt`/`language`/`test_timeout`. Rows carry `arm`
  (`e`/`m`), `have_reply`, `code_chars`, `source: model_only` and
  `review_verdict: not_applicable` for M; task summaries carry `arm`; a
  `pairs` list compares matching E/M task summaries (pass@1, passed runs,
  calls/prompt/completion tokens, model/total seconds and M-minus-E deltas)
  in campaign JSON, endpoint reply and `campaign.md`; CLI prints pair lines.
  Tool version `0.25.0`. Live endpoint check
  (`~/cocolog-bench/bugyguard-campaign-m-20261228-024142/`): a `pair` task
  for `double` with shared test returned `ok: true`, `total_tasks: 2`,
  `passed: 2`, E row passed with review accepted and 0 model calls, M row
  passed with `have_reply: true`, 31 source chars, `def double(n): return
  n * 2`, 1 call, 62 prompt / 445 completion tokens, 10.655 s wall, and
  `pairs: [{name: double, e_pass_at_1: true, m_pass_at_1: true,
  passed_runs_delta: 0, calls_delta: 1, prompt_tokens_delta: 62,
  completion_tokens_delta: 445}]`. Unit tests cover pair expansion, fenced
  and raw code extraction, M pass/failure rows with tests, arm summaries,
  pair quality/token deltas and standalone model-only source/response
  artifacts.
- **Bugyguard review-gated repository task delivery (VP-32, 2026-12-28)**:
  repository task specs accept `review_gate` (alias `review`). With the gate
  on, the bundle defers its commit; initial closure is written and
  independently reviewed first. Accepted runs then commit the applied files
  (`commit_message`), update target revision/status, bundle `report.json`,
  `git.json` and closure git evidence, re-review the updated closure, and
  embed a `review` summary (`gate`, `accepted`, `verdict`, `passed`, `failed`,
  `findings`) in task/quality/charter and endpoint/CLI output. Rejected runs
  fail with `review gate rejected: N failed check(s)`, skip the commit, and
  when `rollback_on_failure` is set restore task snapshots, remove generated
  files and record rolled-back evidence consistently. Independent review adds
  `review_gate_artifact` checking the closure summary against final
  `review.json` and task pass; `review.json` is included in task artifacts
  when present. Tool version `0.26.0`. Live endpoint check
  (`~/cocolog-bench/bugyguard-repo-review-gate-20261228-024752/`): gated
  endpoint repo task returned `ok: true`, `version: 0.26.0`,
  `review: {gate: true, accepted: true, verdict: accepted, passed: 36,
  failed: 0}`, `git_committed: true`, revision advanced, file committed,
  clean target, review endpoint accepted 36/36 including
  `review_gate_artifact`; CLI rejection with tampered task proof returned
  rc 1, `pass: false`, error `review gate rejected: 2 failed check(s)`,
  `review.accepted: false`, `git_committed: false`, `rolled_back: true`,
  target HEAD unchanged/file absent/clean, and review rejected with
  `review_gate_artifact: true`, `reported_pass: false`.
- **Bugyguard persistent regression acceptance corpus (VP-33, 2026-12-28)**:
  repository tasks with `regressions: true` (alias `regression`) load stored
  failing acceptance checks for the same repository and task id from a JSONL
  store (default `~/.local/state/bugyguard/regressions.jsonl`, override via
  `regression_file` or `BUGYGUARD_REGRESSIONS`), append them to the
  acceptance matrix as named `regression-N` checks (deduped against base and
  explicit acceptance checks), and record failing non-base checks from the
  run (plus repair-attempt test failures) back into the store with command,
  expected exit, actual exit, log tail, revision and artifact directory.
  `regressions.json` summarizes `enabled`, `file`, `loaded`, `added`,
  `checks` outcomes, `recorded`, `recorded_commands`; closure, charter,
  quality, endpoint reply and CLI expose it, artifacts include it, and repo
  review checks `regressions_artifact` against closure and acceptance pass.
  The default store works since 3.1.0; before it, a task that named no store
  ended without a result. Also since 3.1.0, the task needs an `id` of its own,
  and a check that did not run is not stored.
  Tool version `0.27.0`. Live endpoint check
  (`~/cocolog-bench/bugyguard-regression-20261228-025448/`): run 1 with wrong
  `positive_even` sheet and failing extra acceptance check returned `ok:
  false`, `regressions` enabled/loaded 0/added 0/recorded 1 with the failing
  command, store gained one record (`expect_exit: 0`, actual exit 1,
  repo/task id); run 2 with corrected sheet and no explicit acceptance check
  returned `ok: true`, loaded 1/added 1/recorded 0, replay `regression-1`
  exit 0/pass true, acceptance count 2/pass true, review accepted 37/37
  including `regressions_artifact`/`acceptance_checks`; run 3 with wrong
  sheet returned `ok: false`, loaded 1/added 1/recorded 0, replay exit 1/pass
  false, acceptance fail, review rejected 34/3 with `reported_pass: false`
  and `regressions_artifact: true`; store stayed at one line (no
  duplicates) and dry-run target remained clean/HEAD unchanged/file absent.
  Unit tests cover recording dedupe/replay pass/fail, disabled summary,
  closure/artifact consistency and review.
- **Bugyguard regression-aware patch application (VP-34, 2026-12-28)**:
  `workflow_patch_apply/3` supports `regressions: true` (alias
  `regression`) and `regression_file`: it derives `task_id` from the spec or
  the source repo-task `task.json` (with neither, regressions are refused;
  before 3.1.0 all such patches shared the id `apply`), loads matching stored
  failing checks for the target repository/task id, appends them to the
  acceptance matrix as `regression-N`, and records failing non-base checks
  (deduped) back into the persistent JSONL store. `regressions.json` summary
  (`enabled`, `file`, `loaded`, `added`, `checks`, `recorded`,
  `recorded_commands`) is written into apply artifacts, embedded in
  `apply.json`/endpoint response/CLI, and checked by apply review
  `regressions_artifact` (closure equality, counts, accepted-run replay pass).
  Tool version `0.28.0`. Live endpoint check
  (`~/cocolog-bench/bugyguard-apply-regression-20261228-025837/`): wrong-sheet
  dry-run source patch applied with failing extra check + rollback + regressions
  returned `ok: false`, `rolled_back: true`, `regressions` loaded 0/added
  0/recorded 1, store gained one record for target repo, source task id
  `B-APLY-REG-LIVE`, failing command expect 0/actual exit 1; replaying the
  wrong patch without explicit acceptance returned `ok: false`,
  `rolled_back: true`, loaded 1/added 1/recorded 0, `regression-1` exit 1/pass
  false, store stayed one line; corrected-sheet patch apply with regressions
  returned `ok: true`, `git_committed: true`, loaded 1/added 1/recorded 0,
  `regression-1` exit 0/pass true, acceptance 2/2 pass, target file corrected
  (`_rem(n, 2) == 0`), commit contained `src/positive_even.py`, target clean,
  review accepted 13/13 including `regressions_artifact`, `files_artifact`,
  `git_commit`, `apply_artifacts`. Unit tests cover record/dedupe, replay
  pass/fail, rollback/cleanup, closure/artifact consistency and review.
- **Bugyguard run history ledger and metrics endpoint (VP-35, 2026-12-28)**:
  `coding/workflow/history.pl` (`workflow_history_run/2`) reads the bugyguard
  history JSONL file (default `~/.local/state/bugyguard/history.jsonl`, env
  `BUGYGUARD_HISTORY`, or `history_file`/`--file`) and summarizes entries by
  kind: valid/invalid lines, pass/fail, calls/prompt/completion tokens, model
  and total seconds, cache-status and source counts, per-kind aggregates with
  averages and cache hits, review requested/accepted/rejected, repairs used,
  regression loaded/added/recorded totals, and recent rows (limit). Since
  3.1.0 `runs`, pass/fail, the pass rate and the metrics count a run once: a
  bundle and its prompts name their outer run in `parent`; before it, a
  repository task with one prompt was counted three times. Writes
  `history.json`; CLI `bugyguard_history.pl -- [--file FILE] [--out DIR]
  [--limit N]`; endpoint `POST /v1/bugyguard/history` (body optional `file`,
  `limit`). Repository task runs append their own `kind: repo-task` history
  entries (task id, objective, dry-run/test/acceptance/review/repair/
  regression/git/tokens/seconds), prompt history records `kind: prompt`, and
  apply/campaign entries include token/regression fields. Tool version
  `0.29.0`. Live endpoint check
  (`~/cocolog-bench/bugyguard-history-20261228-030354/`): explicit synthetic
  history with one invalid line returned `ok: true`, `kind: history`,
  `version: 0.29.0`, entries 5, invalid 1, passed 4, failed 1, metrics calls 4
  / prompt 160 / completion 280 / model 9.5s / total 15.5s, kinds bundle/
  campaign/patch-apply/prompt/repo-task each 1, review 1 requested/1
  accepted, repairs used 1, regressions loaded/added 3/3/recorded 0,
  recent campaign/patch-apply/bundle, cache hit1/none4, sources model1/
  bundle1/unknown3, `history.json` artifact written with entries 5; default
  history request returned `ok: true`, file exists, entries 3, invalid 0,
  one kind and recent length 1. Unit tests cover synthetic ledger counts/
  totals/cache/sources/kinds/recent/review/repairs/regressions/artifact,
  missing-file empty history, repo task history append, CLI run and parser.
- **Bugyguard review-gated patch application delivery (VP-36, 2026-12-28)**:
  `workflow_patch_apply/3` accepts `review_gate` (alias `review`). With the
  gate on, the initial apply commit is deferred; apply closure is written and
  independently reviewed first. Accepted runs commit applied files
  (`commit_message`), refresh closure git/revision/status evidence,
  `git.json`/`rollback.json`, embed a `review` summary (`gate`, `accepted`,
  `verdict`, `passed`, `failed`, `findings`) in closure/endpoint/CLI, and
  re-review the final closure; rejected runs fail with `review gate rejected:
  N failed check(s)`, skip the commit and restore snapshots when
  `rollback_on_failure` is set. Apply review adds `review_gate_artifact`
  checking the closure summary against final `review.json` and pass.
  Tool version `0.30.0`. Live endpoint check
  (`~/cocolog-bench/bugyguard-apply-review-gate-20261228-030653/`): gated
  apply returned `ok: true`, `version: 0.30.0`,
  `review: {gate: true, accepted: true, verdict: accepted, passed: 14,
  failed: 0}`, `git_committed: true`, revision advanced, file committed, clean
  target; review accepted 14/14 including `review_gate_artifact`,
  `files_artifact`, `git_commit`, `apply_artifacts`. Tampered target via
  acceptance command made gated apply return `ok: false`,
  `review: {gate: true, accepted: false, verdict: rejected, passed: 13,
  failed: 1, findings: [files_artifact mismatch]}`, error `review gate
  rejected: 1 failed check(s)`, `git_committed: false`, `rolled_back: true`,
  target HEAD unchanged/file absent/clean; review rejected 13/1 with
  `reported_pass: false` and `review_gate_artifact: true`. Unit tests cover
  gated commit/revision/closure/review and rejected gate rollback/no commit.
- **Bugyguard regression corpus management (VP-37, 2026-12-28)**:
  `workflow_regressions_run/2` (`coding/workflow/regression.pl`) inspects and
  manages the persistent regression JSONL store with actions `stats`
  (entries/invalid/matched, repo and task groups), `list` (filtered records
  with command/expect/exit/revision/source_run/log tail, limit) and `clear`
  (remove matching repo/task records, keep the store of before in `<file>.bak`,
  since 3.1.0 or in the first free `<file>.bak.N`, and preserve the remaining
  records and, with a filter, the lines that are no record), filtering by
  `repo` and `task_id`; writes
  `summary.json`. Exposed as CLI `bugyguard_regressions.pl -- [--file FILE]
  [--repo PATH] [--task ID] [--list|--stats|--clear] [--limit N]
  [--out DIR]` and endpoint `POST /v1/bugyguard/regressions`; tool version
  `0.31.0`. Live endpoint check
  (`~/cocolog-bench/bugyguard-regressions-20261228-030918/`): stats returned
  `ok: true`, `kind: regressions`, `version: 0.31.0`, entries 3, invalid 1,
  matched 3, repos `/repo/a` 2 / `/repo/b` 1, tasks 3, summary file written;
  list filtered `/repo/a` limit 1 returned matched 2 and one record `B-1`/
  `cmd1`/expect 0/exit 1/rev1/src1; clear `/repo/a`+`B-1` returned matched 1,
  removed 1, remaining 2, backup `regressions.jsonl.bak` written, store two
  lines; post-clear stats reported entries 2, invalid 0, matched 2, repos
  `/repo/a` 1 / `/repo/b` 1. Unit tests cover stats/filter/list/clear/backup/
  clear-all/missing store, CLI list/clear/stats and summary artifacts.
- **Bugyguard dry-run patch application preview (VP-38, 2026-12-28)**:
  `workflow_patch_apply/3` accepts `dry_run: true` (alias `preview`): it
  clones the clean target into `<out>/work/repo`, applies/prepares/
  tests/acceptance-checks the patch inside the clone, suppresses commits,
  and leaves the target repository untouched. Closure, endpoint and CLI
  expose `dry_run`, `work_repo`, `target_workspace`, `target_unchanged`,
  `workspace`, and artifacts include `work/`; closure/CLI also record
  `git.requested/committed/status` observed no-commit evidence. Apply review
  adds `dry_run_evidence` verifying target/clone directories, paths,
  unchanged revisions/HEADs, no commit and target_unchanged. Dry-run composes
  with `review_gate`, and failed previews roll back inside the clone while
  still leaving the target clean. Tool version `0.32.0`. Live endpoint check
  (`~/cocolog-bench/bugyguard-apply-preview-20261228-031324/`): gated preview
  returned `ok: true`, `version: 0.32.0`, `dry_run: true`,
  `target_unchanged: true`, `git_committed: false`,
  `revision_before == revision_after == target HEAD`, workspace under
  `work/repo`, target file absent/target clean, clone file present, review
  gate accepted 15/15 and review accepted 15/0 including
  `dry_run_evidence`, `review_gate_artifact`, `files_artifact`, `git_commit`,
  `apply_artifacts`. Failed preview (`preview: true`, test_cmd `false`,
  rollback) returned `ok: false`, `dry_run: true`, `target_unchanged: true`,
  `applied: true`, `test_pass: false`, `rolled_back: true`,
  `git_committed: false`, target HEAD unchanged/clean/file absent, clone file
  removed; review rejected 13/2 with `dry_run_evidence: true`,
  `reported_pass: false`. Unit tests cover root/subdir preview clone
  workspaces, target cleanliness/revision, clone content, gate/review
  evidence, failed preview rollback and CLI output.
- **Bugyguard multi-source patch batch apply (VP-39, 2026-12-28)**:
  new `workflow_patch_batch_run/3` (`coding/workflow/patch_batch.pl`) applies
  a `runs` list of source runs atomically: each run is patch-validated and
  independently reviewed (`review_source`/`require_review`, default true),
  applied sequentially in a staging clone under `<out>/work/repo` to prove
  composition, combined into one `changes.patch`/`patch.json` from
  base-to-final clone state, then applied once to the clean target with full
  snapshot/backup, source verification against staging files (since 3.1.0
  against copies of them under `staged/`; before it, a preview compared each
  file with itself), tests, acceptance, regressions, one optional commit, and
  all-file rollback on failure (the default since 3.1.0; before it, only when
  asked for). Per-run `apply_dir` overrides or inherited source closure
  `patch_apply_dir` are supported, along with `dry_run`/`preview` clone-only
  delivery and mixed `test_dir`/single-apply-dir test execution. Closure,
  endpoint `POST /v1/bugyguard/batch`, and CLI `bugyguard_batch.pl -- --file
  SPEC.json` expose `kind: patch-batch`, `source_runs`, `source_count`,
  per-source `sources` rows (run/apply_dir/patch_files/applied/verified/review
  summary), combined patch/files, dry-run/target evidence, source review,
  regressions and history `kind: patch-batch`. Artifacts include
  `source-review-N.json`, `sources.json`, `work/`, and standard apply
  artifacts; apply review detects `patch-batch` mode and adds
  `batch_evidence` validating source rows, `sources.json`, and per-source
  review files. Tool version `0.33.0`. Live endpoint check
  (`~/cocolog-bench/bugyguard-apply-batch-20261228-032130/`): two source
  dry-runs (double, triple) batched into a target returned `ok: true`,
  `version: 0.33.0`, `kind: patch-batch`, `source_count: 2`, both sources
  applied/verified/review accepted (37/37 each; combined source review 74/0),
  applied/verified/test/acceptance true, `git_committed: true`, revision
  advanced to target HEAD, both files present, one commit contained
  `src/double.py` + `src/triple.py`, target clean, all batch artifacts
  present, review accepted 16/16 including `batch_evidence`,
  `files_artifact`, `git_commit`, `source_review_artifact`,
  `apply_artifacts`. Dry-run preview on a fresh target returned `ok: true`,
  `dry_run: true`, `target_unchanged: true`, `git_committed: false`,
  unchanged revision, target files absent/clean, clone files present, review
  accepted 16/0 including `batch_evidence`/`dry_run_evidence`/`files_artifact`.
  Two conflicting source patches returned `ok: false`, error `source 2 patch
  does not apply cleanly in staging (...)`, target HEAD unchanged/clean/file
  absent. Unit tests cover normal two-source commit, combined patch/review,
  source/fail/conflict/rollback paths, dry-run preview, inherited subdirectory
  `apply_dir`/`test_dir`, CLI output/options and source-review rejection.
- **Bugyguard review-gated patch batch delivery (VP-40, 2026-12-28)**:
  `workflow_patch_batch_run/3` now supports `review_gate` / `review` (the
  explicit VP-39 limitation is removed): the combined batch commit is
  deferred until the initial closure passes independent review. Accepted
  runs commit combined files and refresh closure/git/revision/status/git
  evidence, embed a `review` summary (`gate`, `accepted`, `verdict`, `passed`,
  `failed`, `findings`) in closure/endpoint/CLI and re-review the final
  closure; rejected runs fail with `review gate rejected: N failed check(s)`,
  skip the commit, and restore snapshots when `rollback_on_failure` is set
  (updating final status/target_unchanged after rollback). Works with
  `dry_run`/`preview` (review accepted, no commit, target untouched) and
  existing apply review `review_gate_artifact` plus `batch_evidence`. Tool
  version `0.34.0`. Live endpoint check
  (`~/cocolog-bench/bugyguard-batch-review-gate-20261228-032434/`): gated
  batch returned `ok: true`, `version: 0.34.0`, `git_committed: true`,
  `review: {gate: true, accepted: true, verdict: accepted, passed: 16,
  failed: 0}`, revision advanced, both files committed in one commit, target
  clean; review endpoint accepted 16/16 including `review_gate_artifact`,
  `batch_evidence`, `files_artifact`, `git_commit`, `apply_artifacts`.
  Tampered acceptance made gated batch return `ok: false`, `review`
  accepted false/verdict rejected/passed 15/failed 1 (`files_artifact`
  mismatch), error `review gate rejected: 1 failed check(s)`,
  `git_committed: false`, `rolled_back: true`, `target_unchanged: true`,
  target HEAD unchanged/files absent/clean; review rejected 15/1 with
  `reported_pass: false`, `review_gate_artifact: true`, `batch_evidence:
  true`. Gated dry-run preview returned `ok: true`, `dry_run: true`,
  `target_unchanged: true`, `git_committed: false`, review accepted 16/0
  including `dry_run_evidence`/`review_gate_artifact`/`batch_evidence`.
  Unit tests cover gated commit/revision/closure/review, rejected gate
  rollback/no commit, dry-run gate composition and CLI review output.
- **Bugyguard history filtering, pass rate and dry-run metrics (VP-41,
  2026-12-28)**: `workflow_history_run/2` accepts filters `kind(K)`,
  `repo(R)`, `task_id(T)`/`task(T)`, `dry_run(Bool)`, `pass(Bool)`,
  `since(Ts)` and `until(Ts)`; filtering runs over valid history entries
  before aggregation. Summary now reports `scanned`, matching `entries`,
  `filtered_out`, `pass_rate`, active `filters` (`kind`, `repo`, `task_id`,
  `dry_run`, `pass`, `since`, `until`; null unset booleans/ranges; since 3.1.0
  a filter value that cannot be read is an error, never no filter), and
  `dry_runs` totals (`total`/`passed`/`failed`) alongside existing counts,
  metrics, kinds, review/repair/regression totals and recent rows (recent
  reflects filtered entries). CLI `bugyguard_history.pl` adds `--kind`,
  `--repo`, `--task`/`--task-id`, `--dry-run`/`--not-dry-run`,
  `--pass`/`--fail`, `--since`, `--until` and prints filters/scope/pass
  rate/dry-run totals; endpoint `POST /v1/bugyguard/history` accepts body
  fields `kind`, `repo`, `task_id`/`task`, `dry_run`, `pass`/`failed`,
  `since`, `until` and returns `scanned`, `entries`, `filtered_out`,
  `pass_rate`, `filters`, `dry_runs`. Tool version `0.35.0`. Live endpoint
  check (`~/cocolog-bench/bugyguard-history-filter-20261228-033703/`):
  synthetic ledger with 5 valid + 1 invalid entry returned default `ok:
  true`, `version: 0.35.0`, `scanned: 5`, `entries: 5`, `filtered_out: 0`,
  `passed: 2`, `failed: 3`, `pass_rate: 0.4`, `dry_runs: {total: 2, passed:
  1, failed: 1}`, empty/null filters. Kind `repo-task` + `dry_run` + `pass`
  returned scanned 5/entries 1/filtered_out 4, passed 1, pass_rate 1, dry
  runs 1/1/0, recent `[('repo-task','B-1',true)]`; repo `/repo/a` gave
  entries 2/filtered_out 3/pass_rate 0.5/dry runs 1/1/0; combined
  `patch-batch` + `/repo/b` + `B-BATCH` + `dry_run` + `pass: false` gave
  entries 1/filtered_out 4/failed 1/pass_rate 0/dry runs 1/0/1; `since: 200,
  until: 400` gave entries 3/filtered_out 2/passed 1/failed 2; `failed:
  true` gave entries 3/filtered_out 2/failed 3/dry runs 1/0/1 with filter
  `pass: false`. Unit tests cover default scope/rate/dry-run counts, kind,
  repo, task, dry-run, pass/fail, time range, combined filters, filtered
  recent rows, filtered CLI and history.json.
- **Bugyguard campaign review findings and defect metrics (VP-42,
  2026-12-28)**: campaign rows now carry `review_passed`, `review_failed`,
  `review_total` and `review_findings` (review check failures list) in
  addition to verdict/pass; model-only rows report zeros/empty. Task
  summaries aggregate `review_passed_total`, `review_failed_total`,
  `review_total` and sorted unique `review_findings`; totals aggregate
  `review_passed`, `review_failed`, `review_total`, `review_findings`;
  campaign top-level adds `review_metrics` (`passed`, `failed`, `total`,
  `findings`). Baseline per-task deltas add `review_failed_after/before/delta`
  and aggregate deltas include `review_passed`, `review_failed`,
  `review_total`. `campaign.md` prints review passed/failed/finding counts
  and a `Review findings:` list; CLI `bugyguard_bench.pl` prints the review
  metrics line; endpoint `POST /v1/bugyguard/bench` returns `review_metrics`.
  Tool version `0.36.0`. Live endpoint check
  (`~/cocolog-bench/bugyguard-campaign-review-findings-20261228-034207/`): a
  one-repeat campaign with good and bad `double` prompt tasks returned `ok:
  false`, `version: 0.36.0`, `kind: campaign`, total 2/passed 1/failed 1.
  Good row: review accepted, passed 15, failed 0, total 15, findings [];
  bad row: review rejected, passed 4, failed 11, total 15, findings list of
  11 checks (`proof_artifact`, `reported_pass`, ...). Bad summary
  `review_failed_total: 11` with sorted findings matching row; totals
  `review_passed: 19, review_failed: 11, review_total: 30` with findings;
  top-level `review_metrics` identical, `campaign.json` matches, and
  `campaign.md` includes `Review findings:` bullets. Unit tests cover row
  review counts/findings, accepted/failing summaries, totals,
  top-level metrics, baseline delta, markdown findings and CLI output.
- **Bugyguard campaign resume and retry (VP-43, 2026-12-28)**: campaigns
  accept `resume` (spec field or `resume(File)` option / CLI `--resume FILE`)
  pointing to a previous `campaign.json` (since 3.1.0 also to the `rows.jsonl`
  of a campaign that ended before its last task). Every row now records a SHA-256
  `task_hash` of its task spec; rows from the previous campaign are reused
  only when `(index, repeat, arm, kind, name, task_hash)` match (since 3.1.0
  the model and its settings too, so no row of an older campaign is reused), the
  previous row was `accepted` and `pass`, and its artifact directory still
  exists (since 3.1.0 with the row's own artifacts in it).
  Reused rows get `resumed_from` and keep their previous artifact paths
  without creating new run artifacts; missing, failed or changed tasks rerun.
  Campaign JSON and endpoint reply add a `resume` summary (`file`,
  `previous_rows`, `reused`, `rerun`, `total_rows`) or null; `campaign.md`
  adds a resumed line; CLI prints a `resume:` line; missing resume files fail
  preparation. Tool version `0.37.0`. Live endpoint check
  (`~/cocolog-bench/bugyguard-campaign-resume-20261228-034519/`): initial
  good+bad campaign returned `ok: false`, version `0.37.0`, `resume: null`,
  passed 1/failed 1. Resuming with the same tasks returned `ok: false`,
  `resume: {file: first campaign.json, previous_rows: 2, reused: 1,
  rerun: 1, total_rows: 2}`; good row had `resumed_from` first campaign and
  old artifacts, no new `runs/run-1/task-1`; bad row had no `resumed_from`
  and reran under new run dir; markdown had `Resumed from ... reused 1
  row(s), reran 1 row(s)`. Resuming with the bad sheet fixed reused good and
  reran bad -> `ok: true`, passed 2/failed 0, resume reused 1/rerun 1,
  `review_metrics {passed: 30, failed: 0, total: 30, findings: []}`.
  Resuming that all-pass campaign again returned `ok: true`, resume reused
  2/rerun 0, both rows `resumed_from` fixed campaign and no new `runs/`.
  Unit tests cover hashes, resume-all, mixed changed/unchanged, failed-fix
  rerun, missing-file refusal, markdown/CLI output and parser update.
- **Bugyguard NOTDONE board and selection-driven repo task intake (VP-44,
  2026-12-28)**: new `workflow_notdone_run/2`
  (`coding/workflow/notdone.pl`) parses top-level `-`/`*` NOTDONE markdown
  items plus indented continuation lines, assigning each item a 1-based
  `index`, SHA-256 `id`, physical `line`, `lines`, `title` and `text`.
  `action(list)` lists items with optional case-insensitive `query` filter,
  `id`/`index` selector and `limit`; `action(select)` selects by `query`,
  `id` or `index` (failing explicitly when unmatched or when no selector is
  given). Summary/report fields include `file`, `file_exists`, `file_lines`,
  `total`, `matched`, `count`, `items`, `selected`, `error`, `summary.json`;
  missing files return structured failure. Exposed as CLI
  `bugyguard_notdone.pl -- [--repo PATH|--file FILE] [--list|--select]
  [--query TEXT] [--index N] [--id HASH] [--limit N] [--out DIR]` and
  endpoint `POST /v1/bugyguard/notdone`. Repository task specs may now omit
  `objective` and `prompt` when `select` matches a NOTDONE item: the selected
  item text becomes the task objective/prompt supplied to the task bundle
  (with supplied sheets/charter offline), while selection evidence remains in
  `selection.json`/closure/review. Tool version `0.38.0`. Live endpoint check
  (`~/cocolog-bench/bugyguard-notdone-board-20261228-035005/`): board list
  returned `ok: true`, `version: 0.38.0`, `kind: notdone`, file_lines 6,
  total/matched/count 3/3/3 with items indices 1/2/3 at lines 1/4/6, ids and
  summary file; case-insensitive query `DOUBLE` matched 2 items; select by
  query `other` returned item index 3, select by id returned item 1, select
  by index 2 returned the selected double task; unmatched query returned
  `ok: false`, `error: NOTDONE selection was not found`; select without
  selector returned `ok: false`, `error: select requires query, id or
  index`. Endpoint repo task without objective/prompt using `select:
  Selected double task`, supplied double sheets and `dry_run: true` returned
  `ok: true`, `version: 0.38.0`, task_id `B-BOARD-LIVE`, objective and
  selection text containing the item, 1/1 tasks, test pass, target unchanged
  HEAD/clean/file absent, patch file `src/double.py`; review accepted 37/37
  including `selection_artifact`. Unit tests cover board parsing, limits,
  case-insensitive query, select by query/id/index, missing selection,
  missing selector, missing file, CLI list/select/error, and repository task
  selection-derived prompt/objective with review.
- **Bugyguard independent campaign review (VP-45, 2026-12-28)**:
  `workflow_review_run/3` adds mode `campaign` when a run directory has
  `campaign.json`. Checks: `campaign_json`; `campaign_pass` (pass flag,
  totals/passed/failed, accepted count, task_count*repeat=totals);
  `campaign_rows` (`rows.jsonl` equals rows and each row shape/artifact dir/
  accepted-review arithmetic); `campaign_reviews` (per-run `review.json`
  verdict/pass/passed/failed/total/findings agree with row review fields,
  M/skipped rows require zeros/empty and accepted=pass);
  `campaign_summaries` (each task summary index/arm/name/kind/runs/
  passed_runs/pass_at_1/calls/tokens/seconds/avg/review totals/findings
  agree with rows); `campaign_totals` (totals fields, review counts/findings
  and top-level `review_metrics` agree with rows); `campaign_pairs` (E/M
  pass/runs/tokens/time and deltas agree with summaries); `campaign_resume`
  (resume summary file/reused/rerun/total_rows agree with `resumed_from`
  rows); `campaign_artifacts` (`campaign.json`, `campaign.md`, `rows.jsonl`
  present). Tool version `0.39.0`. Live endpoint check
  (`~/cocolog-bench/bugyguard-campaign-review-20261228-035348/`): review of
  a supplied-sheet campaign returned `ok: true`, `version: 0.39.0`, `mode:
  campaign`, `verdict: accepted`, `passed: 9`, `failed: 0`,
  `claimed_pass: true`, all nine campaign checks passed, `review.json`
  written. Tampered `pass: false` campaign copy -> rejected 8/1,
  `claimed_pass: false`, `campaign_pass: false`, finding `campaign_pass...`;
  tampered `totals.calls + 1` copy -> rejected 8/1, `campaign_totals: false`;
  consistent failing campaign review returned `ok: true`, `verdict:
  accepted`, `claimed_pass: false`, `failed: 0`, `campaign_pass: true`,
  `campaign_reviews: true`. Unit tests cover genuine smoke campaign review
  (9 checks), tampered pass flag rejection/restore, inner `review.json`
  tamper rejection/restore, consistent failed campaign acceptance, and pair
  campaign review (`campaign_pairs`/`campaign_reviews`).
- **Bugyguard artifact manifest create/list/verify (VP-46, 2026-12-28)**:
  new `workflow_manifest_run/2` (`coding/workflow/manifest.pl`) inspects an
  artifact directory (`dir`/`run`), computes recursive sorted SHA-256/size
  rows (excluding the manifest file itself and, since 3.1.0, git's index
  `.git/index`; also since 3.1.0 of every byte of a file, with links and pipes
  as rows of their own, so a manifest of an earlier version over binary files,
  non-ASCII files or links, or of a dry run, has to be made again; a `create`
  does not write over the `manifest.json` of another program) and supports
  `action(list)`
  (current files without writing a manifest), `action(create)` (writes
  `manifest.json` at `<dir>/manifest.json` or custom `manifest(File)` with
  tool/kind/version/root/created/algorithm/file_count/total_bytes/files),
  and `action(verify)` (compares directory against manifest, reporting
  `verified`, `missing`, `changed`, `extra` counts and path lists; pass
  fails explicitly on changed/missing/extra/missing/invalid manifest).
  Writes `summary.json` when `out(Dir)` is set; missing dir/action errors
  return structured failure. Exposed as CLI `bugyguard_manifest.pl --
  [--run DIR|--dir DIR] [--manifest FILE] [--create|--verify|--list]
  [--out DIR]` and endpoint `POST /v1/bugyguard/manifest`. Tool version
  `0.40.0`. Live endpoint check
  (`~/cocolog-bench/bugyguard-manifest-20261228-035615/`): list returned
  `ok: true`, `version: 0.40.0`, `kind: manifest`, action list, file_count
  2/total_bytes 14, `manifest_exists: false`, rows `a.txt` (6 bytes, 64-char
  sha) and `sub/b.json` (8 bytes); create returned `ok: true`,
  `manifest_exists: true`, wrote `run/manifest.json` (algorithm sha256,
  2 files, 14 bytes) and summary artifact; verify unmodified returned
  `ok: true`, verified 2/missing 0/changed 0/extra 0; changed `a.txt`
  returned `ok: false`, verified 1/changed 1, changed_files `['a.txt']`,
  error `manifest verification failed: 0 missing, 1 changed, 0 extra`;
  deleted `sub/b.json` returned `ok: false`, missing 1,
  missing_files `['sub/b.json']`; extra file returned `ok: false`, extra 1,
  extra_files `['extra.txt']`, verified 2; missing manifest path returned
  `ok: false`, manifest_exists false, error `manifest does not exist`.
  Unit tests cover list/create/verify, manifest JSON rows, summary artifact,
  changed/missing/extra detection and restore, missing manifest, default
  path self-exclusion, and CLI create/verify/tamper exit statuses.
- **Bugyguard manifest verification in independent review (VP-47,
  2026-12-28)**: manifest scanning/verification supports `ignore(Files)` /
  CLI `--ignore PATH` / endpoint `ignore` list (relative paths excluded from
  both current scan and manifest rows; summary/response expose `ignored`).
  `workflow_review_run/3` now checks `<run>/manifest.json` when present:
  adds `manifest_artifact` running manifest verification with
  `ignore(['review.json'])`, passing when the artifact matches (review's own
  `review.json` ignored) and failing with the manifest mismatch detail
  otherwise; runs without a manifest keep the existing check set unchanged.
  Tool version `0.41.0`. Live endpoint check
  (`~/cocolog-bench/bugyguard-manifest-review-20261228-035855/`): a supplied
  campaign was reviewed, manifest created (`ok: true`, `version: 0.41.0`,
  22 files), campaign review accepted 10/10 including `manifest_artifact`
  (alongside `campaign_pass`/`campaign_totals`); manifest verify ignoring
  `review.json` returned `ok: true`, verified 22/missing 0/changed 0/extra 0,
  `ignored: ['review.json']`. Adding `notes.txt` made review reject 9/1 with
  `manifest_artifact: false` (`0 missing, 0 changed, 1 extra`), while other
  campaign checks passed; verify ignoring `review.json` reported `ok: false`,
  extra 1, `extra_files: ['notes.txt']`; verify ignoring both
  `review.json`/`notes.txt` returned `ok: true`, verified 22/extra 0; removing
  `notes.txt` restored review accepted 10/10 with `manifest_artifact: true`.
  Unit tests cover verify ignore paths, manifest-less review unchanged,
  manifest review acceptance, extra-file rejection, and restore acceptance.
- **Bugyguard NOTDONE board id/index selection in repository tasks (VP-48,
  2026-12-28)**: repository task specs accept `select_id` (board SHA-256 id)
  and `select_index` (1-based board item number) in addition to substring
  `select`/`notdone_select`; `notdone.pl` exposes pure
  `ndr_select_item/3`, and repository tasks resolve selectors through
  `rt_select_notdone_selector/3`, recording selection evidence with
  `id`, `index`, `title`, `line`, `lines`, `text` and a nonempty query
  descriptor (`id:<hash>` / `index:<n>`) while still supporting prompt/
  objective fallback from the selected item. Missing/corrupt selectors fail
  with `NOTDONE selection was not found`. Tool version `0.42.0`. Live
  endpoint check
  (`~/cocolog-bench/bugyguard-notdone-selectors-20261228-040053/`): board
  list returned three items with ids; `POST /v1/bugyguard/task` with
  `select_id` of item 2 (no objective/prompt), supplied double sheets and
  `dry_run: true` returned `ok: true`, `version: 0.42.0`, `kind: repo-task`,
  selection id matching item 2/index 2/query `id:<hash>`/matched true,
  objective containing Selected double task, 1/1 tasks, test pass,
  target_unchanged true, review accepted 37/37 with `selection_artifact`.
  `select_index: 3` returned `ok: true`, selection id matching item 3/index
  3/query `index:3`, objective containing Other task, test pass and review
  accepted 37/37. Missing `select_id: deadbeef` returned `ok: false`,
  error `NOTDONE selection was not found`, target HEAD unchanged, clean and
  file absent. Unit tests cover select_id/select_index fallback tasks,
  selection metadata, review acceptance and missing select_id failure.
- **Bugyguard regression corpus replay (VP-49, 2026-12-28)**:
  `workflow_regressions_run/2` adds `action(replay)` with `repo(Path)` target
  (required existing directory), optional `task_id`, `limit`, and
  `timeout_ms` (default 120000). Matching stored commands are executed from
  the repository directory via `(cd Repo && Cmd) 2>&1` (since 3.1.0 from the
  directory below it where the check ran, `dir` of the record, and all of them
  unless a limit is given); each replay row
  records repo/task/command/expect_exit/exit/pass/log_tail/ts/revision/
  source_run, and summary/report expose `timeout_ms`, `replayed`,
  `replay_passed`, `replay_failed`, `replay` rows; overall pass requires all
  replayed commands to match expected exit (no match in a store that exists
  passes with zero rows; since 3.1.0 a store that does not exist is an error).
  Missing repo/path produce explicit errors. CLI
  `bugyguard_regressions.pl` adds `--replay` and `--timeout-ms N`, prints
  replay counts/rows and exits 1 on unmatched replays; endpoint
  `POST /v1/bugyguard/regressions` accepts action `replay` plus `repo`,
  `task_id`, `limit`, `timeout_ms` and returns replay fields. Tool version
  `0.43.0`. Live endpoint check
  (`~/cocolog-bench/bugyguard-regressions-replay-20261228-040407/`):
  replay B-OK (passing `print(123)` + failing exit 4 command) returned
  `ok: false`, `version: 0.43.0`, `kind: regressions`, action replay,
  matched 2/replayed 2/passed 1/failed 1, timeout_ms 120000, rows with
  expect 0/exit 0/pass true and expect 0/exit 4/pass false, summary file
  written. Replay B-EXP (`sys.exit(3)`, expect 3) returned `ok: true`,
  replayed 1/passed 1/failed 0, row expect 3/exit 3/pass true. Stats remained
  intact (entries 3, replayed 0); replay without repo returned `ok: false`,
  error `replay requires repo path`; missing repo directory returned
  `ok: false`, error `replay repository directory does not exist`. Unit
  tests cover replay failure/pass, expected nonzero exit, limit, no-match,
  summary artifact, missing repo/dir validation, and CLI replay/tampered
  exit statuses.
- **Bugyguard review manifest sealing (VP-50, 2026-12-28)**:
  `workflow_review_run/3` accepts `manifest(true)` (CLI `--manifest`,
  endpoint `manifest: true`). After writing `review.json` (or custom
  `out_file`), it creates/refreshes `<run>/manifest.json` over the run
  directory so the manifest seals the review output (since 3.1.0 only for a run
  that the review accepts); the review quality
  and endpoint reply expose `manifest_created`, `manifest_file` and
  `manifest_file_count`, and CLI prints `manifest: ... files=N`. Existing
  runs without `manifest(true)` do not create a manifest and keep their
  check sets; works for all review modes including campaign. Tool version
  `0.44.0`. Live endpoint check
  (`~/cocolog-bench/bugyguard-review-seal-20261228-040553/`): reviewing a
  campaign with `manifest: true` returned `ok: true`, `version: 0.44.0`,
  `mode: campaign`, `verdict: accepted`, passed 9/failed 0,
  `manifest_created: true`, `manifest_file` written with 23 files including
  `review.json`; manifest verify returned `ok: true`, manifest_exists true,
  verified 23/missing 0/changed 0/extra 0. Re-reviewing with
  `manifest: true` returned accepted passed 10 (including
  `manifest_artifact` from the existing manifest), manifest refreshed at 23
  files, and verify again returned verified 23/missing 0/changed 0/extra 0.
  Unit tests cover review `manifest(true)` accepted/created fields,
  review.json inclusion, sealed manifest verification, and CLI `--manifest`
  output.
- **Bugyguard campaign task filters (VP-51, 2026-12-28)**: campaigns accept
  `only` and `skip` task-name filters (list or comma-separated string in the
  spec, `only(List)`/`skip(List)` workflow options, CLI `--only NAMES` /
  `--skip NAMES`, endpoint arrays/strings). Filtering happens after pair
  expansion using the preserved original expanded task index (numbered
  entries), so summaries/rows keep original indices and resume matching by
  index still reuses unchanged accepted rows. Campaign JSON/endpoint expose
  `filters: {only: [...], skip: [...]}`, markdown/CLI print filter context,
  and an empty filtered task list fails explicitly with `campaign has no
  tasks after only/skip filter`. Tool version `0.45.0`. Live endpoint check
  (`~/cocolog-bench/bugyguard-campaign-filters-20261228-041937/`): full
  two-task campaign returned `ok: true`, `version: 0.45.0`, task_count 2,
  total_tasks 2, passed 2, filters empty, rows double(index 1) and
  is_positive(index 2). `only: ['is_positive']` + `resume` full campaign
  returned `ok: true`, task_count 1/total_tasks 1/passed 1, filters only
  `['is_positive']`, resume previous_rows 2/reused 1/rerun 0/total_rows 1,
  row is_positive(index 2, resumed_from full campaign), summary index 2/runs
  1, and review endpoint accepted 9/9. `skip: ['double']` returned
  `ok: true`, task_count 1/total 1, row is_positive(index 2), filters skip
  `['double']`. `only: ['double'], skip: ['double']` returned `ok: false`,
  error `campaign has no tasks after only/skip filter`. Unit tests cover
  only/skip filters, preserved indices, filtered review, resume with only,
  empty-filter refusal, CLI `--only` execution/output/closure, and parser
  support.
- **Bugyguard campaign fail-fast execution (VP-52, 2026-12-28)**: campaigns
  accept `fail_fast` (`fail_fast: true` spec field, workflow
  `fail_fast(true)`, CLI `--fail-fast`, endpoint boolean). When enabled, the
  runner stops after the first rejected task row, stops remaining tasks and
  repeats, records `fail_fast` and `stopped_early` flags and
  `expected_tasks = task_count * repeat`; `total_tasks` is the actual rows
  run, and task summaries include zero-run/empty summaries for unrun tasks.
  CLI prints `fail_fast: true stopped_early=...`; endpoint returns
  `fail_fast`, `stopped_early`, `expected_tasks`. Independent campaign review
  accepts stopped campaigns when `stopped_early` implies `fail_fast`, last row
  is rejected, rows are fewer than expected, and unrun summaries have zero
  runs/counts/empty findings (`campaign_pass`/`campaign_summaries`/
  `campaign_totals`); default fail-fast off behavior unchanged. Tool version
  `0.46.0`. Live endpoint check
  (`~/cocolog-bench/bugyguard-campaign-fail-fast-20261228-042257/`): a
  repeat-2 bad+good suite with `fail_fast: true` returned `ok: false`,
  `version: 0.46.0`, `kind: campaign`, task_count 2, expected_tasks 4,
  total_tasks 1, passed 0/failed 1, fail_fast true, stopped_early true,
  rows `[bad_double idx1 repeat1 accepted false]`, summaries bad(index1,
  runs1/passed0) and double(index2, runs0/passed0/pass_at_1 false/calls0);
  review endpoint accepted 9/9 with `claimed_pass: false`, `campaign_pass`,
  `campaign_summaries`, `campaign_totals`, `campaign_rows` all passed.
  Same bad+good suite repeat-1 without fail_fast returned `ok: false`,
  task_count 2/expected 2/total 2/passed 1/failed 1, fail_fast false,
  stopped_early false, rows bad(index1 false) and double(index2 true);
  summaries both runs1. Unit tests cover fail-fast stop/flags/summaries/
  review, default non-fail-fast two rows, and CLI parser --fail-fast.
- **Bugyguard history ledger clear with filters and backup (VP-53,
  2026-12-28)**: `workflow_history_run/2` accepts `action(stats)` (default)
  and `action(clear)`: clear applies the existing kind/repo/task/dry_run/
  pass/since/until filters to valid JSONL entries, removes matching entries,
  keeps the original file as `<file>.bak` (since 3.1.0, or the first free one
  of `<file>.bak.1`, `<file>.bak.2` and so on), preserves non-matching valid
  entries and invalid lines, and reports `action`, `removed`, `remaining`
  (valid entries left), `remaining_lines`, and `backup_path`; no matches is
  a no-op with empty backup, and missing files clear as empty. Summary
  artifact/response carry the same fields. CLI `bugyguard_history.pl` adds
  `--action stats|clear`, `--stats`, `--clear` and prints
  `action: ... removed=... remaining=... remaining_lines=... backup=...`;
  endpoint `POST /v1/bugyguard/history` accepts `action` and returns
  `action/removed/remaining/remaining_lines/backup_path`. Tool version
  `0.47.0`. Live endpoint check
  (`~/cocolog-bench/bugyguard-history-clear-20261228-042646/`): synthetic
  5-valid + 1-invalid store cleared with `action: clear, kind: prompt`
  returned `ok: true`, `version: 0.47.0`, `kind: history`, entries 2,
  invalid 1, removed 2, remaining 3, remaining_lines 4, backup_path
  `history.jsonl.bak`, original backup 6 lines, rewritten store 4 lines,
  summary `history.json` written. Subsequent stats returned entries 3,
  invalid 1, removed 0, remaining 3, passed 1/failed 2, dry_runs 2/1/1.
  Repeating clear on prompt returned `ok: true`, removed 0, remaining 3,
  remaining_lines 4, empty backup; clearing a missing file returned
  `ok: true`, file_exists false, removed 0, backup empty. Unit tests cover
  filtered clear/counts/backup/original lines/invalid preservation, stats
  after clear, no-match no-op, missing-file no-op, CLI clear output/artifact.
- **Bugyguard automatic artifact manifests for workflows (VP-54,
  2026-12-28)**: repository tasks, patch apply, patch batch and campaigns
  accept `manifest: true` in the spec/body (or `manifest(true)` workflow
  option). A shared `workflow_manifest_attach/5` runs after the workflow
  finishes all artifacts (including review-gate closures) and creates
  `<out>/manifest.json` over the output directory; the final report quality
  gets `manifest: {created, file, file_count}`. Endpoint routes for task,
  apply, batch and bench return top-level `manifest`; CLIs task/apply/batch/
  bench print `manifest: file=... files=N`. Review detects the manifest and
  adds `manifest_artifact` (review.json ignored). Prompt/bundle runs remain
  sealable via `review --manifest`. Tool version `0.48.0`. Live endpoint
  check (`~/cocolog-bench/bugyguard-workflow-manifest-20261228-043024/`):
  repo task dry-run with `manifest: true` returned `ok: true`, `version:
  0.48.0`, `kind: repo-task`, top-level and quality manifest created true,
  file exists with 60 files; review accepted 38/38 with `manifest_artifact:
  true`. Apply dry-run with `manifest: true` returned `ok: true`, version
  `0.48.0`, `kind: patch-apply`, manifest created true/40 files, target HEAD
  unchanged/clean; review accepted 16/16 with `manifest_artifact: true`.
  Campaign `manifest: true` returned `ok: true`, version `0.48.0`, `kind:
  campaign`, manifest created true/22 files; manifest verify returned `ok:
  true`, verified 22/missing 0/changed 0/extra 0; review accepted 10/10 with
  `manifest_artifact: true`. Unit tests cover repo task manifest, apply
  manifest/review check, batch dry-run manifest/review check, campaign
  option manifest/review check.
- **Bugyguard campaign minimum pass-rate gate (VP-55, 2026-12-28)**:
  campaigns accept `min_pass_rate` (number 0..1, default 1; spec field,
  workflow option `min_pass_rate(R)`, CLI `--min-pass-rate R`, endpoint
  field). Results report `pass_rate = round(passed/total, 4)` and
  `min_pass_rate`; campaign pass is true when not stopped early and
  `pass_rate >= min_pass_rate` (default preserves all-rows-accepted behavior;
  a fail-fast stopped campaign always fails). Invalid values fail explicitly
  with `min_pass_rate must be a number between 0 and 1`. Markdown header,
  CLI `gate: pass_rate=... min_pass_rate=...` line and campaign history
  record carry the rates; endpoint returns top-level `pass_rate`/
  `min_pass_rate`. Independent campaign review (`campaign_pass`) recomputes
  the rate and validates pass/gate agreement (legacy campaigns missing the
  fields default to rate from rows and min 1). Tool version `0.49.0`. Live
  endpoint check
  (`~/cocolog-bench/bugyguard-campaign-pass-rate-20261228-043512/`):
  `bad_double`+`double` supplied-sheet campaign with `min_pass_rate: 0.5`
  returned `ok: true`, `version: 0.49.0`, `kind: campaign`, passed 1/failed
  1, pass_rate 0.5, min_pass_rate 0.5; review accepted 9/9 with
  `claimed_pass: true` and `campaign_pass` passed. Same tasks with
  `min_pass_rate: 0.75` returned `ok: false`, pass_rate 0.5, min_pass_rate
  0.75; review accepted 9/9 with `claimed_pass: false` and `campaign_pass`
  passed. `min_pass_rate: 1.5` returned `ok: false`, error `min_pass_rate
  must be a number between 0 and 1`. Unit tests cover default rate fields,
  threshold met/unmet counts and review, markdown gate, tampered min rate
  rejection, invalid spec refusal, CLI `--min-pass-rate` exit 0/1 plus gate
  output, and parser option.
- **Bugyguard campaign resume manifest verification (VP-56, 2026-12-28)**:
  campaign resume checks the sibling `<resume-dir>/manifest.json` when
  present before reusing any row: verifies it with `review.json` ignored and
  records `resume` fields `manifest`, `manifest_status`
  (`verified`/`missing`/`failed`), `manifest_error` and
  `manifest_file_count`. Verified manifests allow reuse, missing manifests
  preserve legacy artifact-directory reuse, and failed manifests force every
  row to rerun with no `resumed_from` marker. CLI resume output prints
  `manifest_status=...` plus `resume_manifest_error: ...` when failed;
  markdown reports the resume manifest; independent campaign review
  (`campaign_resume`) validates the new fields/counts, re-verifies the
  previous manifest for `verified` rows, and rejects forged verified status
  when the previous manifest fails verification. Tool version `0.50.0`. Live
  endpoint check
  (`~/cocolog-bench/bugyguard-campaign-resume-manifest-20261228-043921/`):
  sealed campaign manifest created true/22 files, review accepted 10/10;
  resume from it returned `ok: true`, `version: 0.50.0`, reused 1/rerun 0,
  `manifest_status: verified`, `manifest_file_count: 22`, manifest_error '',
  row `resumed_from` set, review accepted 10/10 with `campaign_resume`
  passed. After tampering one old artifact, resume returned `ok: true`,
  version `0.50.0`, reused 0/rerun 1, `manifest_status: failed`,
  manifest_error `manifest verification failed: 0 missing, 1 changed, 0
  extra`, row without `resumed_from`; review accepted 10/10 with
  `campaign_resume` passed. Unit tests cover verified manifest reuse/report/
  review, tampered artifact rerun, failed manifest review acceptance, forged
  verified status rejection, and CLI manifest_status output.
- **Bugyguard regression corpus export/import transfer (VP-57,
  2026-12-28)**: `workflow_regressions_run/2` adds `action(export)` and
  `action(import)`. Export writes filtered matching records (repo/task_id,
  all matches) as JSONL to `export_file` and reports `export_file`,
  `export_exists`, `exported` (explicit error without/if write fails).
  Import reads `import_file` JSONL, validates non-empty string repo/task_id/
  command and optional integer expect_exit atomically, dedupes by
  `(repo, task_id, command, expect_exit)` (since 3.1.0 by `dir` too) against
  existing rows and within the file, appends new records preserving existing
  bytes, saves `<file>.bak` (since 3.1.0, or the first free `<file>.bak.N`)
  before changing an existing store, and reports `import_file`,
  `import_exists`, `import_scanned`, `imported`, `import_duplicates`,
  `remaining`; repeating the same import is a no-op with empty backup.
  Invalid JSON/records, missing file and missing option fail explicitly
  without touching the store. CLI `bugyguard_regressions.pl` adds
  `--action export|import`, `--export`, `--import`, `--export-file FILE`,
  `--import-file FILE` and prints export/import summary lines; endpoint
  `POST /v1/bugyguard/regressions` accepts the new action/files and returns
  the new fields. Tool version `0.51.0`. Live endpoint check
  (`~/cocolog-bench/bugyguard-regressions-transfer-20261228-044448/`):
  export repo `/repo/a` returned `ok: true`, `version: 0.51.0`, action
  export, matched 2/exported 2, export_exists true, 2-line JSONL. Import of
  4 lines (1 existing duplicate + 2 distinct new + 1 duplicate-in-file)
  returned `ok: true`, scanned 4/imported 2/duplicates 2, entries 3 to
  remaining 5, backup `store.jsonl.bak` with 3 original lines, store 5
  lines; repeating import returned imported 0/duplicates 4/remaining 5 with
  empty backup; stats after returned entries 5/invalid 0/matched 5; export
  all returned exported 5/5 lines. Invalid JSON import returned `ok: false`
  with error containing `import file contains invalid JSON records`. Unit
  tests cover export filtering/counts/JSONL/errors, import create/idempotent/
  duplicate-in-file/append/backup/counts/export-all, invalid JSON/missing
  fields/missing file/missing option leave store intact, and CLI export/
  import output and summary artifacts.
- **Bugyguard artifact manifest diff against base (VP-58, 2026-12-28)**:
  `workflow_manifest_run/2` adds `action(diff)` with `base(File)` or
  `base(Dir)` (`base_manifest` alias; CLI `--diff --base FILE`; endpoint
  `base`/`base_manifest`). It validates the base manifest fields, scans the
  current directory excluding the current manifest and `ignore(Files)`, and
  reports `base`, `base_exists`, `base_file_count`, `base_total_bytes`,
  `file_count`/`total_bytes` (current), `added`, `removed`, `changed`,
  `unchanged`, `identical`, and `added_files`/`removed_files`/`changed_files`
  alongside existing `verified`/`missing`/`changed`/`extra` and path-list
  aliases. Diff passes when the base is valid even with differences
  (`identical: false`), and fails explicitly for missing base option, missing
  base manifest, unreadable JSON or malformed base fields; a base directory
  resolves to `<dir>/manifest.json`. CLI prints base/diff lines and diff path
  lists; endpoint returns all fields. Tool version `0.52.0`. Live endpoint
  check (`~/cocolog-bench/bugyguard-manifest-diff-20261228-044838/`): base
  create returned `ok: true`, `version: 0.52.0`, file_count 3/total_bytes 14;
  after changing one file, removing one and adding one, diff returned
  `ok: true`, `action: diff`, base_exists true, base 3 files/14 bytes,
  current 3 files/15 bytes, added 1/removed 1/changed 1/unchanged 1,
  identical false, added_files `['added.txt']`, removed_files
  `['remove.txt']`, changed_files `['change.txt']`, error ''. Identical diff
  returned `ok: true`, identical true, added/removed/changed 0, unchanged 3,
  empty path lists. Missing base returned `ok: false`, base_exists false,
  identical false, error `base manifest does not exist`; no base option
  returned `ok: false`, error `diff requires base manifest`; unreadable base
  returned `ok: false`, base_exists true, identical false, error `base
  manifest is not readable JSON`. Unit tests cover diff counts/metadata/path
  lists/summary artifact, identical diff, base directory, ignore filtering,
  missing/unreadable/no base failures, and CLI diff success/error outputs.
- **Bugyguard history ledger raw listing and filtered export (VP-59,
  2026-12-28)**: `workflow_history_run/2` adds `action(list)` and
  `action(export)`. List returns matching valid raw entries in `records`
  (limited by `limit`, default 10/cap 1000, input order) with all filter
  semantics preserved. Export writes all matching valid entries (ignoring
  limit) as canonical JSONL to `export_file`, reports `export_file`,
  `export_exists`, `exported` and fails explicitly when `export_file` is
  missing or unwritable; missing history exports an empty JSONL. Summary
  artifact/response carry `records`, `export_file`, `export_exists`,
  `exported` for every action. CLI `bugyguard_history.pl` adds
  `--action list|export`, `--list`, `--export`, `--export-file FILE`, prints
  `export: file=... exists=... exported=...` and `record: <json>` lines;
  endpoint `POST /v1/bugyguard/history` accepts `export_file` and returns the
  new fields. Tool version `0.53.0`. Live endpoint check
  (`~/cocolog-bench/bugyguard-history-export-20261228-045141/`): 4 valid +
  1 invalid store; list `kind: prompt` returned `ok: true`, `version:
  0.53.0`, action list, entries 2, invalid 1, 2 records double/triple; list
  `limit: 1` returned entries 4, 1 record. Export `pass: false` returned
  `ok: true`, entries 2, exported 2, export_exists true, 2-line JSONL; export
  all returned entries 4/exported 4/4 lines; export without `export_file`
  returned `ok: false` with error containing `export requires export_file`.
  Unit tests cover filtered raw listing/limit, filtered/all/one-kind export,
  failed-entry export JSONL, missing store empty export, missing export_file
  error, and CLI list/export output and summary files.
- **Bugyguard hardening: synthetic multi-file repo E2E and endpoint predicate
  collision fix (VP-60, 2026-12-28)**: fixed the full endpoint test suite and
  portable tool lookup (`coding/endpoint/tools/checks.sh`, `look.sh`,
  `run-httpd.sh`, `run-tests.sh` find cocolog from explicit env, sibling
  checkout, Projects/GitHub checkout, or PATH; library path follows the found
  binary). Fixed a critical Cocolog import-name collision: review.pl's
  private `rv_*` helpers shadowed `reason.pl`'s `rv_trim/2`, breaking live
  restatement whenever the endpoint loaded workflow review; all review
  helpers now use `wrv_*`. Added `test/workflow.pl` `hardening` section with
  a Python `calc` package that the test itself makes (src/calc, one module with a
  two-line function, and a unittest suite):
  two generated modules from supplied sheets, review-gated commit, seeded
  regression corpus load/replay, auto manifest, closure/review validation, and a
  failing change that rolls back leaving HEAD/tree untouched. Tool version
  `0.54.0`.
  Verification: `test/workflow.pl` GREEN; full `coding/endpoint/test.pl` GREEN
  (0 failures, 2 environment SKIPs); live endpoint check
  (`~/cocolog-bench/bugyguard-hardening-20261228-050650/`): task returned
  `ok: true`, `version: 0.54.0`, tasks_completed 2, test_pass true,
  acceptance_pass true, git_committed true, review gate accepted 52/0,
  regressions loaded 1/added 1/recorded 0, manifest created 56 files; review
  accepted 53/0 with `review_gate_artifact`/`manifest_artifact`/
  `regressions_artifact` passed; manifest verify `ok: true` verified 55;
  regression replay `ok: true` 1/1; failing task `ok: false`, rolled_back
  true, git_committed false, new file absent, HEAD unchanged and repo clean.
- **Bugyguard default-model free-form live validation (VP-61,
  2026-12-28)**: rechecked a free-form prompt with the default
  `bonsai-9b-q2` backend through `POST /v1/bugyguard/code` (method derive,
  no supplied sheets, repairs 2, cache off): `Write a Python function
  is_even that takes an integer n and returns true when n is even, false
  otherwise.` returned `ok: true`, `version: 0.54.0`, method derive,
  knowledge_source model, 2 model calls (2,288 prompt + 1,285 completion
  tokens, 33.19 model seconds; 33.22 s total), proof/execution/workspace/
  test all true, generated `is_even.py` and passed external Python checks
  for 2->true, 3->false, 0->true, -4->true, -5->false. Evidence:
  `~/cocolog-bench/bugyguard-default-model-20261228-050948/`.
- **Bugyguard repeated E-vs-M benchmark and recovery proof (VP-62,
  2026-12-28)**: ran a repeated live E-vs-M campaign with default
  `bonsai-9b-q2` over three prompts (`is_even`, `square`, `double`), method
  derive (no supplied sheets, repairs 2, cache false), repeat 2, review on,
  manifest on: 12/12 rows passed (E 6/6 accepted, M 6/6), campaign pass_rate
  1, independent review accepted 10/10, manifest sealed. E rows had
  knowledge_source model, reasoning proof/execution/workspace/test true and
  29/29, 29/29, 31/31 cases; M rows were direct model code with 1/1 test
  case. Pair deltas (M-E, negative = E more) were: is_even calls -4,
  prompt_tokens -7820, completion_tokens -2554, model_seconds -71.169;
  square calls -6, prompt -9422, completion -2450, model -221.729;
  double calls -2, prompt -4628, completion -753, model -95.452. Total
  tokens 22,250 prompt + 8,919 completion, 467.4 s wall (repeat-2 rows hit
  the endpoint reply cache for model outputs and reported 0 tokens on those
  rows). Honest result: on these tiny tasks E costs more model work than M
  but supplies compiler-generated code, proof/execution/edge evidence and
  review artifacts. NO FAIR COMPARISON, AND NO REPEAT: the second repeat was the
  first one's replies again, from the reply cache, so there are 3 samples for
  each arm (E 3/3, M 3/3) and not 6. The definition of `double` stood in arm
  E's prompt as an example, and arm E's model seconds were the time of its whole
  first stage, its own search included. Since 3.1.0 a campaign runs with the
  reply cache off. Evidence:
  `~/cocolog-bench/bugyguard-evm-repeated-20261228-051352/`. Also ran
  failure/interruption/resume and tamper-recovery live evidence
  (`~/cocolog-bench/bugyguard-recovery-20261228-052207/`): initial sealed
  campaign with one good+one bad task failed 1 passed/1 failed, review
  accepted 10/10 consistent failure; resume after fixing bad task reused 1
  unchanged row and reran 1, `manifest_status: verified`, manifest 37 files,
  review accepted 10/10 with campaign_resume passed; after tampering one old
  artifact, resume reused 0 and reran 2, `manifest_status: failed`,
  manifest_error `manifest verification failed: 0 missing, 1 changed, 0
  extra`, no resumed_from rows, review accepted 10/10 with campaign_resume
  passed. Limits and scope decision documented below; tool version remains
  `0.54.0`.
- **Bugyguard E-vs-M programming task bank (VP-63, 2026-12-28)**: added
  `coding/workflow/suites/evm_tasks.json` with **28 curated programming
  tasks** graded **6 easy, 8 medium, 8 hard, 6 expert** (categories
  arithmetic, boolean, comparison, number_theory, bitwise, geometry, logic,
  strings, lists), each with an E prompt, explicit M prompt, 4–8 executable
  Python assertions, and a reference implementation. (This is version 1 of the
  bank. Since 3.1.0 it is version 2: one task text for both arms, 4 to 12 test
  entries for a function, 30 and 48 for the two master classes of VP-64. Results
  of version 1 cannot be compared with results of version 2.) Added
  `coding/workflow/bench_suite.pl` (`workflow_bench_suite_run/2`): `list`
  filters by difficulty/category/id/limit and reports total/matched/selected;
  `export` writes `<out>/suite.json` (pair tasks with `method: derive`,
  repairs, `solution.py` path, `m_prompt`, generated `test_cmd`, review/cache/
  manifest settings), `<out>/tests/<id>.py` and `<out>/summary.json`;
  `validate` runs every selected task's reference implementation against its
  generated test script. Added CLI `coding/workflow/bugyguard_suite.pl`
  (`--action list|export|validate`, `--difficulty`, `--category`, `--id`,
  `--limit`, `--name`, `--repeat`, `--repairs`, `--out`) and endpoint
  `POST /v1/bugyguard/suite`. Tool version `0.55.0`. Live endpoint check
  (`~/cocolog-bench/bugyguard-suite-20261228-053634/`): list returned
  `ok: true`, version `0.55.0`, total/matched/selected 28, 28 task rows;
  validate returned validated 28/failed 0; export all returned exported 28
  with 28 test scripts copied to `full-suite/`; export sample limit 2 returned
  double/square pair suite; running that sample through
  `/v1/bugyguard/bench` with default `bonsai-9b-q2` yielded 3/4 passed
  (M double/square pass, E square pass with 34/34 cases; E double failed
  proof/execution because the model sheet invented int_overflow examples at
  32-bit bounds for the unbounded int formula, a real model-fact reliability
  failure; review accepted the consistent failed campaign 10/10). Unit tests
  cover bank listing/filters/distribution/unique ids, all-reference
  validation (28/28), hard-suite export/JSON/test script compilation, and
  CLI list/export/validate outputs.
- **Bugyguard master-level tasks and E-fact reliability guidance (VP-64,
  2026-12-28)**: expanded `coding/workflow/suites/evm_tasks.json` from 28
  to **30 tasks** with difficulty **master** and two comprehensive tasks:
  `btree_master` (BTree minimum-degree t class with CLRS insert/delete,
  duplicate/missing handling, sorted keys, height, level-order `to_levels`,
  and full invariant `validate()`; 28 assertions covering t=2/t=3, split,
  borrow, merge, delete and empty tree) and `mvcc_acid` (MVCCStore with
  snapshot isolation, transactions, atomic commit/rollback, write-write
  conflict detection returning False with no partial writes, copy snapshot,
  version counter and restore into a new store; 43 assertions). Added
  `master` to bench_suite difficulty filters, CLI/endpoint docs and tests
  (distribution now 6 easy, 8 medium, 8 hard, 6 expert, 2 master). Added
  explicit input ranges to task-bank prompts and strengthened plan/derive/
  test-repair prompts against invented 32-bit bounds and contradictory
  `int_overflow` examples: tasks stating bounds must emit min/max or RANGE;
  unbounded ints use the full 64-bit range and include any overflow examples
  at its ends. Tool version `0.56.0`. Live endpoint check
  (`~/cocolog-bench/bugyguard-master-suite-20261228-060121/`): list
  difficulty master returned total 30/matched 2/selected 2 with
  `btree_master` (data_structures, 28 tests) and `mvcc_acid` (databases, 43
  tests); validate returned validated 30/failed 0 including both master
  references; export master returned exported 2 pair tasks. Honest
  reliability note (`~/cocolog-bench/bugyguard-suite-reliability-20261228-055713/`):
  after adding explicit `Input range` text, a live default-model E `double`
  still failed at 64-bit edge `int_overflow` because the model omitted the
  declared min/max; the refined prompt guidance now covers both bounded and
  unbounded overflow cases, and full bank benchmark runs remain the next
  validation step. Unit tests cover 30-task distribution/unique ids, 30/30
  reference validation, master filter/export/test scripts compile, and
  existing CLI/export paths.
- **Bugyguard benchmark suite report and analysis (VP-65, 2026-12-28)**:
  `workflow_bench_suite_run/2` adds `action(report)` with `campaign(File)` /
  `campaign_file(File)` (CLI `--action report --campaign FILE`, endpoint
  `campaign`/`campaign_file`). It joins campaign rows to the 30-task bank,
  reports `campaign_name`, `campaign_pass`, `report_rows`, E/M run/pass/
  accepted counts and pass rates, per-difficulty and per-category E/M
  metrics with M-E deltas, per-task stats, failure rows with review findings,
  and unmatched task names; writes `<out>/report.json` and `<out>/report.md`
  plus `summary.json`. CLI prints `campaign:`, `report:`, `difficulty:`,
  `category:`, `report_task:` and `failure:` lines; endpoint returns the
  report fields/files. Tool version `0.57.0`. Live endpoint check
  (`~/cocolog-bench/bugyguard-suite-report-20261228-060811/`): reporting the
  VP-62 sealed campaign (`evm-repeated-vp62`) returned `ok: true`, version
  `0.57.0`, rows 12, E 6/6 pass rate 1, M 6/6 pass rate 1, failures 0,
  difficulty easy E 6/6/M 6/6 with delta 0, report.json/report.md generated.
  (These are the rows of VP-62: 3 samples an arm, each counted twice, and no
  fair comparison. Since 3.1.0 a rate of the report is the accepted rows over
  the rows in which the model answered.)
  Reporting the VP-63 sample campaign (`suite-live-sample`) returned `ok:
  true`, rows 4, E 1/2 pass rate 0.5, M 2/2 pass rate 1, failures 1 (E
  `double` rejected with 11 review findings), difficulty easy E 1/2/M 2/2
  delta 0.5, report JSON/markdown generated. Unit tests cover synthetic
  campaign report summary/counts, ordered difficulty/category/task rows,
  failure row/findings, unmatched absence, report files/summary, and CLI
  report output/report files.
- **Bugyguard benchmark suite end-to-end run action (VP-66, 2026-12-28)**:
  `workflow_bench_suite_run/2` adds `action(run)`: exports selected tasks/tests,
  runs the campaign through `workflow_campaign_run` with optional
  `resume(File)` / `fail_fast(Bool)` / `review(Bool)` / `cache(Bool)` /
  `manifest(Bool)`, then generates `campaign.json`, `report.json`,
  `report.md`, refreshed `manifest.json` over final artifacts and
  `summary.json`. Task-bank JSON entries may optionally set `method`
  (`derive` default or `plan`) and `sheets` for supplied-sheet E tasks, so
  deterministic E runs can be mixed with M model calls. CLI
  `bugyguard_suite.pl` adds `--action run|--run`, `--resume FILE` and
  `--fail-fast`; endpoint `POST /v1/bugyguard/suite` accepts `resume`/
  `resume_file`, `fail_fast`, `review`, `cache`, `manifest` and returns report
  fields/files plus `campaign_file`. Tool version `0.58.0`. Unit tests run
  action run end-to-end with a supplied-sheet E task and stubbed M codegen:
  exported 1, campaign 2 rows E/M passed, report rows 2, campaign/report/
  markdown/suite/summary files written and final manifest verifies. Live
  endpoint action run check
  (`~/cocolog-bench/bugyguard-suite-run-20261228-061901/`): custom bank with
  one supplied-sheet E `double` task and real default-model M `double`
  returned `ok: true`, `version: 0.58.0`, action run, exported 1,
  campaign_name run-live, campaign_pass true, report_rows 2, E 1/1, M 1/1,
  pass rates 1; suite/campaign/report JSON/markdown files written and
  independent review accepted 10/10 (10.36 s). Also ran a live easy-difficulty
  batch (`~/cocolog-bench/bugyguard-suite-easy-batch-20261228-061112/`):
  12 rows across `double`, `square`, `absolute`, `is_even`, `is_positive`,
  `max_of_two`; 10/12 passed (E 4/6, pass rate 0.6667; M 6/6, pass rate 1);
  failures were E `double` and E `max_of_two` (model-derived fact faults);
  campaign review accepted 10/10 and report generation produced E/M metrics
  and failure rows. This is the first full difficulty batch evidence and the
  next work is fixing those two E fact failures before medium/hard batches.
- **Bugyguard E fact reliability safeguards (VP-67, 2026-12-28)**: fixed the
  two easy-batch E failures. `derive.pl` now drops model-supplied facts whose
  numeric arguments lie outside a declared parameter `RANGE` before sheet
  validation (so repaired `int_overflow` facts invented past a stated min/max
  no longer contradict the range); derive/plan prompts explicitly forbid
  Python's `A if C else B` ternary and require `if C then A else B`; the
  derive prompt now shows a bounded `RANGE` example. Tool version `0.59.0`.
  Live endpoint rerun
  (`~/cocolog-bench/bugyguard-suite-easy-fix-20261228-062155/`) on E/M
  `double` + `max_of_two`: 4/4 rows passed, campaign pass true, report E 2/2
  and M 2/2 (failures 0), review accepted 10/10. E `double` passed 17/17
  cases in 1 call (26.83 s, 2318 prompt + 722 completion tokens); E
  `max_of_two` passed 30/30 cases in 2 calls (57.22 s, 5053 + 1680 tokens);
  M rows passed 1/1 each. A full easy batch rerun
  (`~/cocolog-bench/bugyguard-suite-easy-batch-20261228-062357/`) then passed
  11/12 rows (E 5/6, M 6/6); the remaining E `max_of_two` failure was a
  model-written `RANGE:` line carrying both parameters (`a is from ... to ....
  b is from ... to ...`), which the single-range reader rejected. Fixed by
  splitting `RANGE:` lines on `. ` into segments before reading each range
  (`dv_range_segments/2`). A further easy batch
  (`~/cocolog-bench/bugyguard-suite-easy-batch-20261228-062953/`) again
  passed 11/12; E `max_of_two` failed because the derive prompt's indented
  template prose (`only where the question asks for it`) was echoed into the
  answer and because the repair used `else` instead of `otherwise`. Fixed the
  derive prompt to put all instructions in prose with no indented template
  lines and added `else` as an accepted `otherwise` synonym; targeted live
  rerun (`~/cocolog-bench/bugyguard-suite-easy-maxfix-20261228-063629/`) on
  E/M `max_of_two` passed 2/2 (E 28/28 cases, 2 calls, 65.16 s; M 1/1; review
  10/10; report E 1/1 M 1/1). Unit tests cover derive/plan prompt warnings,
  bounded range example, out-of-range model-fact filtering, multi-parameter
  RANGE line splitting, `else` conditionals and the absence of indented
  template prose. A further full batch
  (`~/cocolog-bench/bugyguard-suite-easy-batch-20261228-063755/`) showed E
  `max_of_two` deriving an invalid `H is ...` line after the prompt's
  parenthetical H example; inference then produced a loop that passed the old
  four assertions but failed on negative odd `b`. Fixed by removing the H
  syntax example, stating never to write H, adding a concrete conditional
  example (`max_of_two(a, b) is a when a >= b, and b otherwise`), accepting
  Python `A if C else B` as a conditional in `dv_form`, and strengthening the
  bank's `max_of_two` tests with negative/mixed-sign assertions. Targeted live
  rerun (`~/cocolog-bench/bugyguard-suite-easy-maxfix-20261228-064629/`)
  passed E in one call (31/31 cases, 38.20 s, 2477 prompt + 911 completion
  tokens) and M 1/1, review 10/10, report 1/1. Another full easy batch
  (`~/cocolog-bench/bugyguard-suite-easy-batch-20261228-064728/`) passed 11/12
  with only E `is_even` failing on `%`/`mod` notation and copied arithmetic
  fact arguments (`0 - 1`, `2^31 - 1`). Fixed by normalizing `%` and `mod` to
  `rem` in the model adapter, removing arithmetic expressions from the derive
  prompt's edge-value list, explicitly forbidding arithmetic expressions in
  FACT arguments, and accepting `true when C`/`false when C` as boolean
  conditionals. Targeted live rerun
  (`~/cocolog-bench/bugyguard-suite-is_even-fix-20261228-065327/`) passed E
  (20/20 cases, 2 calls, 40.69 s) and M (1/1), review 10/10, report 1/1. A
  further batch (`~/cocolog-bench/bugyguard-suite-easy-batch-20261228-065459/`)
  passed 11/12; E `max_of_two` had a correct model definition but inference
  replaced it with a loop that agreed on the 24 sampled inputs and was wrong
  on mixed-sign edges caught by external tests. `dv_reason` now keeps a
  valid model definition when inference agrees instead of replacing it.
  Also accepted `A when C else B` without a comma and comma-separated
  multi-parameter RANGE segments; targeted live rerun
  (`~/cocolog-bench/bugyguard-suite-max_of_two-fix-20261228-070424/`) passed
  E/M 2/2 (E 35/35 cases, 3 calls, 104.26 s; M 1/1; review 10/10; report 1/1).
  Regression tests cover keeping the valid model definition, mixed-sign
  execution, `when/else` syntax and comma-separated range lines. Final full
  easy batch (`~/cocolog-bench/bugyguard-suite-easy-batch-20261228-070707/`):
  12/12 rows passed, E 6/6 (pass rate 1.0), M 6/6 (pass rate 1.0), every E
  task solved in 1 call with proof+execution pass, review accepted 10/10,
  report rows 12 with zero failures (210.90 s campaign). NO FAIR COMPARISON: the
  prompt of arm E held the definitions of two of these six tasks, `double` and
  `max_of_two` (`git show 6fdd57d3:coding/plan/derive.pl`), the second added after
  that task had failed, and each batch before this one was followed by a change
  made for its answers. So the 6/6 of arm E is no independent sample.
- **Bugyguard review-fix hardening (VP-68, 2026-12-28)**: addressed the
  independent review findings. Evidence provenance now distinguishes
  `proposed`, `consistent`, `target_equivalent`, `externally_verified`,
  `adversarially_reviewed` and `rejected` (no `verified`/`supported` claims on
  model-supplied examples); missing external tests are `configured: false`,
  `status: not_configured`, `test_pass: false` and never count as verified;
  quality records `generation_pass`, `internal_consistency_pass`,
  `external_test_status`, `external_test_pass`, `acceptance_pass` and a
  `verification` object; closure review checks these claims and rejects false
  independence. Repository tasks and patch apply now default to isolated
  `dry_run: true`, `review_gate: true` and `rollback_on_failure: true`
  (explicit `dry_run: false` opts into direct target delivery; the patch batch
  is different: `dry_run` and `review_gate` are false by default there, and
  `rollback_on_failure` is true since 3.1.0); paths are resolved with every
  symbolic link followed (with `realpath -m`; since 3.1.0 by the shell, because
  `realpath -m` is GNU's alone) and must remain under the repository (parent
  traversal, outside absolute paths and symlink escapes are rejected);
  discovery adds a bounded lexical symbol/import/impact graph
  (`languages`, `symbol_definitions`, `references`, `imports`,
  `impacted_files`) while honestly declaring `analysis: lexical_symbol_import_graph`.
  Added separate semantic adversarial reviewer
  `coding/workflow/semantic_review.pl` with CLI
  `bugyguard_semantic.pl -- --run DIR [--out FILE] [--probe-limit N]` and
  endpoint `POST /v1/bugyguard/semantic`: it generates new deterministic
  inputs, runs generated targets against the IR, checks external tests and
  reports `adversarially_reviewed`/`externally_verified`/`consistent_only`/
  `rejected`/`not_verified` with risks (since 3.1.0 the first two need external
  tests that fail without the run's change). Failing prompt calls/tests also write
  executable counterexample reproductions (`counterexamples/regressions.json`
  + `python-regressions.py`, `counterexamples/reproduce-test.sh`). Endpoint
  artifact directories are unique per request (same-millisecond collision
  fixed). Tool version `0.60.0`. Live evidence
  (`~/cocolog-bench/bugyguard-review-fixes-20261228-202150/`): no-test prompt
  returned `test_pass: false`, `external_test_status: not_configured`,
  `verification.independently_verified: false`, evidence counts consistent 3
  / target_equivalent 1 / externally_verified 0; semantic review status
  `consistent_only` with 6 probes and risk noting no external oracle; with a
  passing test command status `passed`, evidence externally_verified 1;
  semantic review status `adversarially_reviewed` with 6 probes and no risks;
  closure review accepted 15/15 with manifest 21 files; repo task default
  returned `dry_run: true`, `target_unchanged: true`, review gate accepted
  37/37, target file absent and HEAD unchanged; `../escaped` failed with
  `path escapes repository: ../escaped`. Unit tests (test/workflow.pl) cover
  provenance statuses, not-configured tests, false-independence rejection,
  isolated defaults, path/symlink escapes, discovery intel, semantic review
  probes and tamper detection, CLI, and executable regression scripts.
- **Bugyguard master benchmark first run and invariant suites (VP-69,
  2026-12-28)**: ran bounded master campaign through E and M
  (`~/cocolog-bench/bugyguard-master-bounded-20261228-204305/`, 4 rows,
  387.08 s, 7 calls) with E charter/derive budget questions=1/probes=0/
  repairs=0 and one M codegen call per task. Result: 0/4 passed. E
  `btree_master` failed at charter (class task cannot fit function/primitive
  charter); E `mvcc_acid` failed in derive (class API not representable in
  current definition language); M `btree_master` failed with a syntax error
  in the generated file; M `mvcc_acid` failed with AttributeError. Exposed
  and fixed two bugs: `wp_prompt_charter_auto` failed as a predicate when
  charter extraction failed after two attempts (bound `CharterJson=none`
  clash with the rejected artifact), so `workflow_prompt_run` crashed instead
  of returning a failed report; campaign tasks that failed before producing
  a report now produce a failed row/minimal report instead of aborting the
  campaign. Strengthened master task tests: `btree_master` now ships an
  independent level/node/bounds/occupancy checker applied after every insert
  and delete across t=2,3,4 (30 test entries); `mvcc_acid` adds a randomized
  80-round two-transaction snapshot-isolation/conflict/reference-model loop
  (45 entries). (Bank version 1, whose B-tree test demanded one shape that the
  task's text did not name. Version 2, of 3.1.0, has 48 entries for `mvcc_acid`:
  it refuses a commit after a rollback and a conflict decided by equal values,
  and it takes every valid B-tree.) Reference validation passes 2/2 master
  tasks; all 30 bank references validate. Tool version `0.61.0`.
- **Bugyguard master contract artifacts (VP-70, 2026-12-28)**:
  `coding/workflow/master_contract.pl` (`workflow_master_run/2`), contract bank
  `coding/workflow/suites/master_contracts.json`, CLI
  `coding/workflow/bugyguard_master.pl -- --action list|export|validate|run
  [--id TASK] [--out DIR]`, endpoint `POST /v1/bugyguard/master`. For each
  master task export/validate/run writes eight artifacts
  (`<id>_spec.json`, `_invariants.json`, `_transformations.json`,
  `_obligations.json`, `_facts.json`, `_ir.json`, `_tests.json`,
  `_report.json`), generated `tests/<id>.py` and `summary.json`; reference
  tests run in a temporary work dir and references are removed afterwards.
  Contract validation enforces non-empty spec/invariants/transformations/
  obligations/facts and every transformation/obligation invariant reference.
  Facts are `consistent` with `independent: false` where the reference passed
  its tests and `proposed` where it did not. Since 3.1.0 a fact that no test
  checks is `untested` (one: BF-4). Before it, three facts were called
  `consistent` with no test of them: BF-4, BF-7, and in MF-6 that a rollback
  closes the transaction. IR records the
  `python_class_contract` representation and the current derive IR gap.
  Tool version `0.62.0`. Unit tests cover run/export/list/id filter, CLI,
  artifact contents, honest facts, IR gap, 30/45 master test counts (30/48 since
  3.1.0) and invalid contract rejection. Live endpoint evidence
  (`~/cocolog-bench/bugyguard-master-contract-20261228-210826/`): action run
  ok true version 0.62.0 selected/exported/validated 2 failed 0; btree_master
  9 invariants / 6 transformations / 8 obligations / 7 facts / 30 tests /
  reference true / facts consistent; mvcc_acid 9 invariants / 7
  transformations / 9 obligations / 8 facts / 45 tests / reference true /
  facts consistent; list id filter returned btree_master 30 tests; 16
  artifacts plus summary.json/tests copied.
- **Review and repair of the whole tool (reasoning 3.1.0, 2027-01-01)**: tool
  version `0.63.0`. Each way in which a run can end (an artifact that cannot be
  written, a commit hook that changes files or ends git, an edit while the tests
  run, a killed run) leaves files, git's index and report that agree. A test
  command that was given and not run is `skipped`, and a blank one is none. The
  specs, the tasks of a bundle and the command lines refuse by its name what
  they do not read. An apply and a batch need one check at least and roll back
  on failure by default. What was found, what was repaired and what stays open:
  `STATUS.md`, 3.1.0; the checks: `test/bugyguard/`. Version `0.63.1` (reasoning
  3.1.1): the texts that a killed run replaced are kept by an apply, a batch and a
  campaign too.
- **Backend verification**: default `bonsai-9b-q2` remains the verified
  endpoint backend; `qwen3.5-4b-Q4_K_M --reasoning-budget 0` was verified as
  a slower alternative on bounded arithmetic; other `~/models` candidates
  failed fact-format or timing checks (details in
  `~/cocolog-bench/README.md`). Default `llama-server.service` restored.

### Bugyguard completion assessment — 2026-12-28

Assessment of remaining work after VP-59 (tool version 0.53.0):

- **Feature surface**: 59 capability groups are implemented across prompt
  workflows, repository tasks, bundles, patch apply/batch, dry-run/rollback,
  review gates, acceptance checks, repairs, regressions, campaigns, manifests,
  history, and NOTDONE intake. The unit suite `test/workflow.pl` is green and
  each recent capability has live endpoint evidence under
  `~/cocolog-bench/`.
- **Estimate**: for the tool/feature set currently chartered, roughly
  10–15% remains; for proving Goal A/Goal B end to end, roughly 40–50%
  remains, dominated by real-repository validation, reliability, and
  benchmark evidence rather than new endpoints.

Remaining work, in priority order:

1. **Hardening and real-world use (highest priority)**
   - Repair the full checks/endpoint environment issue (`checks.sh` path /
     missing cocolog lookup).
   - Run bugyguard on a real repository task with a real multi-file test
     suite, not only supplied-sheet synthetic fixtures.
   - Verify review-gated delivery, regression record/replay, manifest sealing
     and rollback on that realistic change.
   - Confirm the live default model path (`bonsai-9b-q2`) on representative
     free-form prompts; supplied-sheet/offline paths are more reliable than
     complex model fact acquisition today.
2. **Goal A/B proof (larger remaining part)**
   - Run repeated E-vs-M benchmark campaigns on several nontrivial prompts and
     report calls, tokens, time, pass rate and review findings.
   - Show model facts only and reasoning-owned implementation lines.
   - Test interruption/resume and tamper recovery with sealed manifests.
   - Document limits and decide whether to expand beyond the current bounded
     tasks.

Practical completion path: 1–2 small groups to polish the feature set for
daily use; 4–6 focused hardening/validation groups for a credible release with
real-repository and benchmark evidence. More small VP features now have
diminishing returns; the next step is a real-repository end-to-end hardening
pass.

Hardening progress (VP-60, 2026-12-28): the full endpoint test suite is green
(including the previously broken `checks.sh` environment lookup), the live
restatement name-collision bug is fixed, and a task on a synthetic multi-file
Python package passed unittest discovery, review-gated commit, regression
load/replay, manifest sealing/verification, independent review and failed-change rollback
with live endpoint evidence. Default-model free-form was revalidated on
`is_even` (VP-61) and earlier `is_positive`. E-vs-M campaign evidence (three
prompts, one sample an arm: the second repeat was a replay from the reply cache;
review accepted 10/10) and failure/interruption/resume plus tamper-recovery
proof are recorded in VP-62.
One item of this assessment is **still open: a real repository task.** The Python
package of VP-60 is made by the test itself, and its two tasks come with supplied
sheets, which is the synthetic fixture that the item excludes. It is closed by a
task in a repository that exists outside this one, with facts from a model and
that repository's own tests. The other items are addressed; see the scope and
limits decision below.

### Bugyguard limits and scope decision (2026-12-28)

- **Bounded task scope**: bugyguard is validated for function-sized prompts
  and bounded repository tasks with supplied sheets or model-extracted facts;
  arbitrary large features, open-ended prose tasks, cost estimates and
  whole-repository refactors are outside the proven scope.
- **Model reliability**: default `bonsai-9b-q2` works on simple bounded
  prompts (`is_positive`, `is_even` and the VP-62 campaign); complex prompts
  can require fact repairs. Supplied-sheet/offline paths remain the most
  reliable and deterministic mode. Model effort stays low.
- **Evidence scope**: VP-62 used small bounded prompts; E spent more model
  tokens/time than M there, so it does not prove Goal A cost efficiency on
  nontrivial tasks. It shows reasoning-owned implementation, proof/execution/
  edge-case coverage and independent review artifacts. Since 3.1.0 each repeat
  asks the model again: the reply cache is off while a campaign runs, unless its
  spec says `"cache": true`. Repeats of campaigns made before that are replays
  and no samples.
- **Repository scope**: the hardening section works on a small synthetic Python
  package with a `unittest` suite, made by the test; a real repository, large
  multi-language repositories and Cicilang changes are not yet proven.
- **Verification scope**: independent review verifies artifact/closure
  consistency, real git/test/acceptance evidence, regressions and manifests;
  it is not a substitute for human semantic review of requirements.
- **Concurrency/execution**: the endpoint runs one request at a time and
  campaigns run tasks sequentially; interruption recovery is resume-based,
  not mid-request restart: each row is written to `rows.jsonl` as its task ends,
  and `--resume` takes that file (since 3.1.0; before it, a campaign that ended
  before its last task left nothing to resume).
- **Decision**: keep the bounded scope for this release; do not expand to
  Cicilang or open-ended large features until repeated nontrivial E-vs-M
  benchmarks show a repeatable quality/cost advantage over M.

### First vertical-slice task charter — B-VS1

```
Task ID: B-VS1
Repository: reasoning (~/reasoning-next, branch coding-tasks)
Objective: keep a tool call's timing in hand per session: when one session
  asks while another session's shell tool is still running, only the asking
  session's calls are dropped/measured; the other session's call stays until
  its own request brings the result.
Source: NOTDONE.md, "Two agents on one endpoint — A tool's time is not
  measured when another session asks while the tool runs"
Scope: coding/endpoint/times.pl (ep_time_call/7 with Session,
  ep_time_results/2, ep_time_reply/4), coding/endpoint/again.pl,
  coding/endpoint/httpd_core.pl call sites, coding/endpoint/test.pl
Excluded: concurrent request serving / socket handling (second bullet of
  the same NOTDONE item)

Acceptance criteria:
  - ep_time_results(Session, Messages) retracts only calls of Session; a
    call of another session stays in hand.
  - ep_time_reply(Session, ...) tags each call with Session.
  - again.pl drops only the current session's calls when a cached reply
    begins tools.
  - test_times includes a cross-session regression and passes.

Completion evidence (2026-12-28): implemented and test_times passed
  (including "another session's tool call in hand is kept, the asking
  session's dropped" and "the other session's result then drops its own
  call"). This is a bounded engineering patch made in the development
  session, not a Goal B autonomous-loop run; the next Goal B milestone is
  to have the reasoning loop select and make such a patch itself.
```

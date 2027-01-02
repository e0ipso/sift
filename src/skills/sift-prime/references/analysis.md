# Goal-gap analysis

Find gaps between the project's stated intent and its implementation.

## Sources of stated intent

Read in this order:

1. Repository `README.md`.
2. `AGENTS.md` / `CLAUDE.md` and their included files.
3. `.ai/sift/MILESTONES.md`.
4. Knowledge-base index, then entries relevant to the scope or dimension.

Do not propose practices, defaults or architecture the project has not adopted.

## The evidence bar

Rule markers: `tests/static/readme-rule-citations.test.sh`.

Every claim needs `file:line` for existing code or `absent: <path>` for an exact path
checked and missing. Drop uncitable sites even in low-priority findings. The drafter
cannot supply missing evidence later.

```text
@RULE: README.md 5 Claims about code cite
```

## The scope fence

The user's optional prompt is a hard scope fence. Read and report only inside it. Name
the inspected scope without claiming anything about uninspected paths. Without a fence,
cover all stated-intent sources and seven dimensions. Keep the same evidence bar in both
cases. `tests/static/prime-scope-contract.test.sh` checks this boundary.

```text
@PRIME-SCOPE: fenced reads-and-reports-inside
@PRIME-SCOPE: unfenced full-breadth
```

## The sweep dimensions

Each dimension suggests a provisional `type` for its findings.

Pins: `tests/static/skill-prose-pins.test.sh`.

```text
@PIN: README.md bug | hardening | feature | test | docs | dx | release
```

| Dimension | Look for |
|---|---|
| `bug` | Behaviour contradicting docs, tests or code comments |
| `hardening` | Missing validation, error handling, portability or required guards |
| `feature` | Promised or milestone-required capability missing from code |
| `test` | Behaviour without assertions; suites skipping claimed coverage |
| `docs` | Stale documentation or undocumented public behaviour |
| `dx` | Repeated manual work in the project's contributor workflow |
| `release` | Missing promised packaging, versioning, registration or distribution |

Use one read-only sub-agent per dimension, or per scope slice for a fenced run. Sweep
agents write nothing and run no state-changing git commands. The orchestrator consumes
their reports without rereading source. Use `find` and `command grep` inside ignored
`.ai/sift` paths.

## What a finding looks like when it reaches the orchestrator

Return only this block per finding, without source excerpts or narration:

```
finding:  <imperative title>
type:     bug | hardening | feature | test | docs | dx | release
why:      <one line: what is wrong or missing, and who it costs>
evidence: <file:line, or absent: <path>; one or more>
```

## Dedupe

After the sweep, query each surviving candidate separately:

```sh
scripts/existing-work.sh <term>...
```

Use multiple distinguishing terms for its files, symptom or mechanism, including alternate
wording. Do not prefetch with scope-wide vocabulary. The helper searches open and archived
tickets and returns tab-separated ID, status, type, title and resolution.

Drop duplicates of open, blocked, in-progress or terminal tickets, including `wontfix`.
Name their IDs in the slate. Ignore rows that merely share words. A resolution ending in
`...` is truncated; read that ticket before quoting its resolution verbatim.

Empty output with exit 0 means no terms matched, not proof of novelty. Try alternate terms.
An overflow notice on stderr means the results are incomplete despite exit 0; narrow and
repeat the query before judging duplicates.

## When the corpus and the sweep disagree

If an open ticket's evidence is stale, note it beside the slate. Do not rewrite it or
propose it as new work.

## Consolidate before the first proposal

Compare surviving findings across all dimensions and scope slices. Each ticket costs
a commit and bookkeeping, even in a shared dispatch. Prefer one ticket when you can
name one concrete problem and review, verify and land the work together. Different
steps, files or sweep types can belong in one Direction. State how each step solves
or verifies the problem. Ask the sweep agent about gaps before merging. There is no
target count.

For example, combine rejection of an invalid option in two entry points, regression
cases for both and the corrected help text in one bug ticket. Keep an unrelated exit
status bug in the same parser separate. Split when outcomes need independent priority,
milestones, prerequisite landings or rollback. Separate tickets with a shared root
cause may use the same kebab-case `cluster`. A shared symptom alone does not qualify.

Before showing the slate, account for every surviving finding exactly once. Choose the
primary problem's type and matching category, combine the reasons into one `why` and
estimate the whole change. Keep every citation verbatim and a checkable criterion for
each part. Carry forward external dependencies, redirect dependents to the combined
row and recompute waves. Reject a merge that creates a dependency cycle.

## Chat-only negotiation

Keep findings in the conversation until approval. Create no scratch files or drafts
anywhere. If the session ends before approval, rerun the analysis.

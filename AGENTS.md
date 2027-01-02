# AGENTS.md

Sift tracks issues in working-tree Markdown. Git tracks implementation.
No database, daemon, server storage or CLI installation is required.

Evaluate my claims on their merits. Push back when the evidence warrants it, and explain why.

- Keep state recoverable from files without replaying a session.
- Treat layout and front-matter as public APIs. For concurrent writers, prefer
  append-only files or one file per entity.

## This repository's own sift tree is untracked

Ignored tickets have no Git history. Checkout or merge can destroy them.
In any tree containing tickets under `.ai/sift`, never run `git checkout <file>`,
`git clean` or `git reset --hard`. See [Git risks](.ai/kenkeep/nodes/convention/practice-git-does-not-protect-an-ignored-file-from-a-checkout-or-a-merge.md).

- Never use `git add -f` under `.ai/sift`. Only `.ai/sift/.gitignore` is tracked.
  It contains `*` followed by `!.gitignore`. See [tracking policy](.ai/kenkeep/nodes/convention/practice-never-force-add-a-file-under-this-repository-s-own-sift-tree.md).
- `tests/static/sift-tree-untracked.test.sh` parses this section and checks
  that `git ls-files .ai/sift` returns exactly that path.
- Tracker edits bypass review. Run `src/skills/sift-drain/scripts/ticket-check.sh`
  before every ticket commit.

## Changing the convention

[README.md](README.md) defines the public API and ships as `.ai/sift/README.md`.
Read it in full before changing ticket shape, lifecycle, layout, front-matter,
body headings or wave rules. Keep those details there.

Treat every README.md edit as an API change and document the migration.

- For layout or key renames, include a runnable `find`/`sed` migration recipe.
- Keep the spec repository-agnostic. Put prefixes, milestone names and project
  names in the consuming repository’s configuration.
- Keep commands runnable on a real tree. Tests run the operation bodies from
  `src/operations/sift.sh` and the documented refresh commands.
- README.md `##` headings are parsed API. When renaming a section cited by
  `@README-SECTION:`, update the [sift-drain worker prompt](src/skills/sift-drain/references/ticket-agent-prompt.md)
  in the same change. `tests/static/prompt-readme-sections.test.sh` checks each
  name in README.md and the sift-init mirror.

## Portable recipes and shipped helpers

Use Bash, standard Unix tools and `awk` on GNU and BSD. Require no extra
binaries. Guard optional tools with `command -v` or omit them.

- Never use `sed -i`. Use `sed ... "$f" > "$f.tmp" && mv "$f.tmp" "$f"`.
- Never use `xargs -r`. Use a `while read -r` loop that handles empty input.
- In `awk`, use `[[:space:]]` for whitespace, never `[ \t]`.

## Duplication between skills

Skills install independently. Keep one copy of each [shared rule](.ai/kenkeep/nodes/cross-skill/practice-a-cross-skill-rule-is-inventoried-in-agents-md-with-its-guard-test.md)
per participating skill. Give every new rule its own agreement test.

- A ticket ID is exactly `<PREFIX>`, a hyphen and at least four digits.
  Drain's log validates incoming IDs separately.
- Keep Prime, Drain and the installed allocator in sync with `src/operations/sift.sh`.
  Change all copies in one commit.
- Run `tests/scripts/prime-backlog.test.sh` to verify that mixed callers reserve
  disjoint ranges and Drain accepts IDs emitted by `reserve-ids.sh`. Extend the
  fixture for new ID edge cases.

`tests/static/agents-skill-copies.test.sh` parses this inventory. Preserve the
heading, markers, paths and construct shapes.

```text
@SKILL-COPY: src/skills/sift-prime/scripts/reserve-ids.sh [0-9]{4,}
@SKILL-COPY: src/skills/sift-prime/scripts/reserve-ids.sh printf '%s-%04d\n'
@SKILL-COPY: src/skills/sift-drain/scripts/drain-log.sh require_ticket_id() {
@SKILL-COPY: src/skills/sift-prime/scripts/reserve-ids.sh LOCK="$SIFT/.id-sequence/.lock"
@SKILL-COPY: src/skills/sift-drain/scripts/reserve-ids.sh LOCK="$SIFT/.id-sequence/.lock"
@SKILL-COPY: src/operations/sift.sh LOCK="$SIFT/.id-sequence/.lock"
@SKILL-COPY: src/skills/sift-init/assets/scripts/sift.sh LOCK="$SIFT/.id-sequence/.lock"
```

## Verifying a change

Read [tests/README.md](tests/README.md) when adding or changing cases.
Run `tests/run.sh` before completion. Check the summary for skips, including
ShellCheck, and narrowed portability coverage.

## Working with Sift

<!-- >>> kenkeep:kk-index >>> -->
Start at [.ai/kenkeep/ENTRY.md](.ai/kenkeep/ENTRY.md), the root catalog.
Read the `index.md` of each branch matching the task by intent and tags.
Descend only as needed. Open only relevant leaves and follow their
`relates_to` and `depends_on` links across branches.
<!-- <<< kenkeep:kk-index <<< -->

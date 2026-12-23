Revision: 11

# Classify comments

Review existing comments and any new comments you are about to write using these
five categories. Explanation and Knowledge can overlap.

- **Explanation** (`EXPLANATION:`): Gives human readers the background they need
  to understand the code. Skip obvious restatements.
- **Knowledge** (`KNOWLEDGE:`): Explains hidden rules, edge cases, or pitfalls
  specifically for agents (and human maintainers). Without this, changes will
  easily go astray. Add this when a user corrects your mistake, or proactively
  during a retrospective when you spot a trap.
- **Declaration** (`DECLARATION:`): Captures the user's true design intentions
  and constraints (similar to an ADR). Distill these from user prompts. If a new
  prompt conflicts with an existing declaration, judge whether to update the
  declaration or pause and ask the user to clarify. Classify section headings as
  declarations. For example, write `# DECLARATION: Editor` for a group of editor
  packages.
- **Workaround explanation** (`#WORKAROUND:`): Explains why local code works
  around an upstream bug or limit that we cannot fix ourselves yet. Keep it
  until we upgrade to an upstream version that fixes the issue.
- **Excuse** (`#EXCUSE:`): Justifies a lazy shortcut or hack for a problem we
  can fix locally. Never write new excuses, and actively fix the code behind
  existing ones.

## Apply project restrictions first

Check `AGENTS.md` for banned labels. A ban applies whenever the label appears,
including in a pair. If the project bans explanations, delete standalone
explanations and keep only the actionable pitfall under `KNOWLEDGE:` in a shared
note. Never disguise an explanation by changing its label.

## When both audiences need the same note

Ask two questions independently. Does a human reader need background to
understand this code? Does an agent changing it need to know a constraint or
pitfall to avoid a mistake? If both answers are yes, write
`EXPLANATION: KNOWLEDGE:` in that order on the first line and explain it once.

```ts
// EXPLANATION: KNOWLEDGE: A timeout only ends the client's wait. The server
// can still commit the write, so retries must reuse the same request ID.
```

Use only the matching label when just one answer is yes. A fact that an agent
needs can also interest a human without requiring an explanation. Keep separate
notes for unrelated facts and preserve the labels and fields of tracked items.

## Trace uncertain comments

Read the surrounding code and its callers. Use `git blame`, `git log -S` and the
introducing diff to check why the note exists. Look for the original request or
decision before attributing a design choice to the user. If the evidence is
inconclusive, report the uncertainty instead of guessing.

# Handle surprises and stale comments

When code behavior contradicts expectations and causes a surprise, analyze it
and act:

1. **Acceptable surprise**: If the user understands and accepts the behavior,
   and agents also need to learn it to avoid future mistakes, record it as a
   `KNOWLEDGE:` comment.
2. **Unacceptable surprise**: Eliminate the surprise in the code:

- If you fix the root cause directly, no comment is needed.
- If you bypass it with a lazy local hack, that is an Excuse (`#EXCUSE:`)—which
  is never acceptable. Fix the hack and eliminate the surprise.
- If the surprise comes from an upstream dependency we cannot fix right now,
  apply a workaround and document it as a Workaround explanation
  (`#WORKAROUND:`).

**Stale comments**: Regardless of category, if a comment no longer matches the
actual code or behavior, delete it immediately.

# Track workarounds, excuses, and labeled comments

Use explicit category labels so readers and tooling can distinguish them at a
glance. Not every comment needs a label—handle multiline comments by form:

- **Directives** are exempt. Keep the native spelling and placement that the
  tool reads, including inline suppressions, file settings and project checks
  such as `no-bash-allow`. Keep any required reason in the directive. Classify
  separate maintenance notes and track workarounds as usual.
- **Reference and help text** may keep its native form when an actual consumer
  needs it. Check command help, generated references, callers and configured
  contract checks. Preserve required tags and signatures. A documentation
  delimiter alone grants no exemption. Remove redundant prose and put useful
  maintenance constraints under `KNOWLEDGE:`. There is no Documentation label.
- **Structural markers** are exempt only where the project explicitly requires
  them. Keep the exact spelling and scope in the project's instructions.
- **Single-line / brief declarations, knowledge, and explanations**: Prefix with
  `EXPLANATION:`, `KNOWLEDGE:`, or `DECLARATION:`. For multiline notes, use
  consecutive line comments with matching indentation and put the label only on
  the first line—do not repeat the label on every line.
- **Tracked workarounds and excuses**: Tag workarounds with `#WORKAROUND:` and
  existing excuses with `#EXCUSE:`. Keep the tracking status right next to the
  code so maintainers know when to delete them. Use a block comment where
  supported, or consecutive line comments with matching indentation.
  1. Line 1: `#WORKAROUND:` or `#EXCUSE:` followed by a short summary.
  2. Line 2: `Date: YYYY-MM-DD` (the date this status was last checked or
     updated).
  3. Line 3: `Status:` followed by the tracking details below:
     - For `#WORKAROUND:`: Include the upstream issue or PR URL and a brief
       status. Use `Pending` if no upstream fix path exists yet, or `Permanent`
       with a reason if upstream will never fix it.
     - For `#EXCUSE:`: Use `Pending` before work starts, a plain-text plan for
       the local fix, or `Permanent` only if the project explicitly decides to
       keep the shortcut. Never put URLs in an excuse status.

```ts
/**
 * #WORKAROUND: Keep createMany calls below PostgreSQL's bind-parameter limit.
 * Date: 2026-12-17
 * Status: [https://github.com/prisma/orm/pull/29468](https://github.com/prisma/orm/pull/29468) Recheck once the fix ships.
 * KNOWLEDGE: A split call can submit concurrent statements on one transaction client.
 */
const LEXICON_INSERT_BATCH_SIZE = 4000;
```

# List labeled comments

Run `nur comments list` from the project root to list all labeled comments, or
pass `explanation`, `knowledge`, `declaration`, `workaround`, or `excuse` to
filter the list. The command shows file paths and line numbers, sorted from
oldest to newest. You can also run `nu tasks/list_comments.nu` directly with the
same arguments.

Run `nur comments list unlabeled` to review candidates separately or combine
`unlabeled` with label filters. This opt-in filter adds no label or lint ban.
The listing shows the first content line of each candidate, including inline
notes, section headings and prose in documentation blocks. It skips recognized
directives, shebangs, Nushell command help and configured project markers.
Review the source before acting. Text matching can mistake multiline strings for
comments, group adjacent notes, or miss unfamiliar syntax and exemptions.

Either filter matches a paired note. Listing both filters together returns it
once. Count it once in each category and once in the total number of comments.

# Report comment changes

If you added, removed, or edited source comments, report your changes near the
end of the final answer alongside the other required details. Compare the
comments you started with to those you left behind. Skip the report if you
changed none.

For each affected category except `DECLARATION`, give separate counts for
additions and removals, for example `KNOWLEDGE +2 −1`. Count a multiline note
once and a paired note once per label. Count an edit as removing the old note
and adding the new one under their respective categories. Group comments without
a label under `Unlabeled`.

For each changed `DECLARATION`, quote the full comment verbatim, including
continuation lines, and give its repository-relative file path and line number.
Mark added and removed declarations explicitly. Use the original location for
removals and the final location for additions. For edits, show both versions
with their respective locations.

# Clean up workarounds and excuses

Run `nur comments list workaround excuse` and pick the oldest actionable item
based on its date and status. Work on one item at a time. Inspect the code that
the comment describes and check the upstream or dependency status before
changing anything. Delete the comment once the workaround or shortcut is gone.

Skip an item for now if its status shows it is still waiting on an external step
(for example, an upstream PR awaiting review or release) and there is nothing to
do locally. Revisit skipped items once their upstream status changes, and update
the `Date:` line whenever you update a status.

# Lint comment format

When enabled, the `tyrant-comments` rule group **only** validates labeled
comments (`EXPLANATION:`, `KNOWLEDGE:`, `DECLARATION:`, `#WORKAROUND:`, and
`#EXCUSE:`): valid label prefixes, calendar dates for tracked items, and the
order and format of tracking fields. It does **not** require every comment in
the codebase to carry a label, and it ignores standard JSDoc / docstrings,
ordinary unlabeled comments, and linter directives. For multiline line comments,
use consecutive comment lines with the same indentation.

You still need to review manually whether a comment fits its labels, is stale,
or can be removed. Oxlint and Pylint also reject labels banned by the project.
Use the same lowercase names as the inventory filters. The default ban list is
empty. Where configured, run `nur comments check` to check the inventory,
including files outside the native linters. The inventory recognizes labels at
the start of comment lines. Review inline labels, meaning and upstream statuses
manually.

---
name: pr-review
description: Review a GitHub pull request and give it a 0-100 merge-readiness score with a verdict (Merge / Merge with nits / Needs changes / Block). Use when the user asks to review a PR, check whether a PR is safe or ready to merge, score a PR, or gives a PR number or URL and asks for an opinion. Checks CI and tests, migration safety, CI workflow changes, and scope creep (new flows, data, or behavior the PR doesn't describe), then labels the PR with its verdict (pr-review:mergeable, pr-review:blocked, etc.).
---

# PR Review

Review one pull request and decide whether it can be merged. The output is a
score, a verdict, and the evidence behind them. Hard blockers override the score.
When the review is done, label the PR with its verdict (see "Labels" below).

Applying the verdict label is the only change this skill makes to the PR. Do
not push, approve, merge, request changes, or post comments unless the user
explicitly asks you to.

## Inputs

- A PR number, URL, or branch. If none is given, use the PR for the current
  branch (`gh pr view`). If that doesn't exist either, ask.
- Optional: extra rules from the user (e.g. "we never drop columns in one deploy").
  Apply them on top of the rubric.

## Workflow

### 1. Gather context

```bash
gh pr view <pr> --json number,title,body,author,baseRefName,headRefName,isDraft,mergeable,reviewDecision,additions,deletions,changedFiles,files,labels,closingIssuesReferences
gh pr checks <pr>
gh pr diff <pr> --name-only
gh pr diff <pr>
```

- If the diff is large, read it file by file instead of all at once.
- Read the linked issue(s) if there are any. They define what the PR is *supposed* to do.
- Read surrounding code when a change can't be judged from the diff alone.
  Use `gh api` or the local checkout. Don't check out the PR branch over the
  user's working tree. If you need to run anything, use a separate worktree.

### 2. Write down the stated intent

Before judging anything, sum up in 1-2 sentences what the PR claims to do,
based on the title, body, and linked issues. Every later check is measured
against this.

### 3. Run the checks

Go through each category in the rubric below and record findings as
**Blocker**, **Major**, or **Minor**, each with a `file:line` reference.

### 4. Score and verdict

Compute the score, apply the caps, and produce the report in the output format below.

### 5. Apply the label

Apply the label that matches the verdict, as described in "Labels" below.

## Rubric

Start every category at its full weight and subtract for findings. Use your
judgment within each category's range, but explain every deduction.

| # | Category | Weight |
|---|----------|--------|
| 1 | Tests & CI | 25 |
| 2 | Migrations & data safety | 25 |
| 3 | Scope (no unplanned flows/data) | 20 |
| 4 | CI/CD & workflow changes | 10 |
| 5 | Correctness & code quality | 15 |
| 6 | Mergeability & hygiene | 5 |

### 1. Tests & CI (25)

- **Blocker:** any required check is failing, or required checks haven't run.
- **Major:** checks still pending (say so, and score from what is known); new
  behavior has no tests; tests were deleted, skipped (`skip`, `xit`, `@skip`,
  `markTestSkipped`, etc.) or loosened without a reason given.
- **Minor:** tests only cover the happy path; flaky-looking retries were added.
- If there is no CI at all, say so. Only run the test suite locally if the user
  agrees, and do it in a separate worktree.

### 2. Migrations & data safety (25)

Applies to schema migrations, data migrations/backfills, seeders, and ORM model
changes that imply schema changes. Read `references/migration-risks.md` for the
full checklist. In short:

- **Blocker:** irreversible data loss (dropping/truncating tables or columns
  that hold data, destructive `UPDATE`/`DELETE` without a guard); a migration
  that will break the currently deployed code (renaming or dropping a column
  that the old code still reads); missing or broken `down`/rollback when the
  project expects one.
- **Major:** long locks on large tables (adding a non-null column without a
  default, adding an index without online/concurrent mode, changing a column
  type); backfills in the same transaction as schema changes; migration
  timestamps out of order with the base branch.
- **Minor:** missing indexes on new foreign keys; naming inconsistencies.
- If there are no migrations, give full points and say "No migrations."

### 3. Scope: no unplanned flows or data (20)

Compare the diff to the stated intent from step 2. Flag anything the PR adds
that the description and linked issues don't explain:

- New user-facing flows, routes, endpoints, screens, jobs, queues, cron
  entries, or events.
- New data being collected, stored, logged, or sent to third parties
  (new columns, new tables, new analytics/telemetry calls, new PII in logs).
- New external services, env vars, feature flags, or permissions/roles.
- New dependencies (check lockfiles and manifests).

- **Blocker:** new PII collection, or data sent to a new third party, with no mention in the PR.
- **Major:** a new flow, endpoint, or job that isn't described.
- **Minor:** small unrelated refactors or drive-by changes mixed in.

### 4. CI/CD & workflow changes (10)

Look at `.github/workflows/`, other CI config, Dockerfiles, deploy scripts, and
infra-as-code.

- **Blocker:** secrets exposed or newly passed to untrusted code
  (e.g. `pull_request_target` combined with a checkout of the PR head);
  required checks removed or turned off.
- **Major:** broader `permissions:`, new secrets, new deploy targets, third-party
  actions not pinned to a SHA.
- **Minor:** cache or matrix changes that aren't explained.

### 5. Correctness & code quality (15)

- Logic errors, unhandled edge cases, race conditions, missing error handling.
- Security: injection, missing authz checks, unsafe deserialization, hardcoded secrets.
- Performance: N+1 queries, unbounded loops or queries on hot paths.
- Readability and consistency with the conventions around it.

### 6. Mergeability & hygiene (5)

- Draft status, merge conflicts (`mergeable`), branch far behind base.
- PR description quality, linked issue, reviewer approvals (`reviewDecision`).

## Scoring rules

- **Score** = sum of category scores (0-100).
- **Caps:**
  - Any Blocker → score capped at **49**, verdict is **Block**.
  - Required CI failing or not run → capped at **49**.
  - CI pending → capped at **79**, and say the score is provisional.
  - Draft PR or merge conflicts → capped at **69**.
- **Verdict:**
  - **90-100 Merge:** safe to merge as is.
  - **75-89 Merge with nits:** fine to merge; the follow-ups are optional.
  - **50-74 Needs changes:** fix the Major findings before merging.
  - **0-49 Block:** do not merge.
- Be calibrated. Don't round up to be nice. A score of 90+ means you'd merge it yourself.

## Labels

Each verdict maps to exactly one label:

| Verdict | Label | Color |
|---|---|---|
| Merge | `pr-review:mergeable` | `0E8A16` (green) |
| Merge with nits | `pr-review:mergeable-with-nits` | `C2E0C6` (light green) |
| Needs changes | `pr-review:needs-changes` | `FBCA04` (yellow) |
| Block | `pr-review:blocked` | `B60205` (red) |

If CI is still pending, also add `pr-review:provisional` (`D4C5F9`). Remove it
on a later review once CI has finished.

**Apply the label:**

```bash
# Remove any earlier pr-review:* labels so only the current verdict remains
gh pr view <pr> --json labels --jq '.labels[].name | select(startswith("pr-review:"))' \
  | xargs -I{} gh pr edit <pr> --remove-label {}
gh pr edit <pr> --add-label "pr-review:<verdict>"
```

**Rules:**
- Only touch labels that start with `pr-review:`. Never remove or change other labels.
- **Missing labels:** check with `gh label list --search "pr-review:"`. If any are
  missing from the repo, ask the user once before creating them, because this
  changes repo settings. If they agree, create the whole set with
  `gh label create "<name>" --color <hex> --description "Set by pr-review skill"`.
  If they decline, skip labelling and say so in the report.
- **Failures:** if labelling fails (no write access, fork, or `gh` not
  authenticated), still deliver the report and state that the label was not applied.
- **Dry run:** if the user asks for a dry run or "don't label", skip this step.

## Output format

```markdown
## PR #<n>: <title>

**Score: <score>/100 · Verdict: <Merge | Merge with nits | Needs changes | Block>**
<one-line reason, e.g. "CI green, but migration drops `users.legacy_id` that prod still reads.">

**Intent:** <1-2 sentence summary of what the PR claims to do>

### Blockers
- <finding> (`path/to/file:line`)

### Major
- ...

### Minor
- ...

### Scorecard
| Category | Score | Notes |
|---|---|---|
| Tests & CI | x/25 | ... |
| Migrations & data safety | x/25 | ... |
| Scope | x/20 | ... |
| CI/CD & workflows | x/10 | ... |
| Correctness & quality | x/15 | ... |
| Mergeability & hygiene | x/5 | ... |

**Caps applied:** <none | which cap, and why>

**Label:** `pr-review:<verdict>` applied <or: not applied, plus the reason>

### What would raise the score
1. <most impactful fix first>
```

## Comment on the PR

Add a comment in the PR mentioning the findings

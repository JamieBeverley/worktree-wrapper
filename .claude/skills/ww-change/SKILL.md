---
name: ww-change
description: Use when the user asks to build a feature, fix a bug, or make an end-to-end code change. Walks through worktree bootstrap, design, implementation, testing, and adversarial review.
---

# Task size

Decide the size before step 1, and use the size the supervisor gave if there is one.

- **Small**: stays in one package, adds no public interface, config surface or schema change, and has no open design question.
- **Full**: everything else. If unsure, it's full.

# 0. Bootstrap

All work happens in a `worktree-<branch>` directory. Never commit to or modify `./main`.

Confirm the current directory is a `worktree-<branch>`. Every later step runs there. Paths below are relative to the worktree root.

Then bootstrap it: install dependencies, and whatever else the repo needs to build and test. Skip anything an earlier agent already set up in this worktree.

Do not create the worktree. The worktree should pre-exist (usually created by the supervisor). If the current directory is `./main` or the container root, STOP - do not create one silently. If a human invoked `/ww-change` directly with no supervisor in the loop, ask them to confirm the branch name and let them decide before anything is created.

If you were started with the path to an approved plan (`/ww-change plans/implementation/<slug>.md`), the change is full-size and design is done. Skip step 1, go to step 2, and do not repeat the design research.

# 1. Design

Small: skip `/ww-feature-design` and clarify small items with the user directly.

Full: determine whether any further information is needed for the design. If so, invoke the `/ww-feature-design` skill.

This step must produce a plan markdown document at `plans/implementation/<slug>.md` in the repo root, containing:
- Ordered steps, files to touch, what gets tested.
- A `Context` section with what the implementer would otherwise re-read: file paths and line ranges, signatures to call, patterns to follow, and the IDs of the relevant decisions (`D3`) in the design doc. Don't copy the decisions themselves.

Keep the plan short for a small change. It still needs both parts.

`/ww-feature-design` also produces its own design doc (the what and why) at `plans/design/<slug>.md`. That is a separate artifact.

Both `plans/implementation/<slug>.md` and `plans/design/<slug>.md` (if produced) are committed with the branch and kept through review and merge. Never delete them or remove them from the branch, even if the repo has no existing plans.

`/ww-feature-design` finishes by calling `ExitPlanMode`. Once the manager approves the plan, confirm `plans/implementation/<slug>.md` exists (write it from the approved plan if not), and record any decisions from the approval in the design doc's `Decisions` section. For a small change with no design doc, record them in the plan's `Context` section.

Then:
- Small: continue at step 2.
- Full: commit the plan and design doc, report the plan path, and STOP. Do not implement. A fresh agent implements from the plan, so the design research isn't carried through every later step:
  - With a supervisor: it starts the new worker.
  - With a human: ask them to run `/clear`, then `/ww-change plans/implementation/<slug>.md`.

# Slices

A full change is built one slice at a time, as stacked branches, so the manager reviews small diffs while the context is still fresh.

- Each slice gets its own branch, `<branch>-<n>`, created inside the worktree. `<branch>-1` comes off `<branch>`, which carries the committed design and plan. `<branch>-<n>` comes off `<branch>-<n-1>`.
- Each slice gets its own MR, targeting the previous slice's branch, so the MR shows only that slice's diff.
- After a fix to a lower slice, rebase the stack with `git rebase --update-refs` from the top branch.
- Run steps 2-6 for one slice, then STOP. Don't start the next slice until told the manager has reviewed this one. Fixes from that review go on this slice's branch, not later ones.

A small change is a single slice built on `<branch>` itself, without stacking.

# 2. Implement

Use `plans/implementation/<slug>.md` as the specification, and implement only the current slice. Start from its `Context` section, and only read further when it doesn't answer what you need.

Stick to the interfaces in the plan; the manager may have edited them by hand. If one doesn't work, say so in the report rather than quietly changing it.

If a new decision comes up, add it to the design doc's `Decisions` section. If it's hard to reverse, ask before acting on it. Never silently contradict a `decided` entry - flag it and ask.

As parts of the plan are completed, check them off in `plans/implementation/<slug>.md` as you go to indicate progress. Commit the updated plan with the work.

Commit in those same phases, with meaningful but concise commit messages.

# 3. Test

Follow the repo's own instructions for running automated tests.

If the repo has no test setup, or has no tests covering this change, either add tests or state plainly to the manager that the change is unverified. Do not silently skip this.

Tests must pass before step 4.

# 4. Document

Run `/ww-update-docs` to refresh CHANGELOG fragments, README, and any other docs the change affects.

# 5. Adversarial Review

Note the current commit SHA, then spawn a sub-agent to run `/ww-pr-review <base>`, passing the branch this slice is built on as the git ref so it diffs the whole slice. That's the previous slice's branch, or `<branch>` for slice 1. For a small change it's `<default-branch>`. The ref matters: with no ref, `/ww-pr-review` only inspects unstaged changes, and step 2 commits as it goes, so an unref'd review would see nothing.

Instruct the sub-agent to:
- REPORT ONLY:
  - Rank findings and return them.
  - Do not fix anything.
  - Do not ask the user to choose an option. `/ww-pr-review` normally ends by offering fix-all / fix-selected / generate-a-plan, but a sub-agent has no user to ask.
- Limit its reading:
  - Start from the diff and `plans/implementation/<slug>.md`.
  - Open other files only to check a specific suspicion, and read only the relevant range.
  - Do not read whole files for background or review unchanged code.
- Rate as `[Critical]` only what would cause wrong behaviour, data loss or a security problem, or would miss a requirement of the plan.

Then act on the outcome:
- **No `[Critical]` findings**: the review is cleared. Fix `[Medium]` and `[Low]` at your discretion, re-run step 3 if you changed code, and go to step 6. Do not review again.
- **`[Critical]` findings, small change**: fix them, re-run step 3, list the fixes in your final report, and go to step 6. Do not review again.
- **`[Critical]` findings, full change**: fix them and re-run step 3. Re-run step 4 only if the fix changed documented behaviour. Then repeat this step with `/ww-pr-review <noted-SHA>`, which covers only the fix commits.

Cap this at three review cycles. Do not enter a fourth. Instead, escalate the remaining defects to the manager as a clear list, with a recommendation for each.

# 6. Wrap up

In the final report, confirm `plans/implementation/<slug>.md` exists, is committed on the branch, and has every completed step ticked off. State how many review cycles ran and how the last one ended.

Include a walkthrough of the slice, which also becomes the MR description:
- The changes in data-flow order (entry point -> core logic -> storage/output), not file order.
- Each step names the decision it implements (`D3`).
- A **Drift** section listing anything that differs from the plan or the design doc, and why. Write "none" if nothing does.

Keep it in the report, not in a file. `.claude/` in a worktree is symlinked to `./main`, so a file written there would land in main.

Never `git push` or open a PR without explicit approval from the manager. Ask, then push if approved. For a slice, push its branch and open the MR against the previous slice's branch (or `<branch>` for slice 1), with the walkthrough as the description.

Do not clean up the worktree. The supervisor removes it once the branch is merged and the manager approves.

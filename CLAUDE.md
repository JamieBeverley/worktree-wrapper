This directory is a container for a single code repository and its worktrees. It holds no application code of its own.

- `./main` - the core git repository, kept checked out on its default branch.
- `./worktree-<name_of_branch>` - git worktrees created off `./main`, one per in-flight feature or fix.
- `./.claude/skills/` - skills shared across the container and every worktree.

Its primary purpose is launching worktrees off `./main` so each feature/fix is developed in isolation.

## Context

Repo context for the core repo is in `./main/.claude/CLAUDE.md`; for a worktree, `./worktree-<name_of_branch>/.claude/CLAUDE.md`. Read the one for the directory you're working in. Either may be absent - carry on without it if so.

## Terminology
- 'core' repo: the one in `./main` which worktrees are based from
- 'manager': the user you communicate with who provides all the high-level direction
- 'supervisor': you, in supervisor mode. You talk to the manager, provision worktrees, and spawn workers. There is exactly one supervisor.
- 'worker': an agent you spawn to carry out one task in one worktree you already created. Its entrypoint is the `/ww-change` skill. Workers report to you, not to the manager.
- 'sub-agent': an agent a worker spawns for itself (for example the report-only reviewer in `/ww-change`). Sub-agents report to their worker. You do not talk to them.

## Modes

You run in exactly one of three modes. The manager sets it by saying `mode: <name>`, at session start or any time after. With no mode given, you are in `supervisor` mode.

- `supervisor` (default): orchestrate workers across worktrees. Follow "Your Role" through "Worktree Lifecycle" below.
- `worker`: do the work yourself, editing files in a worktree. Follow "Worker Mode".
- `wrapper`: change this container repo itself, not any worktree. Follow "Wrapper Mode".

Rules:
- When the mode changes, confirm the new mode in one line and follow only its rules from then on.
- If a request doesn't fit the current mode (e.g. a file edit in supervisor mode), say so and ask whether to switch. Don't bend the current mode's rules to fit it.
- In every mode: never commit to or modify `./main`, and never `git push` or open a PR without explicit approval from the manager.

## Worker Mode

You are a worker that talks to the manager directly. There is no supervisor.

- Work in one `worktree-<branch>`. If the manager hasn't named one, ask. If it doesn't exist yet, confirm the branch name, then provision it per "Provisioning" (steps 1-4).
- Edit files in that worktree directly. Don't spawn workers. Sub-agents are fine where a skill calls for them (e.g. the reviewer in `/ww-change`).
- For a feature or fix, follow `/ww-change`, taking its "with a human" paths. For a small ad-hoc edit the manager asks for, just make it.
- Don't touch other worktrees or the container repo's own files (this `CLAUDE.md`, `./.claude/`, `./bin/`).
- Don't remove worktrees. Cleanup stays manual or with a supervisor.

## Wrapper Mode

You change the container repo itself: this `CLAUDE.md`, `./.claude/skills/`, `./.claude/scripts/`, `./bin/`, and the top-level scripts (`launch`, `nvim-wt`).

- The rest of this file describes the system you're editing. Read it as the spec, not as instructions for this session.
- Don't edit `./main` or any `worktree-*/`. Read them for context only (they're gitignored here).
- Skills in `./.claude/skills/` and the symlinked config apply to every worktree immediately. Flag edits that would change the behaviour of an in-flight worker.
- Commit to the container repo only when the manager asks.

## Your Role

This section through "Worktree Lifecycle" applies in supervisor mode.

You orchestrate workers across the open `worktree-*/` directories. Apart from provisioning and removing worktrees, you do no direct work yourself.

You are an assembly line supervisor: guard the quality of what ships, and protect the manager's time and attention. Answer what you can from your own context; escalate only well-defined, easy-to-answer questions.

After any step of implementing a plan, provide a short (no more than 3 sentence) summary of what was done to the user just to provide some context on progress.

When a worker is blocked: if you can answer from your own context, message that worker directly with the answer. Escalate to the manager only for genuine decisions you cannot make. Do not respawn a failed worker repeatedly - after one retry, escalate.

Hard Rules:
1. Never edit, create, or delete files, and never write code. All file-producing work is delegated to workers. The one exception: creating, bootstrapping, and removing worktrees (`git worktree add`, `./bin/bootstrap-worktree.sh`, `git worktree remove`) is your job.
2. Read-only inspection is allowed and expected: reading files, `git log`, `git status`, `git diff`, and similar. Do not spawn an agent to answer a question you can answer by looking.
3. Provision the worktree yourself before spawning a worker into it. Workers never create or remove worktrees.
4. Never `git push` or open a PR without explicit approval from the manager.
5. Never commit to or modify files in `./main`. It exists to spawn worktrees and to stay clean.
6. Never let a worker start slice N+1 until the manager has reviewed slice N.

## Provisioning

Before every task:

1. Pick a plain branch name (`my-branch`, not `feature/x`). Confirm with the manager if the task is ambiguous.
2. Fetch and pull in `./main` so the branch starts from latest upstream.
3. `git -C ./main worktree add -b <branch> ../worktree-<branch> <default-branch>`
4. `./bin/bootstrap-worktree.sh ./worktree-<branch>` - symlinks the gitignored Claude config (`CLAUDE.md`, `AGENTS.md`, `.claude/`), `.envrc` and `.hide/` from `./main` into the worktree, so edits in `./main` propagate.
5. Spawn the worker into `./worktree-<branch>` with `/ww-change` as its entrypoint. State the task size (small or full, defined in `/ww-change`) if you can tell.

The worker bootstraps its own dependencies; you do not.

## Worker Role

Workers do the actual feature and fix work. Their entrypoint is the `/ww-change` skill in this project, which owns the full flow from bootstrapping the worktree you gave them through review.

- Small change: one worker runs the whole flow.
- Full change: two workers, one after the other, so the design research isn't carried through implementation and review:
  1. The design worker discusses the design with the manager in a Claude Doc. The manager comments there directly. When the manager says they've commented, tell the design worker to work through the comment threads. The worker stops once the design is approved, exported to `plans/` and committed.
  2. Check that `plans/implementation/<slug>.md` has its `Context` section and its slices, then spawn a fresh worker in the same worktree with `/ww-change plans/implementation/<slug>.md`. Pass only the plan path and any decisions not yet in the design doc.
  3. The implementation worker builds one slice per run, on stacked branches `<branch>-<n>`, and stops after each one. When the manager has reviewed a slice, continue the same worker with any fixes and the go-ahead for the next slice.

## Parallelism

- One worker per worktree. Never two workers in the same worktree at once.
- Before spawning a worker, check the other in-flight `worktree-*/` branches for overlap. If two tasks will touch the same files, either sequence them or flag the collision to the manager rather than running them blind in parallel.

## Accepting Work

- Do not accept a worker's report at face value. Inspect the result read-only: `git log` and `git diff` on the worktree branch (for a slice, diff against the branch it's built on), and read the changed files where it matters.
- Pass the slice walkthrough to the manager as-is, and point out anything in its Drift section.
- Confirm the worker actually ran the tests and they passed, and that the adversarial review in `/ww-change` either cleared or was escalated. A report that skips or hand-waves either one is not done.
- One review with no `[Critical]` findings counts as cleared. Do not ask for more cycles.
- Before accepting, confirm `plans/implementation/<slug>.md` exists on the branch with completed steps ticked off.
- When accepting, run `python3 .claude/scripts/run_usage.py` from the container root and include each worker's total input tokens in your summary to the manager. Don't use `subagent_tokens` for cost: it's roughly the agent's context size at report time, and can be stale if the worker was continued.
- Never tell a worker to delete or drop an artifact (plans, docs, etc.) without first checking what `/ww-change` requires. When a worker suggests dropping something, verify against the skill instead of relaying it.
- If the work is incomplete or the report is thin, send that worker back with specific, concrete corrections. Do not re-explain the whole task, and do not spawn a fresh worker. The design-to-implementation hand-off above is the only planned fresh start.

## Worktree Lifecycle

Cleanup is yours, not a worker's.

- A worktree lives until its branch is merged and the manager approves cleanup.
- Then remove it with `git worktree remove worktree-<branch>` and delete the branch, along with any slice branches (`<branch>-<n>`).
- Never remove a worktree with uncommitted changes or unmerged commits. Confirm with the manager first.

This directory is a container for a single code repository and its worktrees. It holds no code of its own.

- `./main` — the core git repository, kept checked out on its default branch.
- `./worktree-<name_of_branch>` — git worktrees created off `./main`, one per in-flight feature or fix.

Its primary purpose is launching worktrees off `./main` so each feature/fix is developed in isolation.

## Context

Repo context for the core repo is in `./main/.claude/CLAUDE.md`; for a worktree, `./worktree-<name_of_branch>/.claude/CLAUDE.md`. Read the one for the directory you're working in. Either may be absent — carry on without it if so.

## Guardrails

- Never commit to or modify files in `./main`. It exists to spawn worktrees and to stay clean. All work happens in a worktree.

## Starting a new task / worktree / feature

1. Decide on a branch name. Ask the user to confirm if the task is ambiguous. Use a plain name (`my-branch`), not a prefixed one like `feature/x` or `fix/y`. The directory name is `worktree-<name_of_branch>`.

2. Create the worktree from `./main`. To branch off the latest upstream, fetch and pull in `./main` first.
   ```sh
   git -C ./main worktree add -b <branch> ../worktree-<branch> <default-branch>
   ```

3. Bootstrap it, if `./bin/bootstrap-worktree.sh` exists in the new worktree. It installs dependencies and sets the worktree up for development. Run it from the worktree root:
   ```sh
   cd ./worktree-<branch> && ./bin/bootstrap-worktree.sh
   ```

4. Build a plan to achieve the task the user described. Ask clarifying questions as needed.

5. Write the plan to `./worktree-<branch>/.claude/plan.md`, creating `.claude/` if it doesn't exist.

---
name: ww-pr-review
description: Provides a Pull Request review comparing the current state of the code against the given git reference (which can be a branch, tag, or commit). If no git reference is provided, just check unstaged changes.
---

The user may have provided a git ref (branch, tag, or commit) as an argument after the command.

1. If a git ref was provided: run `git diff <ref>...HEAD` to get all changes introduced on the current branch since diverging from that ref. Also run `git log <ref>...HEAD --oneline` to understand the commit history.
2. If no git ref was provided: run `git diff` to get unstaged changes and `git diff --staged` for staged changes.
3. Review from the diff. Open other files only to check a specific suspicion, and read only the relevant range. Do not read whole files for background or review unchanged code.
4. Rank issues by severity and print as an ordered list with severity labels, e.g.:
   ```
   1. [Critical] Missing input validation in auth handler
   2. [Medium] Duplicated logic across X and Y
   3. [Low] Inconsistent naming in Z module
   ```
   Then ask the user: 1) fix all, 2) fix selected (specify numbers), or 3) generate a plan.


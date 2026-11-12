---
name: ww-update-docs
description: Update CHANGELOG fragments, README, and other docs to reflect changes since a given git ref (defaults to uncommitted changes).
---

# Goal
Update documentation in this repository to reflect recent code changes.

# Scope

This skill only touches documentation. Do not:
- change code, tests, or config (except docs embedded in them, e.g. module docstrings that are clearly documentation)
- compile changelog fragments into CHANGELOG.md (that happens at release time)
- commit, stage, or push anything

# Steps

## 1. Determine the diff range

The user may provide a git ref (branch, tag, or commit) as an argument.

If a ref was provided:
```
git diff <ref>...HEAD      # changes on this branch since diverging from <ref>
git diff HEAD              # uncommitted changes (staged + unstaged)
git log <ref>..HEAD --oneline
```

If no ref was provided ask the user which ref to compare against and stop until they answer.

## 2. Identify the docs to update

Find tracked documentation:
```
git ls-files '*.md' '*.rst'
```

Then determine which changelog convention (if any) the repo uses, rather than assuming:
- `changelog.d/` directory, or `[tool.towncrier]` in `pyproject.toml` → towncrier-style fragments
- `.changeset/` → changesets
- only `CHANGELOG.md`, no fragment tooling → edit `CHANGELOG.md` directly

**If fragment tooling is in use, do not edit `CHANGELOG.md`.** Write a fragment instead.

Before creating a fragment, read an existing fragment and the tool's config to get the filename convention and the allowed type names. Towncrier's default is `<issue>.<type>.md`, but both the pattern and the type set are configurable. Do not invent a filename. If the convention requires an issue/PR number that you cannot determine from the branch name, commits, or the user's prompt, ask for it.

Also skim `pyproject.toml` and CI pipeline config (`.gitlab-ci.yml`, `.github/workflows/`) for doc-related steps (doc builds, changelog checks, lint rules) that constrain what you write.

## 3. Review the changes

Read the diff and the commit messages. Work out what changed from the user's perspective: new or removed behaviour, changed interfaces, changed defaults, new config, breaking changes. Ignore pure refactors and internal changes that have no user-visible effect unless the repo's changelog clearly records those too.

## 4. Clarify only if needed

If the intent of a change is not recoverable from the diff and commit messages and it matters for what you write, ask. Batch all questions into a single round rather than asking one at a time. Otherwise skip this step.

## 5. Update the documentation

Make the edits. This may include creating new files such as changelog fragments.

Constraints:
- Document only what is in the diff. Do not speculate about features, roadmap, or version numbers that are not present.
- Match the existing voice, structure, and formatting of each file you edit.
- Prefer concision and technical accuracy over prose. Be matter-of-fact and avoid AI writing tropes (em dashes, "it's not X, it's Y", "genuinely", "seamlessly", and similar).
- If documentation is now stale or obsolete, propose the deletion to the user and wait for confirmation. Do not delete docs on your own.

## 6. Summarize

List the files created, modified, or proposed for deletion, each with a one-line note on what changed. Flag anything you were unsure about or deliberately left alone.

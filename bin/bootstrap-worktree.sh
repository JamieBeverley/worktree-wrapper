#!/usr/bin/env bash
# bootstrap-worktree.sh — set up a freshly created git worktree.
#
#   cd ~/src/myrepo-worktree && bootstrap-worktree.sh
#
# Runs sync-claude-files from the main worktree into this one, then symlinks
# the gitignored local-dev bits (.envrc, .hide/) that a new worktree misses.
# Pass -u to use an explicit upstream, e.g. for a second clone of a repo:
#
#   cd ~/src/myrepo-clone2 && bootstrap-worktree.sh -u ~/src/myrepo
#
set -euo pipefail

usage() {
  cat >&2 <<'EOF'
usage: bootstrap-worktree.sh [-n] [-f] [-u upstream-dir] [worktree-dir]

Links Claude/agent config plus .envrc and .hide/ from the upstream repo into
this worktree. Defaults to the current directory.

  -n, --dry-run    print what would be linked, change nothing
  -f, --force      replace existing files/symlinks in the worktree
  -u, --upstream   repo to link from (default: the main worktree of a linked
                   worktree); use for separate clones
EOF
  exit 2
}

dry_run=false
force=false
upstream_arg=

while [[ $# -gt 0 ]]; do
  case "$1" in
    -n|--dry-run) dry_run=true; shift ;;
    -f|--force)   force=true; shift ;;
    -u|--upstream)
      [[ $# -ge 2 ]] || usage
      upstream_arg=$2; shift 2 ;;
    -h|--help)    usage ;;
    --)           shift; break ;;
    -*)           echo "bootstrap-worktree: unknown option: $1" >&2; usage ;;
    *)            break ;;
  esac
done

[[ $# -le 1 ]] || usage

wt=$(cd -- "${1:-.}" 2>/dev/null && pwd -P) || {
  echo "bootstrap-worktree: no such directory: $1" >&2
  exit 1
}

git -C "$wt" rev-parse --git-dir >/dev/null 2>&1 || {
  echo "bootstrap-worktree: not a git repo: $wt" >&2
  exit 1
}

if [[ -n "$upstream_arg" ]]; then
  upstream=$(cd -- "$upstream_arg" 2>/dev/null && pwd -P) || {
    echo "bootstrap-worktree: no such directory: $upstream_arg" >&2
    exit 1
  }
  [[ "$upstream" != "$wt" ]] || {
    echo "bootstrap-worktree: upstream and worktree are the same: $wt" >&2
    exit 1
  }
else
  # In a linked worktree the per-worktree git dir (.git/worktrees/<name>) differs
  # from the shared one; the shared dir's parent is the main worktree.
  git_dir=$(cd -- "$wt" && cd -- "$(git rev-parse --git-dir)" && pwd -P)
  common_dir=$(cd -- "$wt" && cd -- "$(git rev-parse --git-common-dir)" && pwd -P)

  [[ "$git_dir" != "$common_dir" ]] || {
    echo "bootstrap-worktree: $wt is the main worktree, not a linked one (use -u for a clone)" >&2
    exit 1
  }

  upstream=$(dirname -- "$common_dir")

  if [[ ! -d "$upstream" || "$(basename -- "$common_dir")" != .git ]]; then
    echo "bootstrap-worktree: cannot locate the upstream worktree for $wt" >&2
    exit 1
  fi
fi

echo "upstream: $upstream"
echo "worktree: $wt"

sync=$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/sync-claude-files
[[ -x "$sync" ]] || sync=sync-claude-files

sync_args=()
$dry_run && sync_args+=(--dry-run)
$force && sync_args+=(--force)

"$sync" "${sync_args[@]}" "$upstream" "$wt"

link_one() {
  local rel="$1" target="$upstream/$1" path="$wt/$1"

  [[ -e "$target" || -L "$target" ]] || return 0

  if [[ -e "$path" || -L "$path" ]]; then
    if [[ -L "$path" && "$(readlink -- "$path")" == "$target" ]]; then
      return 0
    fi
    if ! $force; then
      echo "skip   $rel (exists; use -f to replace)" >&2
      return 0
    fi
    $dry_run || rm -rf -- "$path"
  fi

  echo "link   $rel -> $target"
  $dry_run || ln -s -- "$target" "$path"
}

for rel in .envrc .hide; do
  link_one "$rel"
done

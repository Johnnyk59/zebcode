#!/bin/bash
# SessionStart hook: fetches Claude Code skills from external GitHub repos
# listed in .claude/skill-repos.txt and makes them available under
# .claude/skills/. These are tools for Claude to use while developing this
# project — not part of ZebOS — so both the cache and the fetched skills
# are gitignored and never committed.
set -euo pipefail

PROJECT_DIR="${CLAUDE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
CONFIG_FILE="$PROJECT_DIR/.claude/skill-repos.txt"
CACHE_DIR="$PROJECT_DIR/.claude/skills-cache"
SKILLS_DIR="$PROJECT_DIR/.claude/skills"

if [ ! -f "$CONFIG_FILE" ]; then
  exit 0
fi

mkdir -p "$CACHE_DIR" "$SKILLS_DIR"

while IFS= read -r repo_url || [ -n "$repo_url" ]; do
  repo_url="$(echo "$repo_url" | sed 's/#.*//' | xargs)"
  [ -z "$repo_url" ] && continue

  repo_name="$(basename "$repo_url" .git)"
  clone_dir="$CACHE_DIR/$repo_name"

  if [ -d "$clone_dir/.git" ]; then
    git -C "$clone_dir" pull --ff-only --quiet || echo "Warning: failed to update $repo_url" >&2
  else
    rm -rf "$clone_dir"
    git clone --depth 1 --quiet "$repo_url" "$clone_dir" || {
      echo "Warning: failed to clone $repo_url" >&2
      continue
    }
  fi

  if [ -d "$clone_dir/skills" ]; then
    cp -R "$clone_dir/skills/." "$SKILLS_DIR/"
  fi
done < "$CONFIG_FILE"

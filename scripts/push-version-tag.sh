#!/usr/bin/env bash
# Configures the GitHub Actions identity and pushes the computed version tag.
# Used by .github/workflows/official_build_pipeline.yml.
set -euo pipefail

TAG="${1:-}"
if [ -z "$TAG" ]; then
  echo "Usage: bash scripts/push-version-tag.sh <tag>" >&2
  exit 1
fi

git config user.name "github-actions[bot]"
git config user.email "github-actions[bot]@users.noreply.github.com"
if git show-ref --verify --quiet "refs/tags/$TAG"; then
  if [ "$(git rev-parse "refs/tags/${TAG}^{commit}")" != "$(git rev-parse HEAD)" ]; then
    echo "Tag $TAG already exists on a different commit; refusing to move it." >&2
    exit 1
  fi
  echo "Tag $TAG already points to HEAD; reusing it."
else
  git tag "$TAG"
fi
git push origin "refs/tags/$TAG"

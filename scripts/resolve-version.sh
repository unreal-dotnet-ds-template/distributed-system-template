#!/usr/bin/env bash
# Selects the semantic-version bump from commits since the last version tag.
# Used by .github/workflows/official_build_pipeline.yml.
set -euo pipefail

OUTPUT_FILE="${1:-${GITHUB_OUTPUT:-}}"
if [ -z "$OUTPUT_FILE" ]; then
  echo "Usage: bash scripts/resolve-version.sh <github-output-file>" >&2
  exit 1
fi

if LAST_TAG=$(git describe --tags --abbrev=0 --match="v[0-9]*" 2>/dev/null); then
  # Git may choose an older tag when several version tags point at the same commit.
  STABLE_TAG=$(git tag --points-at "${LAST_TAG}^{commit}" --list 'v[0-9]*' --sort=-version:refname |
    awk '/^v[0-9]+[.][0-9]+[.][0-9]+$/ && !found { tag=$0; found=1 } END { print tag }')
  if [ -n "$STABLE_TAG" ]; then
    LAST_TAG="$STABLE_TAG"
  fi
  echo "Last tag: $LAST_TAG"
  if [ -n "$STABLE_TAG" ] && [ "$(git rev-parse "${LAST_TAG}^{commit}")" = "$(git rev-parse HEAD)" ]; then
    VERSION="${LAST_TAG#v}"
    {
      echo "type=existing"
      echo "version=$VERSION"
      echo "tag=$LAST_TAG"
    } >> "$OUTPUT_FILE"
    echo "Reusing existing tag: $LAST_TAG"
    exit 0
  fi
  COMMITS=$(git log "${LAST_TAG}..HEAD" --format="%s%n%b")
else
  echo "No existing tag found. Inspecting all commits up to HEAD."
  COMMITS=$(git log HEAD --format="%s%n%b")
  LAST_TAG="v0.0.0"
fi

if echo "$COMMITS" | grep -qE "(BREAKING CHANGE|feat!|fix!)"; then
  BUMP_TYPE=major
elif echo "$COMMITS" | grep -qE "^feat(\([^)]+\))?:"; then
  BUMP_TYPE=minor
else
  BUMP_TYPE=patch
fi

VERSION="${LAST_TAG#v}"
BASE_VERSION="${VERSION%%-*}"
IFS=. read -r MAJOR MINOR PATCH <<< "$BASE_VERSION"

MAJOR=${MAJOR:-0}
MINOR=${MINOR:-0}
PATCH=${PATCH:-0}

case "$BUMP_TYPE" in
  major) MAJOR=$((MAJOR + 1)); MINOR=0; PATCH=0 ;;
  minor) MINOR=$((MINOR + 1)); PATCH=0 ;;
  patch) PATCH=$((PATCH + 1)) ;;
esac

VERSION="$MAJOR.$MINOR.$PATCH"
{
  echo "type=$BUMP_TYPE"
  echo "version=$VERSION"
  echo "tag=v$VERSION"
} >> "$OUTPUT_FILE"

echo "Bump type: $BUMP_TYPE"
echo "Next version: $VERSION"

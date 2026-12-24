#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
TEST_DIR=$(mktemp -d)
trap 'rm -rf -- "$TEST_DIR"' EXIT

git init --bare --quiet "$TEST_DIR/remote.git"
git init --quiet "$TEST_DIR/repo"
cd "$TEST_DIR/repo"
git config user.name "Versioning Test"
git config user.email "versioning-test@example.invalid"
git remote add origin "$TEST_DIR/remote.git"
git commit --quiet --allow-empty -m "Initial commit"
git tag v3.2.0
git tag v3.2.1
git push --quiet origin refs/tags/v3.2.0 refs/tags/v3.2.1
git commit --quiet --allow-empty -m "fix: patch"

OUTPUT="$TEST_DIR/output"
bash "$ROOT/scripts/resolve-version.sh" "$OUTPUT"
grep -qx 'type=patch' "$OUTPUT"
grep -qx 'tag=v3.2.2' "$OUTPUT"
bash "$ROOT/scripts/push-version-tag.sh" v3.2.2

: > "$OUTPUT"
bash "$ROOT/scripts/resolve-version.sh" "$OUTPUT"
grep -qx 'type=existing' "$OUTPUT"
grep -qx 'version=3.2.2' "$OUTPUT"
grep -qx 'tag=v3.2.2' "$OUTPUT"
bash "$ROOT/scripts/push-version-tag.sh" v3.2.2

if bash "$ROOT/scripts/push-version-tag.sh" v3.2.1; then
  echo "Expected a tag on a different commit to be rejected." >&2
  exit 1
fi

git commit --quiet --allow-empty -m "feat: feature"
: > "$OUTPUT"
bash "$ROOT/scripts/resolve-version.sh" "$OUTPUT"
grep -qx 'type=minor' "$OUTPUT"
grep -qx 'tag=v3.3.0' "$OUTPUT"

echo "Versioning tests passed."

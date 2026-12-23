#!/bin/bash
# Copies code/solution.cpp to migrations/codes/<tag>.cpp, then commits and pushes that file.
# The second line of solution.cpp must look like: // tag: leetcode/find_max_path
#
# Usage: code-migrate.sh [--no-push]

die() { echo "Error: $*" >&2; exit 1; }

case "$1" in
    "") push=1 ;;
    --no-push) push=0 ;;
    *) die "unknown option '$1'. Usage: code-migrate.sh [--no-push]" ;;
esac

# Go to the repository root
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1

tag=$(sed -n '2s/.*tag: *\([^[:space:]]*\).*/\1/p' code/solution.cpp)
[ -n "$tag" ] || die "line 2 of code/solution.cpp has no tag. Example: // tag: leetcode/find_max_path"
case "/$tag/" in
    */../*|*//*) die "invalid tag '$tag'" ;;
esac

if grep -qE '^(<<<<<<<|>>>>>>>)' code/solution.cpp; then
    die "code/solution.cpp has merge conflict markers. Resolve them first."
fi

target="migrations/codes/$tag.cpp"
mkdir -p "$(dirname "$target")"
cp code/solution.cpp "$target" || exit 1
echo "Copied to $target"

git add -- "$target" || exit 1
if git diff --cached --quiet -- "$target"; then
    echo "No changes to commit."
    exit 0
fi

# Commit only this file, even if other files are staged
git commit -m "Added $(basename "$target") from solution.cpp to $(dirname "$tag") folder" -- "$target" || exit 1
if [ $push = 1 ]; then git push origin HEAD; fi

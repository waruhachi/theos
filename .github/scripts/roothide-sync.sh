#!/usr/bin/env bash
# Merges the latest roothide/theos into this fork.
#
# RootHide rewrites its history on every sync, so merging its branch directly conflicts each time.
# Each RootHide version is imported as a commit on top of the previous import instead, so git only
# sees what RootHide changed in between and the fork's own changes stay. The import also links to
# RootHide's own commit, so GitHub doesn't count the fork as behind.
set -euo pipefail

subject="chore: import roothide"

git fetch --quiet https://github.com/roothide/theos.git master
new=$(git rev-parse FETCH_HEAD)
last=$(git log -1 --format=%H --grep="^$subject ")

if git merge-base --is-ancestor "$new" HEAD; then
	echo "Already up to date with roothide/theos@$new"
	exit 0
fi

if [ -z "$last" ]; then
	echo "::error::The last RootHide import is missing from the history."
	exit 1
fi

# RootHide's workflows are for its own repository, and the token can't change workflows anyway.
index=$(mktemp -d)/index
GIT_INDEX_FILE=$index git read-tree "$new"
GIT_INDEX_FILE=$index git rm -r --quiet --cached --force --ignore-unmatch .github
tree=$(GIT_INDEX_FILE=$index git write-tree)
import=$(git commit-tree "$tree" -p "$last" -p "$new" -m "$subject ${new:0:7}" -m "roothide/theos@$new")

if ! git merge --no-ff -m "chore: sync with roothide" "$import"; then
	echo "::error::RootHide changed the same lines as this fork: $(git diff --name-only --diff-filter=U | tr '\n' ' ')"
	exit 1
fi

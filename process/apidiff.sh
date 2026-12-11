#!/bin/bash
# usage: apidiff.sh OLDREF NEWREF  -> prints module API diff (exported, non-internal packages)
set -e
OLD=$1; NEW=${2:-HEAD}; R=/workspace/release; T=$(mktemp -d)
git -C $R/repo worktree add -q --detach $T/old $OLD
git -C $R/repo worktree add -q --detach $T/new $NEW
(cd $T/old && $R/bin/apidiff -m -w $T/old.exp github.com/parquet-go/parquet-go)
(cd $T/new && $R/bin/apidiff -m -w $T/new.exp github.com/parquet-go/parquet-go)
$R/bin/apidiff -m $T/old.exp $T/new.exp
git -C $R/repo worktree remove --force $T/old; git -C $R/repo worktree remove --force $T/new; rm -rf $T

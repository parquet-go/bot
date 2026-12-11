#!/bin/bash
set -e
OLD=$1; NEW=$2; R=/workspace/release; T=$(mktemp -d)
cd $R/repo && git fetch -q origin --tags && cd -
git -C $R/repo worktree add -q --detach $T/old $OLD
git -C $R/repo worktree add -q --detach $T/new $NEW
run() { name=$1; shift
  (cd $T/old && env "$@" $R/bin/apidiff -m -w $T/old.$name.exp github.com/parquet-go/parquet-go)
  (cd $T/new && env "$@" $R/bin/apidiff -m -w $T/new.$name.exp github.com/parquet-go/parquet-go)
  echo "=== $name"; $R/bin/apidiff -m $T/old.$name.exp $T/new.$name.exp
}
run amd64 GOOS=linux GOARCH=amd64
run arm64 GOOS=linux GOARCH=arm64
run s390x GOOS=linux GOARCH=s390x
run darwin GOOS=darwin GOARCH=arm64
run purego GOOS=linux GOARCH=amd64 GOFLAGS=-tags=purego
run simd GOOS=linux GOARCH=amd64 GOEXPERIMENT=simd
git -C $R/repo worktree remove --force $T/old; git -C $R/repo worktree remove --force $T/new; rm -rf $T

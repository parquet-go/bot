#!/usr/bin/env bash
# Usage: prlock.sh acquire N <owner-label> | release N | status N
# Atomic per-PR lock (mkdir). Locks older than 3 hours are treated as stale and taken over.
set -u
cmd=$1; n=$2; d=/workspace/prs/locks/pr-$n
case $cmd in
acquire)
  if mkdir "$d" 2>/dev/null; then echo "${3:-run} $(date -Is)" > "$d/owner"; echo ACQUIRED; exit 0; fi
  age=$(( $(date +%s) - $(stat -c %Y "$d") ))
  if [ "$age" -gt 10800 ]; then rm -rf "$d" && mkdir "$d" 2>/dev/null && { echo "${3:-run} $(date -Is) (took stale lock)" > "$d/owner"; echo ACQUIRED; exit 0; }; fi
  echo "LOCKED by $(cat "$d/owner" 2>/dev/null)"; exit 1;;
release) rm -rf "$d"; echo RELEASED;;
status) [ -d "$d" ] && echo "LOCKED by $(cat "$d/owner")" || echo FREE;;
esac

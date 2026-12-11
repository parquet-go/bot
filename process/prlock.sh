#!/usr/bin/env bash
# Usage: prlock.sh acquire N <owner-label> | release N [<owner-label>] | status N
# Atomic per-PR lock (mkdir). Locks older than 3 hours are stale and taken over atomically.
# Fails closed: anything unexpected during acquire prints LOCKED and exits 1.
set -u
cmd=${1:-}; n=${2:-}
base=/workspace/prs/locks; d=$base/pr-$n
[[ "$n" =~ ^[0-9]+$ ]] || { echo "LOCKED (bad PR number '$n')"; exit 1; }
mkdir -p "$base" 2>/dev/null || { echo "LOCKED (cannot create $base)"; exit 1; }
case $cmd in
acquire)
  label=${3:-run}
  if mkdir "$d" 2>/dev/null; then
    echo "$label $(date -Is)" > "$d/owner" || { rm -rf "$d"; echo "LOCKED (cannot write owner)"; exit 1; }
    echo ACQUIRED; exit 0
  fi
  mt=$(stat -c %Y "$d" 2>/dev/null) || { echo "LOCKED (lock vanished, retry)"; exit 1; }
  if [ $(( $(date +%s) - mt )) -gt 10800 ]; then
    # Takeover is serialized by a second mkdir lock; the winner re-checks staleness before replacing.
    t=$d.takeover
    if [ -d "$t" ] && [ $(( $(date +%s) - $(stat -c %Y "$t" 2>/dev/null || date +%s) )) -gt 60 ]; then rmdir "$t" 2>/dev/null; fi
    if mkdir "$t" 2>/dev/null; then
      mt2=$(stat -c %Y "$d" 2>/dev/null || echo 0)
      if [ "$mt2" = "$mt" ] && rm -rf "$d" && mkdir "$d" 2>/dev/null; then
        echo "$label $(date -Is) (took stale lock)" > "$d/owner" || { rm -rf "$d"; rmdir "$t" 2>/dev/null; echo "LOCKED (cannot write owner)"; exit 1; }
        rmdir "$t" 2>/dev/null; echo ACQUIRED; exit 0
      fi
      rmdir "$t"
    fi
  fi
  echo "LOCKED by $(cat "$d/owner" 2>/dev/null || echo unknown)"; exit 1;;
release)
  [ -d "$d" ] || { echo "RELEASED (was not held)"; exit 0; }
  if [ -n "${3:-}" ]; then
    owner=$(cat "$d/owner" 2>/dev/null)
    case "$owner" in "$3 "*|"$3") ;; *) echo "NOT OWNER: held by ${owner:-unknown}"; exit 1;; esac
  else
    echo "WARNING: release without owner label (pass the label used to acquire)" >&2
  fi
  rm -rf "$d"; echo RELEASED;;
status) [ -d "$d" ] && echo "LOCKED by $(cat "$d/owner" 2>/dev/null || echo unknown)" || echo FREE;;
*) echo "usage: prlock.sh acquire N <owner> | release N [<owner>] | status N" >&2; exit 2;;
esac

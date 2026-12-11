#!/usr/bin/env bash
# Usage: prlock.sh acquire N <owner-label> | release N [<owner-label>] | status N
# Atomic per-PR lock (mkdir). Locks older than 3 hours are stale and taken over atomically.
# Fails closed: anything unexpected during acquire prints LOCKED and exits 1.
# The lock directory is only ever published complete (with its owner file) by an atomic
# rename, so it never exists without an owner file.
set -u
cmd=${1:-}; n=${2:-}
base=/workspace/prs/locks; d=$base/pr-$n
[[ "$n" =~ ^[0-9]+$ ]] || { echo "LOCKED (bad PR number '$n')"; exit 1; }
mkdir -p "$base" 2>/dev/null || { echo "LOCKED (cannot create $base)"; exit 1; }
case $cmd in
acquire)
  label=${3:-run}
  # A lock counts as held if it exists at all, even as an empty directory.
  held() { [ -e "$d" ] || [ -L "$d" ]; }
  # Prepare a private temp lock dir with its owner file already written.
  prep() {
    tmp=$(mktemp -d "$base/.pr-$n.XXXXXX" 2>/dev/null) || return 1
    echo "$label $(date -Is)$1" > "$tmp/owner" || { rm -rf "$tmp"; tmp=; return 1; }
  }
  # Claim $d only if it does not exist (mv would otherwise replace an empty directory).
  claim() { ! held && mv -T "$tmp" "$d" 2>/dev/null; }
  tmp=$(mktemp -d "$base/.pr-$n.XXXXXX" 2>/dev/null) || { echo "LOCKED (cannot create temp lock)"; exit 1; }
  echo "$label $(date -Is)" > "$tmp/owner" || { rm -rf "$tmp"; echo "LOCKED (cannot write owner)"; exit 1; }
  if claim; then echo ACQUIRED; exit 0; fi
  rm -rf "$tmp"
  held || { echo "LOCKED (lock vanished, retry)"; exit 1; }
  mt=$(stat -c %Y "$d" 2>/dev/null) || { echo "LOCKED (lock vanished, retry)"; exit 1; }
  if [ $(( $(date +%s) - mt )) -gt 10800 ]; then
    # Takeover is serialized by a second mkdir lock; the winner re-checks staleness before replacing.
    t=$d.takeover
    if [ -d "$t" ] && [ $(( $(date +%s) - $(stat -c %Y "$t" 2>/dev/null || date +%s) )) -gt 60 ]; then rmdir "$t" 2>/dev/null; fi
    if mkdir "$t" 2>/dev/null; then
      t_ino=$(stat -c %i "$t" 2>/dev/null)
      # Remove $t only if it is still the one we created.
      drop_t() { [ -n "$t_ino" ] && [ "$(stat -c %i "$t" 2>/dev/null)" = "$t_ino" ] && rmdir "$t" 2>/dev/null; return 0; }
      # Build the replacement lock before removing the stale one.
      if ! prep " (took stale lock)"; then
        drop_t; echo "LOCKED (cannot write owner)"; exit 1
      fi
      mt2=$(stat -c %Y "$d" 2>/dev/null || echo 0)
      if [ "$mt2" = "$mt" ] && rm -rf "$d" && claim; then
        drop_t; echo ACQUIRED; exit 0
      fi
      # Lost the race (or $d changed): never touch $d here.
      rm -rf "$tmp"; drop_t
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

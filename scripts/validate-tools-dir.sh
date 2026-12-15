#!/usr/bin/env bash
#
# Validate that a .tools/ directory conforms to the .tools/ Directory Specification.
# https://github.com/tools-dir/spec/blob/main/spec.md
#
# Usage: validate-tools-dir.sh [path-to-.tools]
#   path-to-.tools defaults to ./.tools
#
# Exit codes:
#   0  the directory conforms
#   1  the directory does not conform (or does not exist)
#   2  usage error, or the directory could not be read

set -u
export LC_ALL=C

usage() {
  echo "Usage: $(basename -- "$0") [path-to-.tools]" >&2
  echo "  Validates a .tools/ directory against the .tools/ specification." >&2
  echo "  path-to-.tools defaults to ./.tools" >&2
}

case "${1-}" in
  -h|--help)
    usage
    exit 0
    ;;
esac

if [ "$#" -gt 1 ] || { [ "$#" -eq 1 ] && [ -z "$1" ]; }; then
  usage
  exit 2
fi

target="${1:-.tools}"

errors=0
fail() {
  echo "FAIL: $1"
  errors=$((errors + 1))
}

finish() {
  if [ "$errors" -gt 0 ]; then
    echo "Result: NOT CONFORMING ($errors problem(s))"
    exit 1
  fi
  echo "Result: CONFORMING"
  exit 0
}

# Lowercase ASCII letters only, so results match the PowerShell script on every platform.
to_lower() {
  printf '%s' "$1" | tr 'A-Z' 'a-z'
}

echo "Validating: $target"

# Check 1: the directory exists.
if [ ! -e "$target" ]; then
  fail "'$target' does not exist."
  finish
fi
if [ ! -d "$target" ]; then
  fail "'$target' is not a directory."
  finish
fi
# An unreadable directory would otherwise look empty (and so conforming). Try to list it,
# because permission tests such as [ -r ] don't reflect Windows ACLs under Git Bash.
if [ ! -r "$target" ] || [ ! -x "$target" ] || ! ls -A -- "$target" >/dev/null 2>&1; then
  echo "ERROR: '$target' could not be read; check its permissions." >&2
  exit 2
fi

# Resolve the path so that arguments such as ".", ".." or ".tools/." name the real directory.
# Use the logical path (not pwd -P) so a symlinked .tools is judged by its own name.
abs="$(cd -- "$target" && pwd)"
name="${abs##*/}"
parent="${abs%/*}"
[ -n "$parent" ] || parent="/"

# Check 2: the directory is named exactly ".tools" (case sensitive).
# Read the real on-disk name from the parent directory so that a case-insensitive
# file system (Windows, macOS) can't make ".TOOLS" pass as ".tools".
if [ "$name" != ".tools" ]; then
  fail "directory is named '$name'; it must be named '.tools' (case sensitive)."
else
  actual=""
  for entry in "$parent"/.[!.]* "$parent"/..?*; do
    [ -e "$entry" ] || [ -L "$entry" ] || continue
    base="${entry##*/}"
    if [ "$base" = ".tools" ]; then
      actual=".tools"
      break
    fi
    if [ "$(to_lower "$base")" = ".tools" ]; then
      actual="$base"
    fi
  done
  if [ "$actual" != ".tools" ]; then
    fail "directory is named '${actual:-unknown}' on disk; it must be named '.tools' (case sensitive)."
  fi
fi

# Checks 3-5: inspect every entry directly within the directory, hidden ones included.
for entry in "$abs"/* "$abs"/.[!.]* "$abs"/..?*; do
  # Skip glob patterns that matched nothing (but keep broken symlinks).
  [ -e "$entry" ] || [ -L "$entry" ] || continue
  base="${entry##*/}"

  if [ -L "$entry" ] && [ ! -e "$entry" ]; then
    fail "'$base' is a broken link."
  elif [ -d "$entry" ]; then
    # Directories (including links to directories) are tool directories.
    # Check 4: subdirectories must not start with a period.
    case "$base" in
      .*) fail "subdirectory '$base/' must not begin with a period." ;;
    esac
    # Check 5: tool directory names must be lowercase (spec section 5).
    case "$base" in
      *[A-Z]*) fail "subdirectory '$base/' must use lowercase characters." ;;
    esac
  else
    # Check 3: no files other than an optional README.md (case insensitive).
    if [ "$(to_lower "$base")" != "readme.md" ]; then
      fail "file '$base' is not allowed directly within .tools/ (only README.md is permitted)."
    fi
  fi
done

finish

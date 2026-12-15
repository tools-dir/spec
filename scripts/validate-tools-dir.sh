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
#   1  the directory does not conform
#   2  usage error

set -u

usage() {
  echo "Usage: $(basename "$0") [path-to-.tools]" >&2
  echo "  Validates a .tools/ directory against the .tools/ specification." >&2
  echo "  path-to-.tools defaults to ./.tools" >&2
}

case "${1:-}" in
  -h|--help)
    usage
    exit 0
    ;;
esac

if [ "$#" -gt 1 ]; then
  usage
  exit 2
fi

target="${1:-.tools}"
# Remove trailing slashes (but keep a lone "/").
while [ "${#target}" -gt 1 ] && [ "${target%/}" != "$target" ]; do
  target="${target%/}"
done

errors=0
fail() {
  echo "FAIL: $1"
  errors=$((errors + 1))
}

echo "Validating: $target"

# Check 1: the directory exists.
if [ ! -e "$target" ]; then
  fail "'$target' does not exist."
  echo "Result: NOT CONFORMING ($errors problem(s))"
  exit 1
fi
if [ ! -d "$target" ]; then
  fail "'$target' is not a directory."
  echo "Result: NOT CONFORMING ($errors problem(s))"
  exit 1
fi

# Check 2: the directory is named exactly ".tools" (case sensitive).
# Read the real on-disk name from the parent directory so that a case-insensitive
# file system (Windows, macOS) can't make ".TOOLS" pass as ".tools".
name="$(basename -- "$target")"
parent="$(dirname -- "$target")"
if [ "$name" != ".tools" ]; then
  fail "directory is named '$name'; it must be named '.tools' (case sensitive)."
else
  found_exact=0
  for entry in "$parent"/.[!.]* "$parent"/..?*; do
    [ -e "$entry" ] || [ -L "$entry" ] || continue
    if [ "$(basename -- "$entry")" = ".tools" ]; then
      found_exact=1
      break
    fi
  done
  if [ "$found_exact" -eq 0 ]; then
    actual=""
    for entry in "$parent"/.[!.]* "$parent"/..?*; do
      [ -e "$entry" ] || continue
      base="$(basename -- "$entry")"
      if [ "$(printf '%s' "$base" | tr '[:upper:]' '[:lower:]')" = ".tools" ]; then
        actual="$base"
        break
      fi
    done
    fail "directory is named '${actual:-unknown}' on disk; it must be named '.tools' (case sensitive)."
  fi
fi

# Checks 3-5: inspect every entry directly within the directory, hidden ones included.
for entry in "$target"/* "$target"/.[!.]* "$target"/..?*; do
  # Skip glob patterns that matched nothing (but keep broken symlinks).
  [ -e "$entry" ] || [ -L "$entry" ] || continue
  base="$(basename -- "$entry")"

  # Directories (including symlinks to directories) are tool directories.
  if [ -d "$entry" ]; then
    # Check 4: subdirectories must not start with a period.
    case "$base" in
      .*) fail "subdirectory '$base/' must not begin with a period." ;;
    esac
    # Check 5: tool directory names must be lowercase (spec section 5).
    if [ "$base" != "$(printf '%s' "$base" | tr '[:upper:]' '[:lower:]')" ]; then
      fail "subdirectory '$base/' must use lowercase characters."
    fi
  else
    # Check 3: no files other than an optional README.md (case insensitive).
    if [ "$(printf '%s' "$base" | tr '[:upper:]' '[:lower:]')" != "readme.md" ]; then
      fail "file '$base' is not allowed directly within .tools/ (only README.md is permitted)."
    fi
  fi
done

if [ "$errors" -gt 0 ]; then
  echo "Result: NOT CONFORMING ($errors problem(s))"
  exit 1
fi

echo "Result: CONFORMING"
exit 0

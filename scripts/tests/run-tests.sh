#!/usr/bin/env bash
#
# Tests for scripts/validate-tools-dir.sh and scripts/validate-tools-dir.ps1.
#
# Builds fixture directories in a temporary location and runs both validators against
# each one, asserting the exit code. The PowerShell validator is tested when `pwsh` is
# available and skipped otherwise.
#
# Usage: bash scripts/tests/run-tests.sh

set -u

script_dir="$(cd "$(dirname "$0")/.." && pwd)"
bash_validator="$script_dir/validate-tools-dir.sh"
ps_validator="$script_dir/validate-tools-dir.ps1"

have_pwsh=0
if command -v pwsh >/dev/null 2>&1; then
  have_pwsh=1
else
  echo "NOTE: pwsh not found; PowerShell validator tests will be skipped."
fi

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

passed=0
failed=0

# new_fixture <name> -> creates and prints a fresh fixture parent directory
new_fixture() {
  local dir="$work/$1"
  mkdir -p "$dir"
  printf '%s' "$dir"
}

# run_case <description> <expected-exit> <expected-fail-count> <fixture-dir> [path-arg]
# Runs each validator from within <fixture-dir>, passing [path-arg] if given, and checks the
# exit code and the number of "FAIL:" lines printed.
run_case() {
  local desc="$1" expected="$2" fails="$3" dir="$4"
  shift 4
  local actual output

  output="$(cd "$dir" && bash "$bash_validator" "$@" 2>&1)"
  actual=$?
  report "bash" "$desc" "$expected" "$actual" "$output" "$fails"

  if [ "$have_pwsh" -eq 1 ]; then
    output="$(cd "$dir" && pwsh -NoProfile -NonInteractive -File "$ps_validator" "$@" 2>&1)"
    actual=$?
    report "pwsh" "$desc" "$expected" "$actual" "$output" "$fails"
  fi
}

# report <shell> <description> <expected-exit> <actual-exit> <output> [expected-fail-count]
report() {
  local shell="$1" desc="$2" expected="$3" actual="$4" output="$5" fails="${6:-}"
  local count
  count="$(printf '%s\n' "$output" | grep -c '^FAIL:')"
  if [ "$actual" -eq "$expected" ] && { [ -z "$fails" ] || [ "$count" -eq "$fails" ]; }; then
    echo "ok   [$shell] $desc"
    passed=$((passed + 1))
  else
    echo "FAIL [$shell] $desc (expected exit $expected and ${fails:-any} FAIL line(s); got exit $actual and $count)"
    printf '%s\n' "$output" | sed 's/^/       | /'
    failed=$((failed + 1))
  fi
}

# --- Conforming --------------------------------------------------------------------

d="$(new_fixture empty)"; mkdir "$d/.tools"
run_case "empty .tools directory conforms" 0 0 "$d" .tools

d="$(new_fixture tool-dirs)"; mkdir -p "$d/.tools/claude/agents" "$d/.tools/vscode" "$d/.tools/visual-studio"
touch "$d/.tools/claude/settings.json" "$d/.tools/claude/.hidden-inside-tool-dir"
run_case "tool directories with nested content conform" 0 0 "$d" .tools

d="$(new_fixture readme)"; mkdir -p "$d/.tools/eslint"; touch "$d/.tools/README.md"
run_case "README.md directly within .tools conforms" 0 0 "$d" .tools

d="$(new_fixture readme-case)"; mkdir -p "$d/.tools/eslint"; touch "$d/.tools/ReadMe.MD"
run_case "README.md match is case insensitive" 0 0 "$d" .tools

d="$(new_fixture default-arg)"; mkdir -p "$d/.tools/claude"
run_case "defaults to ./.tools when no path is given" 0 0 "$d"

d="$(new_fixture trailing-slash)"; mkdir -p "$d/.tools/claude"
run_case "accepts a trailing slash on the path" 0 0 "$d" .tools/

d="$(new_fixture nested)"; mkdir -p "$d/repo/.tools/claude"
run_case "accepts a path to a .tools directory elsewhere" 0 0 "$d" repo/.tools

# --- Not conforming ----------------------------------------------------------------

d="$(new_fixture missing)"
run_case "missing directory fails" 1 1 "$d" .tools

d="$(new_fixture missing-default)"
run_case "missing default ./.tools fails" 1 1 "$d"

d="$(new_fixture is-file)"; touch "$d/.tools"
run_case "a file named .tools fails" 1 1 "$d" .tools

d="$(new_fixture wrong-name)"; mkdir -p "$d/tools/claude"
run_case "directory named 'tools' fails" 1 1 "$d" tools

d="$(new_fixture wrong-case)"; mkdir -p "$d/.Tools/claude"
run_case "directory named '.Tools' fails" 1 1 "$d" .Tools

# On a case-insensitive file system ".tools" resolves to ".Tools"; the validator must still
# report the real name. On a case-sensitive file system the path simply doesn't exist.
d="$(new_fixture wrong-case-on-disk)"; mkdir -p "$d/.TOOLS/claude"
run_case "'.tools' path that is '.TOOLS' on disk fails" 1 1 "$d" .tools

d="$(new_fixture stray-file)"; mkdir -p "$d/.tools/eslint"; touch "$d/.tools/eslint.json"
run_case "a file other than README.md fails" 1 1 "$d" .tools

d="$(new_fixture hidden-file)"; mkdir -p "$d/.tools/eslint"; touch "$d/.tools/.editorconfig"
run_case "a hidden file fails" 1 1 "$d" .tools

d="$(new_fixture readme-variant)"; mkdir -p "$d/.tools"; touch "$d/.tools/README.txt"
run_case "README.txt (not README.md) fails" 1 1 "$d" .tools

d="$(new_fixture dot-dir)"; mkdir -p "$d/.tools/.claude"
run_case "a subdirectory beginning with '.' fails" 1 1 "$d" .tools

d="$(new_fixture dot-dot-dir)"; mkdir -p "$d/.tools/..claude"
run_case "a subdirectory beginning with '..' fails" 1 1 "$d" .tools

d="$(new_fixture upper-dir)"; mkdir -p "$d/.tools/VSCode"
run_case "an uppercase subdirectory fails" 1 1 "$d" .tools

d="$(new_fixture spec-example)"; mkdir -p "$d/.tools/.claude" "$d/.tools/VSCode"
touch "$d/.tools/eslint.json" "$d/.tools/prettier.yaml"
run_case "the spec's section 12.2 non-conforming example fails" 1 4 "$d" .tools

d="$(new_fixture multiple)"; mkdir -p "$d/.tools/.Hidden" "$d/.tools/ok"; touch "$d/.tools/a.txt" "$d/.tools/b.txt"
run_case "every problem is reported, not just the first" 1 4 "$d" .tools

# --- Resolving the path ------------------------------------------------------------

d="$(new_fixture dot-arg)"; mkdir -p "$d/.tools/claude"
run_case "'.' from inside a valid .tools conforms" 0 0 "$d/.tools" .
run_case "'..' from inside a tool directory conforms" 0 0 "$d/.tools/claude" ..
run_case "'.tools/.' conforms" 0 0 "$d" .tools/.

d="$(new_fixture dot-arg-bad)"; mkdir -p "$d/tools"
run_case "'.' from inside a directory named 'tools' fails" 1 1 "$d/tools" .

# --- Links -------------------------------------------------------------------------

# Create a link to a directory: a junction on Windows, a symlink elsewhere.
make_dir_link() {
  case "$(uname -s)" in
    MINGW*|MSYS*|CYGWIN*)
      cmd //c mklink //J "$(cygpath -w "$1")" "$(cygpath -w "$2")" >/dev/null 2>&1 ;;
    *)
      ln -s "$2" "$1" ;;
  esac
}

d="$(new_fixture links)"; mkdir -p "$d/.tools" "$d/target"
if make_dir_link "$d/.tools/linked" "$d/target"; then
  run_case "a link to a directory is a tool directory" 0 0 "$d" .tools
  rmdir "$d/target"
  run_case "a broken link fails" 1 1 "$d" .tools
else
  echo "NOTE: could not create a directory link; link tests skipped."
fi

# --- Unreadable directory ----------------------------------------------------------

d="$(new_fixture unreadable)"; mkdir -p "$d/.tools/BAD"; touch "$d/.tools/junk.txt"
case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*)
    icacls "$(cygpath -w "$d/.tools")" //deny "$USERNAME:(RD)" >/dev/null 2>&1
    restore() { icacls "$(cygpath -w "$d/.tools")" //remove:d "$USERNAME" >/dev/null 2>&1; } ;;
  *)
    chmod 000 "$d/.tools"
    restore() { chmod 755 "$d/.tools"; } ;;
esac
if ! ls -A "$d/.tools" >/dev/null 2>&1; then
  run_case "an unreadable directory is an error, not conforming" 2 0 "$d" .tools
else
  echo "NOTE: could not make a directory unreadable (running as root?); test skipped."
fi
restore

# --- Usage -------------------------------------------------------------------------

d="$(new_fixture usage)"; mkdir -p "$d/.tools"
run_case "too many arguments is a usage error" 2 0 "$d" .tools extra
run_case "an empty path is a usage error" 2 0 "$d" ""
run_case "-h prints help" 0 0 "$d" -h

echo
echo "$passed passed, $failed failed"
[ "$failed" -eq 0 ]

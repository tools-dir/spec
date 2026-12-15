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

# run_case <description> <expected-exit> <fixture-dir> [path-arg]
# Runs each validator from within <fixture-dir>, passing [path-arg] if given.
run_case() {
  local desc="$1" expected="$2" dir="$3"
  shift 3
  local actual output

  output="$(cd "$dir" && bash "$bash_validator" "$@" 2>&1)"
  actual=$?
  report "bash" "$desc" "$expected" "$actual" "$output"

  if [ "$have_pwsh" -eq 1 ]; then
    output="$(cd "$dir" && pwsh -NoProfile -NonInteractive -File "$ps_validator" "$@" 2>&1)"
    actual=$?
    report "pwsh" "$desc" "$expected" "$actual" "$output"
  fi
}

report() {
  local shell="$1" desc="$2" expected="$3" actual="$4" output="$5"
  if [ "$actual" -eq "$expected" ]; then
    echo "ok   [$shell] $desc"
    passed=$((passed + 1))
  else
    echo "FAIL [$shell] $desc (expected exit $expected, got $actual)"
    printf '%s\n' "$output" | sed 's/^/       | /'
    failed=$((failed + 1))
  fi
}

# --- Conforming --------------------------------------------------------------------

d="$(new_fixture empty)"; mkdir "$d/.tools"
run_case "empty .tools directory conforms" 0 "$d" .tools

d="$(new_fixture tool-dirs)"; mkdir -p "$d/.tools/claude/agents" "$d/.tools/vscode" "$d/.tools/visual-studio"
touch "$d/.tools/claude/settings.json" "$d/.tools/claude/.hidden-inside-tool-dir"
run_case "tool directories with nested content conform" 0 "$d" .tools

d="$(new_fixture readme)"; mkdir -p "$d/.tools/eslint"; touch "$d/.tools/README.md"
run_case "README.md directly within .tools conforms" 0 "$d" .tools

d="$(new_fixture readme-case)"; mkdir -p "$d/.tools/eslint"; touch "$d/.tools/ReadMe.MD"
run_case "README.md match is case insensitive" 0 "$d" .tools

d="$(new_fixture default-arg)"; mkdir -p "$d/.tools/claude"
run_case "defaults to ./.tools when no path is given" 0 "$d"

d="$(new_fixture trailing-slash)"; mkdir -p "$d/.tools/claude"
run_case "accepts a trailing slash on the path" 0 "$d" .tools/

d="$(new_fixture nested)"; mkdir -p "$d/repo/.tools/claude"
run_case "accepts a path to a .tools directory elsewhere" 0 "$d" repo/.tools

# --- Not conforming ----------------------------------------------------------------

d="$(new_fixture missing)"
run_case "missing directory fails" 1 "$d" .tools

d="$(new_fixture missing-default)"
run_case "missing default ./.tools fails" 1 "$d"

d="$(new_fixture is-file)"; touch "$d/.tools"
run_case "a file named .tools fails" 1 "$d" .tools

d="$(new_fixture wrong-name)"; mkdir -p "$d/tools/claude"
run_case "directory named 'tools' fails" 1 "$d" tools

d="$(new_fixture wrong-case)"; mkdir -p "$d/.Tools/claude"
run_case "directory named '.Tools' fails" 1 "$d" .Tools

# On a case-insensitive file system ".tools" resolves to ".Tools"; the validator must still
# report the real name. On a case-sensitive file system the path simply doesn't exist.
d="$(new_fixture wrong-case-on-disk)"; mkdir -p "$d/.TOOLS/claude"
run_case "'.tools' path that is '.TOOLS' on disk fails" 1 "$d" .tools

d="$(new_fixture stray-file)"; mkdir -p "$d/.tools/eslint"; touch "$d/.tools/eslint.json"
run_case "a file other than README.md fails" 1 "$d" .tools

d="$(new_fixture hidden-file)"; mkdir -p "$d/.tools/eslint"; touch "$d/.tools/.editorconfig"
run_case "a hidden file fails" 1 "$d" .tools

d="$(new_fixture readme-variant)"; mkdir -p "$d/.tools"; touch "$d/.tools/README.txt"
run_case "README.txt (not README.md) fails" 1 "$d" .tools

d="$(new_fixture dot-dir)"; mkdir -p "$d/.tools/.claude"
run_case "a subdirectory beginning with '.' fails" 1 "$d" .tools

d="$(new_fixture dot-dot-dir)"; mkdir -p "$d/.tools/..claude"
run_case "a subdirectory beginning with '..' fails" 1 "$d" .tools

d="$(new_fixture upper-dir)"; mkdir -p "$d/.tools/VSCode"
run_case "an uppercase subdirectory fails" 1 "$d" .tools

d="$(new_fixture spec-example)"; mkdir -p "$d/.tools/.claude" "$d/.tools/VSCode"
touch "$d/.tools/eslint.json" "$d/.tools/prettier.yaml"
run_case "the spec's section 12.2 non-conforming example fails" 1 "$d" .tools

# --- Usage -------------------------------------------------------------------------

d="$(new_fixture usage)"; mkdir -p "$d/.tools"
output="$(cd "$d" && bash "$bash_validator" .tools extra 2>&1)"
report "bash" "too many arguments is a usage error" 2 $? "$output"

echo
echo "$passed passed, $failed failed"
[ "$failed" -eq 0 ]

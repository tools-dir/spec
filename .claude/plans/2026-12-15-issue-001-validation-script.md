# Issue #1: Validation Script

Issue: https://github.com/tools-dir/spec/issues/1

Add validation scripts to `scripts/` in bash and PowerShell that confirm a `.tools/` directory
is configured according to the specification.

## Assumptions

- The scripts take one optional argument: the path to the `.tools` directory to validate.
  It defaults to `./.tools` (relative to the current working directory).
- "Named `.tools` (case sensitive)" is checked against the real on-disk name from the parent
  directory listing, so `.TOOLS` fails even on case-insensitive file systems (Windows, macOS).
- `README.md` is matched case-insensitively (`readme.md`, `ReadMe.MD` are allowed).
- Any non-directory entry (regular file, symlink to a file, etc.) other than the README counts
  as a "file" and fails validation.
- Spec §5 also requires tool directory names to be lowercase (MUST). That check isn't in the
  issue, but it is a MUST in the spec and §12.2 lists `VSCode/` as non-conforming, so the
  scripts report it as well.
- Exit codes: `0` conforming, `1` non-conforming, `2` usage error or unreadable directory.
- The repo has no .NET code, so the default `dotnet` verify command does not apply. The verify
  command for this change is the test runner: `bash scripts/tests/run-tests.sh`.

## Phase 1: Bash validator

- [x] `scripts/validate-tools-dir.sh`: directory exists check
- [x] Exact-case `.tools` name check
- [x] No files except optional `README.md` (case insensitive)
- [x] Subdirectories must not start with `.`
- [x] Subdirectories must be lowercase
- [x] Report every violation (not just the first), then exit non-zero

## Phase 2: PowerShell validator

- [x] `scripts/validate-tools-dir.ps1` with the same checks, output, and exit codes

## Phase 3: Automated tests

- [x] `scripts/tests/run-tests.sh`: builds fixture directories in a temp dir and runs **both**
      validators against each one (pwsh tests are skipped if `pwsh` isn't installed), asserting
      the exit code:
  - conforming: empty `.tools`, `.tools` with tool dirs, `.tools` with `README.md`, with `readme.md`
  - non-conforming: missing dir, wrong name (`tools`), wrong case (`.Tools`), a file other than
    README, a hidden file, a dot-prefixed subdirectory, an uppercase subdirectory, a path that is a file
  - default argument (`./.tools` in the cwd)
- [x] `scripts/README.md` documents usage

## Phase 4: Independent review

- [x] Separate review agent (fresh context) reviews the full diff for correctness, missed
      requirements, test gaps, security, performance, and accessibility
- [x] Address all significant findings (see Review notes)

## Phase 5: Final verification

- [x] `bash scripts/tests/run-tests.sh` passes with no failures after the last change
      (62 passed, 0 failed: bash, plus pwsh 7 on Windows)

## Review notes

A separate review agent reviewed the full diff. All findings were addressed:

1. **Unreadable `.tools/` passed in bash** (significant): both scripts now exit `2` with an
   error. Bash tries to list the directory, because `[ -r ]` ignores Windows ACLs in Git Bash.
   Test added (icacls on Windows, chmod elsewhere; skipped if it can't be made unreadable).
2. **`.`, `..`, `.tools/.` handled differently** (significant): both scripts now resolve the
   path before checking the name. Tests added.
3. **Broken links**: bash failed them and PowerShell passed them. Both now fail them
   (PowerShell checks the link target, since Windows reports a dangling junction as existing).
   Tests added for a working and a broken link.
4. **Non-ASCII uppercase**: the lowercase check is now ASCII `A`-`Z` in both scripts
   (`LC_ALL=C` in bash), documented in `scripts/README.md`.
5. **PowerShell usage errors exited 1**: extra arguments now exit `2`; `-h`/`-Help` prints
   usage and exits `0`. Usage tests now run against both scripts.
6. **Empty path argument**: bash now exits `2`, like PowerShell.
7. **`C:/` trimmed to `C:`**: trailing-slash trimming was removed; the path is resolved with
   `Get-Item` instead.
8. **Tests checked exit codes only**: each case now also checks the number of `FAIL:` lines.

Nits: bash now uses `${entry##*/}` and `case` patterns, which start fewer subprocesses per entry.
The README documents that the other section 5 naming rules aren't checked, and shows
`pwsh -File` usage plus a note on the Windows PowerShell 5.1 execution policy.

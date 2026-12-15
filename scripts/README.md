# Scripts

## Validating a `.tools/` directory

`validate-tools-dir.sh` (bash) and `validate-tools-dir.ps1` (PowerShell) check that a `.tools/`
directory conforms to the [specification](../spec.md). Both scripts run the same checks:

- The directory exists.
- The directory is named `.tools` (case sensitive). The name is read from disk, so `.TOOLS`
  fails even on case-insensitive file systems.
- The directory contains no files except an optional `README.md` (matched case insensitively).
- Subdirectories do not begin with a period (`.`).
- Subdirectories use lowercase characters (spec section 5). Only ASCII letters `A`-`Z` are
  checked, so both scripts give the same result on every platform.
- Links directly within `.tools/` point to something that exists. A link to a directory
  counts as a tool directory.

The other naming rules in spec section 5 (no path separators, valid on common platforms)
are not checked.

Each problem found is printed on its own `FAIL:` line.

### Usage

Run from the root of the repository you want to check. With no argument, the scripts validate
`./.tools`. You can also pass the path to a `.tools` directory.

```bash
bash scripts/validate-tools-dir.sh
bash scripts/validate-tools-dir.sh path/to/repo/.tools
```

```powershell
pwsh -File scripts/validate-tools-dir.ps1
pwsh -File scripts/validate-tools-dir.ps1 -Path path/to/repo/.tools
```

With Windows PowerShell 5.1, use `powershell -ExecutionPolicy Bypass -File ...` if the
default execution policy blocks the script.

### Exit codes

| Code | Meaning |
|---|---|
| `0` | The directory conforms. |
| `1` | The directory does not conform, or does not exist. |
| `2` | Usage error, or the directory could not be read. |

### Tests

```bash
bash scripts/tests/run-tests.sh
```

The tests build sample directories in a temporary location and run both validators against
each one. The PowerShell tests are skipped if `pwsh` isn't installed.

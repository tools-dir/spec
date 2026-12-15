<#
.SYNOPSIS
    Validates that a .tools/ directory conforms to the .tools/ Directory Specification.

.DESCRIPTION
    Checks that:
      - the directory exists;
      - the directory is named '.tools' (case sensitive);
      - the directory contains no files except an optional README.md (case insensitive);
      - subdirectories do not begin with a period ('.'); and
      - subdirectories use lowercase characters.

    See https://github.com/tools-dir/spec/blob/main/spec.md

    Exit codes: 0 = conforming, 1 = not conforming, 2 = usage error.

.PARAMETER Path
    Path to the .tools directory to validate. Defaults to ./.tools

.EXAMPLE
    ./scripts/validate-tools-dir.ps1

.EXAMPLE
    ./scripts/validate-tools-dir.ps1 -Path ../my-repo/.tools
#>
[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [string]$Path = '.tools'
)

$ErrorActionPreference = 'Stop'

$script:errors = 0
function Write-Failure([string]$Message) {
    Write-Output "FAIL: $Message"
    $script:errors++
}

function Exit-WithResult {
    if ($script:errors -gt 0) {
        Write-Output "Result: NOT CONFORMING ($($script:errors) problem(s))"
        exit 1
    }
    Write-Output 'Result: CONFORMING'
    exit 0
}

if ([string]::IsNullOrWhiteSpace($Path)) {
    Write-Error 'Path must not be empty.' -ErrorAction Continue
    exit 2
}

# Remove trailing separators (but keep a root such as "/" or "C:\").
$target = $Path
while ($target.Length -gt 1 -and ($target.EndsWith('/') -or $target.EndsWith('\')) -and -not $target.EndsWith(':\')) {
    $target = $target.Substring(0, $target.Length - 1)
}

Write-Output "Validating: $target"

# Check 1: the directory exists.
if (-not (Test-Path -LiteralPath $target)) {
    Write-Failure "'$target' does not exist."
    Exit-WithResult
}
$dir = Get-Item -LiteralPath $target -Force
if (-not $dir.PSIsContainer) {
    Write-Failure "'$target' is not a directory."
    Exit-WithResult
}

# Check 2: the directory is named exactly ".tools" (case sensitive).
# Read the real on-disk name from the parent directory listing so that a case-insensitive
# file system (Windows, macOS) can't make ".TOOLS" pass as ".tools".
$name = Split-Path -Leaf $target
if ($name -cne '.tools') {
    Write-Failure "directory is named '$name'; it must be named '.tools' (case sensitive)."
}
else {
    $parent = $dir.Parent
    if ($null -ne $parent) {
        $siblings = @(Get-ChildItem -LiteralPath $parent.FullName -Force -Directory)
        if (-not ($siblings | Where-Object { $_.Name -ceq '.tools' })) {
            $actual = ($siblings | Where-Object { $_.Name -ieq '.tools' } | Select-Object -First 1).Name
            if (-not $actual) { $actual = 'unknown' }
            Write-Failure "directory is named '$actual' on disk; it must be named '.tools' (case sensitive)."
        }
    }
}

# Checks 3-5: inspect every entry directly within the directory, hidden ones included.
foreach ($entry in Get-ChildItem -LiteralPath $dir.FullName -Force) {
    $base = $entry.Name
    if ($entry.PSIsContainer) {
        # Check 4: subdirectories must not start with a period.
        if ($base.StartsWith('.')) {
            Write-Failure "subdirectory '$base/' must not begin with a period."
        }
        # Check 5: tool directory names must be lowercase (spec section 5).
        if ($base -cne $base.ToLowerInvariant()) {
            Write-Failure "subdirectory '$base/' must use lowercase characters."
        }
    }
    elseif ($base -ine 'README.md') {
        # Check 3: no files other than an optional README.md (case insensitive).
        Write-Failure "file '$base' is not allowed directly within .tools/ (only README.md is permitted)."
    }
}

Exit-WithResult

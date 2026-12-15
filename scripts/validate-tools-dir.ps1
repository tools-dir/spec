<#
.SYNOPSIS
    Validates that a .tools/ directory conforms to the .tools/ Directory Specification.

.DESCRIPTION
    Checks that:
      - the directory exists;
      - the directory is named '.tools' (case sensitive);
      - the directory contains no files except an optional README.md (case insensitive);
      - subdirectories do not begin with a period ('.'); and
      - subdirectories use lowercase characters (no ASCII uppercase letters).

    See https://github.com/tools-dir/spec/blob/main/spec.md

    Exit codes:
      0 = the directory conforms
      1 = the directory does not conform (or does not exist)
      2 = usage error, or the directory could not be read

.PARAMETER Path
    Path to the .tools directory to validate. Defaults to ./.tools

.EXAMPLE
    pwsh -File scripts/validate-tools-dir.ps1

.EXAMPLE
    pwsh -File scripts/validate-tools-dir.ps1 -Path ../my-repo/.tools
#>
[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [string]$Path = '.tools',

    [Alias('h')]
    [switch]$Help,

    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$Rest
)

$ErrorActionPreference = 'Stop'

function Write-Usage {
    [Console]::Error.WriteLine('Usage: validate-tools-dir.ps1 [[-Path] <path-to-.tools>]')
    [Console]::Error.WriteLine('  Validates a .tools/ directory against the .tools/ specification.')
    [Console]::Error.WriteLine('  path-to-.tools defaults to ./.tools')
}

if ($Help) {
    Write-Usage
    exit 0
}
if ($Rest.Count -gt 0 -or [string]::IsNullOrEmpty($Path)) {
    Write-Usage
    exit 2
}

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

function Exit-Unreadable([string]$Target) {
    [Console]::Error.WriteLine("ERROR: '$Target' could not be read; check its permissions.")
    exit 2
}

$target = $Path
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
# $dir is resolved, so arguments such as ".", ".." or ".tools/." name the real directory.
# Read the real on-disk name from the parent directory listing so that a case-insensitive
# file system (Windows, macOS) can't make ".TOOLS" pass as ".tools".
$name = $dir.Name
if ($name -cne '.tools') {
    Write-Failure "directory is named '$name'; it must be named '.tools' (case sensitive)."
}
elseif ($null -ne $dir.Parent) {
    try {
        $siblings = @(Get-ChildItem -LiteralPath $dir.Parent.FullName -Force)
    }
    catch {
        Exit-Unreadable $dir.Parent.FullName
    }
    if (-not ($siblings | Where-Object { $_.Name -ceq '.tools' })) {
        $actual = ($siblings | Where-Object { $_.Name -ieq '.tools' } | Select-Object -First 1).Name
        if (-not $actual) { $actual = 'unknown' }
        Write-Failure "directory is named '$actual' on disk; it must be named '.tools' (case sensitive)."
    }
}

# Checks 3-5: inspect every entry directly within the directory, hidden ones included.
try {
    $entries = @(Get-ChildItem -LiteralPath $dir.FullName -Force)
}
catch {
    Exit-Unreadable $target
}

# Windows reports a dangling junction or symlink as an existing directory, so a link is
# judged by whether its target exists.
function Test-BrokenLink($Item) {
    if (-not $Item.LinkType) { return $false }
    $linkTarget = @($Item.Target) | Select-Object -First 1
    if ([string]::IsNullOrEmpty($linkTarget)) { return $true }
    if (-not [System.IO.Path]::IsPathRooted($linkTarget)) {
        $linkTarget = Join-Path (Split-Path -Parent $Item.FullName) $linkTarget
    }
    return -not (Test-Path -LiteralPath $linkTarget)
}

foreach ($entry in $entries) {
    $base = $entry.Name
    if (Test-BrokenLink $entry) {
        Write-Failure "'$base' is a broken link."
    }
    elseif ($entry.PSIsContainer) {
        # Directories (including links to directories) are tool directories.
        # Check 4: subdirectories must not start with a period.
        if ($base.StartsWith('.')) {
            Write-Failure "subdirectory '$base/' must not begin with a period."
        }
        # Check 5: tool directory names must be lowercase (spec section 5).
        if ($base -cmatch '[A-Z]') {
            Write-Failure "subdirectory '$base/' must use lowercase characters."
        }
    }
    elseif ($base -ine 'README.md') {
        # Check 3: no files other than an optional README.md (case insensitive).
        Write-Failure "file '$base' is not allowed directly within .tools/ (only README.md is permitted)."
    }
}

Exit-WithResult

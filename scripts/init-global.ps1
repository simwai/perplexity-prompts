<#
.SYNOPSIS
    Initialize global Baba prompt system configuration.
.DESCRIPTION
    Copies opencode.jsonc and kilo.json from the Baba repo to the global
    config locations (%USERPROFILE%\.opencode\opencode.jsonc and
    %USERPROFILE%\.kilo\kilo.json), replacing relative instruction paths with
    absolute paths to the Baba repo so the Baba system loads in every session
    regardless of which project is open. Run this once per computer after
    cloning the Baba repo.
.PARAMETER Force
    Overwrite existing global config files without prompting.
.PARAMETER NoPrompt
    Run non-interactively (skip confirmation prompts).
.EXAMPLE
    .\scripts\init-global.ps1
.EXAMPLE
    .\scripts\init-global.ps1 -Force
.EXIT CODES
    0 = success, 1 = failure
#>
[CmdletBinding()]
param(
    [switch]$Force,
    [switch]$NoPrompt
)

$ErrorActionPreference = 'Stop'

# ── Resolve the Baba repo root (where this script lives) ───────────────────
$repoRoot = Resolve-Path (Join-Path $PSScriptRoot '..')
$opencodeSrc = Join-Path $repoRoot 'opencode.jsonc'
$kiloSrc = Join-Path $repoRoot 'kilo.json'

if (-not (Test-Path -LiteralPath $opencodeSrc -PathType Leaf)) {
    Write-Host "ERROR: source not found: $opencodeSrc" -ForegroundColor Red
    exit 1
}
if (-not (Test-Path -LiteralPath $kiloSrc -PathType Leaf)) {
    Write-Host "ERROR: source not found: $kiloSrc" -ForegroundColor Red
    exit 1
}

# ── Global config targets ──────────────────────────────────────────────────
$globalOpencodeDir = Join-Path $env:USERPROFILE '.opencode'
$globalKiloDir = Join-Path $env:USERPROFILE '.kilo'
$globalOpencodeCfg = Join-Path $globalOpencodeDir 'opencode.jsonc'
$globalKiloCfg = Join-Path $globalKiloDir 'kilo.json'

# ── Build absolute instruction paths (forward-slash for JSON safety) ───────
$slashRepo = $repoRoot -replace '\\', '/'
$instructions = @(
    "/$($slashRepo)/AGENTS.md",
    "/$($slashRepo)/prompt-system/00-system.md",
    "/$($slashRepo)/prompt-system/11-triggers.md",
    "/$($slashRepo)/prompt-system/01-personas.md",
    "/$($slashRepo)/prompt-system/02-decision-prompts.md",
    "/$($slashRepo)/prompt-system/03-output-and-state.md",
    "/$($slashRepo)/prompt-system/04-rubrics.md",
    "/$($slashRepo)/prompt-system/05-impl-style.md"
)
$instrJson = ($instructions | ForEach-Object { "    `"$_`"," }) -join "`n"
# Remove trailing comma from last entry
$instrJson = $instrJson -replace ',$', ''

# ── Replace the instructions array in a JSONC file, preserving comments ────
function Set-InstructionsAbsolute {
    param([string]$Content, [string]$InstrJson)
    $pattern = '"instructions"\s*:\s*\[[^\]]*\]'
    $replacement = "`"instructions`": [`n$InstrJson`n  ]"
    if ($Content -notmatch $pattern) {
        Write-Host 'WARNING: no "instructions" array found in source; writing unchanged.' -ForegroundColor Yellow
        return $Content
    }
    return $Content -replace $pattern, $replacement
}

# ── Read sources ───────────────────────────────────────────────────────────
$opencodeContent = Get-Content -LiteralPath $opencodeSrc -Raw -Encoding UTF8
$kiloContent   = Get-Content -LiteralPath $kiloSrc -Raw   -Encoding UTF8

# ── Build global contents ──────────────────────────────────────────────────
$globalOpencodeContent = Set-InstructionsAbsolute -Content $opencodeContent -InstrJson $instrJson
$globalKiloContent   = Set-InstructionsAbsolute -Content $kiloContent   -InstrJson $instrJson

# ── Confirm overwrite if files already exist ───────────────────────────────
$targets = @(
    @{ Path = $globalOpencodeCfg; Dir = $globalOpencodeDir; Content = $globalOpencodeContent; Label = 'opencode.jsonc' },
    @{ Path = $globalKiloCfg;     Dir = $globalKiloDir;     Content = $globalKiloContent;   Label = 'kilo.json' }
)

foreach ($t in $targets) {
    if (Test-Path -LiteralPath $t.Path -PathType Leaf) {
        if (-not $Force -and -not $NoPrompt) {
            Write-Host "`n$($t.Label) already exists at $($t.Path)" -ForegroundColor Yellow
            $choice = Read-Host 'Overwrite? (y/n)'
            if ($choice -ne 'y') {
                Write-Host "SKIP $($t.Label)" -ForegroundColor DarkGray
                continue
            }
        }
    }

    if (-not (Test-Path -LiteralPath $t.Dir -PathType Container)) {
        New-Item -ItemType Directory -Path $t.Dir -Force | Out-Null
        Write-Host "Created directory: $($t.Dir)" -ForegroundColor Cyan
    }

    # BOM-less UTF-8 (same idiom as sync.ps1 Ensure-MarkdownlintIgnoreEntries)
    [System.IO.File]::WriteAllText($t.Path, $t.Content, (New-Object System.Text.UTF8Encoding($false)))
    Write-Host "Wrote $($t.Label) -> $($t.Path)" -ForegroundColor Green
}

Write-Host "`nGlobal Baba setup complete. Restart opencode / Kilo to pick up the new config." -ForegroundColor Green
exit 0

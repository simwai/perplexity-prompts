<#
.SYNOPSIS
    Adapter generator for the Baba prompt system.
.DESCRIPTION
    Reads the portable prompt system (AGENTS.md + prompt-system/) and adapter
    templates (adapters/), then generates platform-specific adapter files for
    OpenCode (.opencode/), Claude Code (.claude/), and Kilo Code (.kilo/).

    This is the single source of truth for adapter generation. All platforms
    are generated from the same portable system to prevent drift.

Persona-driven files use templates with {{PLACEHOLDER}} tokens that are
filled from prompt-system/personas.json. Adding a new persona = one entry
in personas.json, which updates all persona routing tables (plan/build/general
and command keywords) plus the kilo agent color. Agent and command files are
copied from static templates under adapters/, so a new persona also needs its
own adapter template files.

    Kilo Code agents and commands are GENERATED from their OpenCode
    counterparts (identical body content, transformed frontmatter), so only
    one template set needs maintenance. Kilo skills are explicit templates
    because they mirror the Claude Code skill set.

    Run before sync.ps1 so generated adapters are included in the sync.
.EXAMPLE
    .\generate-adapters.ps1
#>

$ErrorActionPreference = 'Stop'
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$repoRoot = $scriptDir

function Write-Ok {
    param([string]$Message)
    Write-Host "OK  $Message" -ForegroundColor Green
}

function Write-Warn {
    param([string]$Message)
    Write-Warning $Message
}

function Write-Utf8NoBom {
    param([string]$Path, [string]$Content)
    # UTF-8 without BOM so generated files are stable across PowerShell versions
    # (PowerShell 5.1's Set-Content -Encoding UTF8 always emits a BOM).
    [System.IO.File]::WriteAllText($Path, ($Content + "`n"), (New-Object System.Text.UTF8Encoding $false))
}

function ConvertTo-IndentedJson {
    param([string]$Json)
    # PowerShell 5.1's ConvertTo-Json aligns keys into runs of spaces, which
    # makes the generated configs look mangled and keeps re-dirtying them after
    # every commit. The ConvertTo-Json output is valid JSON, so re-render it
    # with a string-aware formatter (braces/colons inside string literals --
    # `{env:VAR}` headers among them -- are literal data, not structure).
    $sb = New-Object System.Text.StringBuilder
    $indent = 0
    $inString = $false
    $escape = $false
    $pendingOpen = -1
    foreach ($ch in $Json.ToCharArray()) {
        if ($escape) { [void]$sb.Append($ch); $escape = $false; continue }
        if ($inString) {
            [void]$sb.Append($ch)
            if ($ch -eq '\') { $escape = $true }
            elseif ($ch -eq '"') { $inString = $false }
            continue
        }
        if ($ch -eq '"') { $pendingOpen = -1; [void]$sb.Append($ch); $inString = $true; continue }
        if ($ch -eq '{' -or $ch -eq '[') {
            [void]$sb.Append($ch)
            $pendingOpen = $sb.Length
            [void]$sb.Append("`n")
            [void]$sb.Append(('  ' * ($indent + 1)))
            $indent++
            continue
        }
        if ($ch -eq '}' -or $ch -eq ']') {
            $indent = [Math]::Max(0, $indent - 1)
            if ($pendingOpen -ge 0) { $sb.Length = $pendingOpen }
            else { [void]$sb.Append("`n"); [void]$sb.Append(('  ' * $indent)) }
            [void]$sb.Append($ch)
            $pendingOpen = -1
            continue
        }
        if ($ch -eq ',') {
            [void]$sb.Append($ch)
            [void]$sb.Append("`n")
            [void]$sb.Append(('  ' * $indent))
            $pendingOpen = -1
            continue
        }
        if ($ch -eq ':') { [void]$sb.Append($ch); [void]$sb.Append(' '); continue }
        if ($ch -eq ' ' -or $ch -eq "`n" -or $ch -eq "`r" -or $ch -eq "`t") { continue }
        $pendingOpen = -1
        [void]$sb.Append($ch)
    }
    return $sb.ToString()
}

function ConvertTo-StableJson {
    param($Value)
    return (ConvertTo-IndentedJson -Json ($Value | ConvertTo-Json -Depth 10))
}

# ════════════════════════════════════════════════════════════════════════════
# 0. Load personas registry (single source of truth for persona enumeration)
# ═══════════════════════════════════════════════════════════════════════════

$personasPath = Join-Path $repoRoot 'prompt-system\personas.json'
$personas = @()

if (Test-Path -LiteralPath $personasPath -PathType Leaf) {
    $personasJson = Get-Content -LiteralPath $personasPath -Raw -Encoding UTF8
    try {
        $config = $personasJson | ConvertFrom-Json
        $personas = $config.personas
        Write-Ok "Loaded $($personas.Count) personas from registry"
    } catch {
        Write-Warn "Failed to parse personas.json: $_"
    }
} else {
    Write-Warn "personas.json not found at $personasPath"
}

# Build derived strings from the registry

# Persona routing lines for Claude plan.md
$personaRoutingClaude = @()
$personas | ForEach-Object {
    if ($_.routing.claudePlan) {
        $personaRoutingClaude += "- $($_.routing.claudePlan)"
    }
}

# Persona routing lines for OpenCode plan.md
$personaRoutingOpencode = @()
$personas | ForEach-Object {
    if ($_.routing.opencodePlan) {
        $personaRoutingOpencode += "- $($_.routing.opencodePlan)"
    }
}

# Build routing block for plan.md (claude + opencode share the same lines)
$personaRouting = $personaRoutingClaude + $personaRoutingOpencode | Select-Object -Unique

# Persona routing lines for build.md
$personaBuildRouting = @()
$personas | ForEach-Object {
    if ($_.routing.build) {
        $personaBuildRouting += "- $($_.routing.build)"
    }
}

# General comparison table rows
$personaGeneralTable = @()
$personaGeneralTable += '| Task type | Persona |'
$personaGeneralTable += '|-----------|---------|'
$personas | ForEach-Object {
    if ($_.routing.generalTable) {
        $parts = $_.routing.generalTable -split ' → ', 2
        $personaGeneralTable += "| $($parts[0].Trim()) | $($parts[1].Trim()) |"
    }
}
$personaGeneralTable = $personaGeneralTable -join "`n"

# Baba command keywords (from each persona's babaCommand.keywords, backtick-formatted)
$bt = [char]0x60  # backtick character
$keywordList = ($personas | ForEach-Object { $_.babaCommand.keywords[0] })
$babaCommandKeywords = ($keywordList | ForEach-Object { "$bt$_$bt" }) -join ', '

# Baba command instructions (one per persona)
$babaCommandInstructions = @()
$personas | ForEach-Object {
    $keyword = $_.babaCommand.keywords[0]
    $display = $_.display
    $instruction = $_.babaCommand.instruction
    $babaCommandInstructions += "- `$1` selects the persona: $bt$keyword$bt -> $display. $instruction"
}
$babaCommandInstructions = ($babaCommandInstructions -join "`n")

# ═══════════════════════════════════════════════════════════════════════════
# 1. Ensure target directories exist
# ═══════════════════════════════════════════════════════════════════════════

$targets = @{
    '.claude\agents'       = Join-Path $repoRoot '.claude\agents'
    '.claude\skills'       = Join-Path $repoRoot '.claude\skills'
    '.claude\hooks'        = Join-Path $repoRoot '.claude\hooks'
    '.opencode\agents'     = Join-Path $repoRoot '.opencode\agents'
    '.opencode\commands'   = Join-Path $repoRoot '.opencode\commands'
    '.kilo\agent'          = Join-Path $repoRoot '.kilo\agent'
    '.kilo\command'        = Join-Path $repoRoot '.kilo\command'
    '.kilo\skills'         = Join-Path $repoRoot '.kilo\skills'
}

foreach ($dir in $targets.Values) {
    if (-not (Test-Path -LiteralPath $dir -PathType Container)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }
}

# ═══════════════════════════════════════════════════════════════════════════
# Helper: process a template file with placeholder substitution
# ═══════════════════════════════════════════════════════════════════════════

function Expand-Template {
    param(
        [string]$Content,
        [hashtable]$Tokens
    )
    foreach ($key in $Tokens.Keys) {
        $placeholder = "{{" + $key + "}}"
        $Content = $Content -replace [regex]::Escape($placeholder), $Tokens[$key]
    }
    return $Content
}

# ═══════════════════════════════════════════════════════════════════════════
# 2. Generate .claude/agents/ from adapters/claude/agents/ templates
#    - .md files are copied directly (persona agent files)
#    - .md.tmpl files are processed as templates
# ═══════════════════════════════════════════════════════════════════════════

$claudeAgentSrc = Join-Path $repoRoot 'adapters\claude\agents'
$claudeAgentDst = Join-Path $repoRoot '.claude\agents'

if (Test-Path -LiteralPath $claudeAgentSrc -PathType Container) {
    # Process template files
    $tmplFiles = Get-ChildItem -Path $claudeAgentSrc -Filter *.md.tmpl -File
    foreach ($file in $tmplFiles) {
        $content = Get-Content -LiteralPath $file.FullName -Raw -Encoding UTF8
        $destName = $file.Name -replace '\.tmpl$', ''
        $dest = Join-Path $claudeAgentDst $destName

        $tokens = @{
            'PERSONA_ROUTING_CLAUDE' = ($personaRouting | Out-String).TrimEnd()
        }

        $expanded = Expand-Template -Content $content -Tokens $tokens
        Write-Utf8NoBom -Path $dest -Content $expanded
        Write-Ok "Generated $destName (template)"
    }

    # Copy regular .md files
    $files = Get-ChildItem -Path $claudeAgentSrc -Filter *.md -File
    foreach ($file in $files) {
        $dest = Join-Path $claudeAgentDst $file.Name
        Copy-Item -Path $file.FullName -Destination $dest -Force
    }
    $totalAgents = $files.Count + $tmplFiles.Count
    Write-Ok "Generated $totalAgents Claude Code agents"
} else {
    Write-Warn "Claude agent templates not found at $claudeAgentSrc"
}

# ═══════════════════════════════════════════════════════════════════════════
# 3. Generate .claude/skills/ from adapters/claude/skills/ templates
# ═══════════════════════════════════════════════════════════════════════════

$claudeSkillsSrc = Join-Path $repoRoot 'adapters\claude\skills'
$claudeSkillsDst = Join-Path $repoRoot '.claude\skills'

if (Test-Path -LiteralPath $claudeSkillsSrc -PathType Container) {
    $skillDirs = Get-ChildItem -Path $claudeSkillsSrc -Directory
    foreach ($dir in $skillDirs) {
        $srcFile = Join-Path $dir.FullName 'SKILL.md'
        if (Test-Path -LiteralPath $srcFile -PathType Leaf) {
            $destDir = Join-Path $claudeSkillsDst $dir.Name
            if (-not (Test-Path -LiteralPath $destDir -PathType Container)) {
                New-Item -ItemType Directory -Path $destDir -Force | Out-Null
            }
            $destFile = Join-Path $destDir 'SKILL.md'
            Copy-Item -Path $srcFile -Destination $destFile -Force
        }
    }
    Write-Ok "Generated $($skillDirs.Count) Claude Code skills"
} else {
    Write-Warn "Claude skill templates not found at $claudeSkillsSrc"
}

# ═══════════════════════════════════════════════════════════════════════════
# 4. Generate .claude/settings.json from template
# ═══════════════════════════════════════════════════════════════════════════

$settingsTemplate = Join-Path $repoRoot 'adapters\claude\settings.json'
$settingsDest = Join-Path $repoRoot '.claude\settings.json'

if (Test-Path -LiteralPath $settingsTemplate -PathType Leaf) {
    Copy-Item -Path $settingsTemplate -Destination $settingsDest -Force
    Write-Ok "Generated .claude/settings.json"
} else {
    Write-Warn "Claude settings template not found at $settingsTemplate"
}

# ═══════════════════════════════════════════════════════════════════════════
# 4b. Copy the Claude Code hook scripts that settings.json references.
#     The settings template wires PreToolUse handlers to files under
#     .claude/hooks/; a hook entry whose script is never generated fails on
#     every matched tool call. The Read full-comprehension guard shipped
#     referenced-but-absent, so each Read fired a failing hook instead of the
#     guard running.

$claudeHooksSrc = Join-Path $repoRoot 'adapters\claude\hooks'
$claudeHooksDst = Join-Path $repoRoot '.claude\hooks'

if (Test-Path -LiteralPath $claudeHooksSrc -PathType Container) {
    if (-not (Test-Path -LiteralPath $claudeHooksDst -PathType Container)) {
        New-Item -ItemType Directory -Path $claudeHooksDst -Force | Out-Null
    }
    $hookFiles = Get-ChildItem -Path $claudeHooksSrc -File
    foreach ($file in $hookFiles) {
        Copy-Item -Path $file.FullName -Destination (Join-Path $claudeHooksDst $file.Name) -Force
    }
    Write-Ok "Generated $($hookFiles.Count) Claude Code hook scripts"
} else {
    Write-Warn "Claude hook templates not found at $claudeHooksSrc"
}

# ═══════════════════════════════════════════════════════════════════════════
# 5. Generate .mcp.json by translating opencode.jsonc mcp block
# ═══════════════════════════════════════════════════════════════════════════

$opencodeConfigPath = Join-Path $repoRoot 'opencode.jsonc'
$mcpJsonPath = Join-Path $repoRoot '.mcp.json'

if (Test-Path -LiteralPath $opencodeConfigPath -PathType Leaf) {
    $content = Get-Content -LiteralPath $opencodeConfigPath -Raw -Encoding UTF8
    # Strip comments (lines starting with //)
    $cleaned = ($content -split "`n" | Where-Object { $_.TrimStart() -notmatch '^//' }) -join "`n"
    
    try {
        $config = $cleaned | ConvertFrom-Json

        # opencode interpolates {env:VAR} in remote headers; Claude Code does
        # not -- it expands ${VAR} and ${VAR:-default} only. Left untranslated,
        # a {env:VAR} value reaches the server as a literal string, which sent
        # the exa x-api-key header as "{env:EXA_API_KEY}" and 401'd every
        # Claude Code search. Translate on the way out so both clients auth.

        $claudeEnvRefPattern = '\{env:([A-Za-z_][A-Za-z0-9_]*)\}'
        # '$$' emits a literal dollar sign, then '$1' substitutes the group, so
        # the replacement renders ${NAME} rather than a .NET group reference.
        $claudeEnvRefReplacement = '$${$1}'

        # Ordered, not a plain hashtable: hashtable enumeration is hash-seeded per
        # process, so a plain @{} emits the servers in a different order on every
        # run and leaves .mcp.json permanently dirty after a commit.
        $mcpServers = [ordered]@{}
        
        if ($config.mcp) {
            foreach ($server in $config.mcp.PSObject.Properties) {
                $name = $server.Name
                $val = $server.Value
                
                $mcpEntry = [ordered]@{}
                
                # Translate type
                switch ($val.type) {
                    'remote' { $mcpEntry.type = 'http' }
                    'local'  { $mcpEntry.type = 'stdio' }
                    default  { $mcpEntry.type = $val.type }
                }
                
                if ($mcpEntry.type -eq 'http') {
                    $mcpEntry.url = $val.url
                } elseif ($mcpEntry.type -eq 'stdio') {
                    if ($val.command -is [array]) {
                        $mcpEntry.command = $val.command[0]
                        $mcpEntry.args = @($val.command[1..($val.command.Length - 1)])
                    } else {
                        $mcpEntry.command = $val.command
                    }
                    if ($val.timeout) {
                        $mcpEntry.timeout = [int]$val.timeout
                    }
                }
                
                # Copy headers/env/oauth if present
                if ($val.headers) {
                    $claudeHeaders = [ordered]@{}
                    foreach ($header in $val.headers.PSObject.Properties) {
                        $claudeHeaders[$header.Name] = [regex]::Replace(
                            [string]$header.Value, $claudeEnvRefPattern, $claudeEnvRefReplacement)
                    }
                    $mcpEntry.headers = $claudeHeaders
                }
                if ($val.env) { $mcpEntry.env = $val.env }
                if ($val.oauth) { $mcpEntry.oauth = $val.oauth }
                if ($val.PSObject.Properties.Name -contains 'disabled') {
                    $mcpEntry.disabled = $val.disabled
                }

                # Claude Code also expands ${VAR} inside command, args, and url;
                # translate those so no opencode-only reference survives.
                if ($mcpEntry.url) {
                    $mcpEntry.url = [regex]::Replace(
                        [string]$mcpEntry.url, $claudeEnvRefPattern, $claudeEnvRefReplacement)
                }
                if ($mcpEntry.command) {
                    $mcpEntry.command = [regex]::Replace(
                        [string]$mcpEntry.command, $claudeEnvRefPattern, $claudeEnvRefReplacement)
                }
                if ($mcpEntry.args) {
                    $mcpEntry.args = @($mcpEntry.args | ForEach-Object {
                        [regex]::Replace([string]$_, $claudeEnvRefPattern, $claudeEnvRefReplacement)
                    })
                }

                $mcpServers[$name] = $mcpEntry
            }
        }

        $mcpOutput = ConvertTo-StableJson -Value ([ordered]@{ mcpServers = $mcpServers })
        Write-Utf8NoBom -Path $mcpJsonPath -Content $mcpOutput
        Write-Ok "Generated .mcp.json ($($mcpServers.Count) servers)"
    } catch {
        Write-Warn "Failed to parse opencode.jsonc MCP block: $_"
    }
} else {
    Write-Warn "opencode.jsonc not found at $opencodeConfigPath"
}

# ═══════════════════════════════════════════════════════════════════════════
# 6. Generate .opencode/agents/ from adapters/opencode/agents/ templates
# ═══════════════════════════════════════════════════════════════════════════

$opencodeAgentSrc = Join-Path $repoRoot 'adapters\opencode\agents'
$opencodeAgentDst = Join-Path $repoRoot '.opencode\agents'

if (Test-Path -LiteralPath $opencodeAgentSrc -PathType Container) {
    # Process template files
    $tmplFiles = Get-ChildItem -Path $opencodeAgentSrc -Filter *.md.tmpl -File
    foreach ($file in $tmplFiles) {
        $content = Get-Content -LiteralPath $file.FullName -Raw -Encoding UTF8
        $destName = $file.Name -replace '\.tmpl$', ''
        $dest = Join-Path $opencodeAgentDst $destName

        $tokens = @{}
        if ($destName -eq 'plan.md') {
            $tokens['PERSONA_ROUTING_OPENCODE'] = ($personaRouting | Out-String).TrimEnd()
        } elseif ($destName -eq 'build.md') {
            $tokens['PERSONA_BUILD_ROUTING'] = ($personaBuildRouting | Out-String).TrimEnd()
        } elseif ($destName -eq 'general.md') {
            $tokens['PERSONA_GENERAL_TABLE'] = $personaGeneralTable
        }

        if ($tokens.Count -gt 0) {
            $expanded = Expand-Template -Content $content -Tokens $tokens
        } else {
            $expanded = $content
        }
        Write-Utf8NoBom -Path $dest -Content $expanded
        Write-Ok "Generated $destName (template)"
    }

    # Copy regular .md files
    $files = Get-ChildItem -Path $opencodeAgentSrc -Filter *.md -File
    foreach ($file in $files) {
        $dest = Join-Path $opencodeAgentDst $file.Name
        Copy-Item -Path $file.FullName -Destination $dest -Force
    }
    $totalAgents = $files.Count + $tmplFiles.Count
    Write-Ok "Generated $totalAgents OpenCode agents"
} else {
    Write-Warn "OpenCode agent templates not found at $opencodeAgentSrc"
}

# ═══════════════════════════════════════════════════════════════════════════
# 7. Generate .opencode/commands/ from adapters/opencode/commands/ templates
# ═══════════════════════════════════════════════════════════════════════════

$opencodeCmdSrc = Join-Path $repoRoot 'adapters\opencode\commands'
$opencodeCmdDst = Join-Path $repoRoot '.opencode\commands'

if (Test-Path -LiteralPath $opencodeCmdSrc -PathType Container) {
    # Process template files
    $tmplFiles = Get-ChildItem -Path $opencodeCmdSrc -Filter *.md.tmpl -File
    foreach ($file in $tmplFiles) {
        $content = Get-Content -LiteralPath $file.FullName -Raw -Encoding UTF8
        $destName = $file.Name -replace '\.tmpl$', ''
        $dest = Join-Path $opencodeCmdDst $destName

        $tokens = @{}
        if ($destName -eq 'baba.md') {
            $tokens['BABA_COMMAND_KEYWORDS'] = $babaCommandKeywords
            $tokens['BABA_COMMAND_INSTRUCTIONS'] = $babaCommandInstructions
        }

        if ($tokens.Count -gt 0) {
            $expanded = Expand-Template -Content $content -Tokens $tokens
        } else {
            $expanded = $content
        }
        Write-Utf8NoBom -Path $dest -Content $expanded
        Write-Ok "Generated $destName (template)"
    }

    # Copy regular .md files
    $files = Get-ChildItem -Path $opencodeCmdSrc -Filter *.md -File
    foreach ($file in $files) {
        $dest = Join-Path $opencodeCmdDst $file.Name
        Copy-Item -Path $file.FullName -Destination $dest -Force
    }
    $totalCommands = $files.Count + $tmplFiles.Count
    Write-Ok "Generated $totalCommands OpenCode commands"
} else {
    Write-Warn "OpenCode command templates not found at $opencodeCmdSrc"
}

# ═══════════════════════════════════════════════════════════════════════════
# 8. Generate .kilo/agent/ from adapters/opencode/agents/ (transform frontmatter)
#    Kilo Code uses the same agent body content as OpenCode; only the
#    frontmatter differs: + color, - skill/task permission keys.
#    Color comes from personas.json (single source of truth).
# ═══════════════════════════════════════════════════════════════════════════

$opencodeAgentSrc = Join-Path $repoRoot 'adapters\opencode\agents'
$kiloAgentDst = Join-Path $repoRoot '.kilo\agent'

if (Test-Path -LiteralPath $opencodeAgentSrc -PathType Container) {
    if (-not (Test-Path -LiteralPath $kiloAgentDst -PathType Container)) {
        New-Item -ItemType Directory -Path $kiloAgentDst -Force | Out-Null
    }

    $files = Get-ChildItem -Path $opencodeAgentSrc -Filter *.md -File
    $tmplFiles = Get-ChildItem -Path $opencodeAgentSrc -Filter *.md.tmpl -File
    $allFiles = @($files) + @($tmplFiles)

    foreach ($file in $allFiles) {
        $content = Get-Content -LiteralPath $file.FullName -Raw -Encoding UTF8
        $destName = $file.Name -replace '\.tmpl$', ''
        $dest = Join-Path $kiloAgentDst $destName

        # Split frontmatter and body. `---` delimiters are anchored to line
        # ends without consuming the blank line that follows the closing
        # delimiter, so the body keeps its original spacing.
        if ($content -match '(?s)^---\r?\n(.*?)\r?\n---\r?\n(.*)$') {
            $frontmatter = $matches[1]
            $body = $matches[2]
        } else {
            $frontmatter = ''
            $body = $content
        }

        # Transform frontmatter for Kilo Code
        $newFrontmatter = $frontmatter
        # Drop skill/task permission keys (not Kilo permission categories)
        $newFrontmatter = $newFrontmatter -replace '(?m)^\s*skill:\s*.*(\r?\n)?$', ''
        $newFrontmatter = $newFrontmatter -replace '(?m)^\s*task:\s*.*(\r?\n)?$', ''

        # Look up color from personas.json (default: explore blue)
        $personaId = $destName -replace '\.md$', ''
        $color = '#89b4fa'
        $persona = $personas | Where-Object { $_.id -eq $personaId }
        if ($persona -and $persona.kilo -and $persona.kilo.color) {
            $color = $persona.kilo.color
        }
        # Insert color after temperature (or after mode when no temperature)
        if ($newFrontmatter -match '(?m)^(temperature:\s*.*)$') {
            $newFrontmatter = $newFrontmatter -replace '(?m)^(temperature:\s*.*)$', "`$1`ncolor: `"$color`""
        } elseif ($newFrontmatter -match '(?m)^(mode:\s*.*)$') {
            $newFrontmatter = $newFrontmatter -replace '(?m)^(mode:\s*.*)$', "`$1`ncolor: `"$color`""
        }

        # Collapse leftover blank lines inside the frontmatter block
        $newFrontmatter = ($newFrontmatter -split "\r?\n" | Where-Object { $_.Trim() -ne '' }) -join "`n"

        # Reassemble (body already carries its own leading newline)
        $generatedHeader = "<!-- DO NOT EDIT — this file is generated by generate-adapters.ps1 from .opencode/agents/*.md. Edit the source template instead. -->`n"
        if ($newFrontmatter) {
            $expanded = "---`n$newFrontmatter`n---`n$generatedHeader$body"
        } else {
            $expanded = "$generatedHeader$body"
        }

        # Template token substitution (plan/build/general router agents)
        $tokens = @{}
        if ($destName -eq 'plan.md') {
            $tokens['PERSONA_ROUTING_OPENCODE'] = ($personaRouting | Out-String).TrimEnd()
        } elseif ($destName -eq 'build.md') {
            $tokens['PERSONA_BUILD_ROUTING'] = ($personaBuildRouting | Out-String).TrimEnd()
        } elseif ($destName -eq 'general.md') {
            $tokens['PERSONA_GENERAL_TABLE'] = $personaGeneralTable
        }
        foreach ($key in $tokens.Keys) {
            $placeholder = "{{" + $key + "}}"
            $expanded = $expanded -replace [regex]::Escape($placeholder), $tokens[$key]
        }

        Write-Utf8NoBom -Path $dest -Content $expanded
        Write-Ok "Generated $destName (from OpenCode)"
    }
    Write-Ok "Generated $($allFiles.Count) Kilo Code agents"
} else {
    Write-Warn "OpenCode agent templates not found at $opencodeAgentSrc"
}

# ═══════════════════════════════════════════════════════════════════════════
# 9. Generate .kilo/command/ from adapters/opencode/commands/ (transform frontmatter)
#    Kilo Code commands use the same body content as OpenCode; only the
#    frontmatter differs: + agent/subtask, - argument-hint. The `agent:` value
#    is remapped from OpenCode/Claude primary-mode names onto registered Kilo
#    subagents (see the mapping inside the loop) and unregistered names abort
#    generation instead of shipping a command that cannot spawn.
# ═══════════════════════════════════════════════════════════════════════════

$opencodeCmdSrc = Join-Path $repoRoot 'adapters\opencode\commands'
$kiloCmdDst = Join-Path $repoRoot '.kilo\command'

if (Test-Path -LiteralPath $opencodeCmdSrc -PathType Container) {
    if (-not (Test-Path -LiteralPath $kiloCmdDst -PathType Container)) {
        New-Item -ItemType Directory -Path $kiloCmdDst -Force | Out-Null
    }

    $files = Get-ChildItem -Path $opencodeCmdSrc -Filter *.md -File
    $tmplFiles = Get-ChildItem -Path $opencodeCmdSrc -Filter *.md.tmpl -File
    $allFiles = @($files) + @($tmplFiles)

    foreach ($file in $allFiles) {
        $content = Get-Content -LiteralPath $file.FullName -Raw -Encoding UTF8
        $destName = $file.Name -replace '\.tmpl$', ''
        $dest = Join-Path $kiloCmdDst $destName

        # Split frontmatter and body (body keeps its own leading newline)
        if ($content -match '(?s)^---\r?\n(.*?)\r?\n---\r?\n(.*)$') {
            $frontmatter = $matches[1]
            $body = $matches[2]
        } else {
            $frontmatter = ''
            $body = $content
        }

        # Transform frontmatter for Kilo Code.
        # Drop argument-hint and any existing agent line; the agent is
        # re-injected once so commands that already declare `agent` (e.g.
        # verify.md routes to Build) do not end up with a duplicate key.
        $newFrontmatter = $frontmatter
        $newFrontmatter = $newFrontmatter -replace '(?m)^\s*argument-hint:\s*.*(\r?\n)?$', ''
        $existingAgent = ''
        if ($newFrontmatter -match '(?m)^\s*agent:\s*(.+?)\s*$') {
            $existingAgent = $matches[1]
        }
        $newFrontmatter = $newFrontmatter -replace '(?m)^\s*agent:\s*.*(\r?\n)?$', ''

        # Kilo commands spawn a subtask, so `agent:` must name a REGISTERED
        # subagent. The OpenCode and Claude template defaults are primary agent
        # MODES, which are not spawnable: `code` (the old silent default),
        # `build`, and `plan` all failed at invocation with "primary agent,
        # not a subagent" -- which took down /smoke, /verify, /plan and every
        # command with no explicit `agent:` line. Map the mode names onto their
        # Kilo subagent equivalents, and refuse anything unregistered rather
        # than emitting frontmatter that cannot run.
        $kiloAgentMap = @{
            'code'  = 'general'      # shared default mode -> Kilo general subagent
            'build' = 'baba-dev'     # mutation-capable mode -> BabaDev: a registered agent
                                     # whose edit/bash/webfetch permissions are declared in
                                     # .kilo\agent\baba-dev.md, unlike the general built-in
                                     # whose permissions no repo file establishes
            'plan'  = 'baba-sensei'  # planning mode -> Kilo review/plan persona
        }
        $kiloSubagents = @(
            'baba-ceo', 'baba-designer', 'baba-dev', 'baba-marketer',
            'baba-reviewer', 'baba-scrum', 'baba-sensei', 'baba-supervisor',
            'baba-tester', 'explore', 'general', 'ultra-pro-quant'
        )

        $agentName = if ($existingAgent) { $existingAgent } else { 'code' }
        if ($kiloAgentMap.ContainsKey($agentName)) { $agentName = $kiloAgentMap[$agentName] }
        if ($kiloSubagents -notcontains $agentName) {
            # Loud failure, not a silent fallback: an unrecognized `agent:`
            # means the source template names an agent Kilo cannot spawn.
            # Write-Error is terminating under $ErrorActionPreference='Stop',
            # so it aborts the whole run -- one bad template must not ship
            # partially generated output.
            Write-Error "generate-adapters: '$destName' routes to agent '$agentName', which is not a registered Kilo subagent. Register the agent under .kilo\agent\ (frontmatter with 'mode: subagent') and add its name to `$kiloSubagents, or fix the agent: line in its source template."
        }

        # Collapse blank lines, then inject agent/subtask after description
        $lines = $newFrontmatter -split "\r?\n" | Where-Object { $_.Trim() -ne '' }
        $rebuilt = @()
        foreach ($line in $lines) {
            $rebuilt += $line
            if ($line -match '(?m)^description:') {
                $rebuilt += "agent: $agentName"
                $rebuilt += 'subtask: true'
            }
        }
        $newFrontmatter = $rebuilt -join "`n"

        # Reassemble (body already carries its own leading newline)
        $generatedHeader = "<!-- DO NOT EDIT — this file is generated by generate-adapters.ps1 from adapters/opencode/commands/*.md. Edit the source template instead. -->`n"
        if ($newFrontmatter) {
            $expanded = "---`n$newFrontmatter`n---`n$generatedHeader$body"
        } else {
            # No frontmatter at all: emit the same computed default rather than
            # a second hardcoded name, so a future map change cannot leave the
            # fallback disagreeing with the checked path.
            $expanded = "---`nagent: $agentName`nsubtask: true`n---`n$generatedHeader$body"
        }

        # Template token substitution (baba command)
        $tokens = @{}
        if ($destName -eq 'baba.md') {
            $tokens['BABA_COMMAND_KEYWORDS'] = $babaCommandKeywords
            $tokens['BABA_COMMAND_INSTRUCTIONS'] = $babaCommandInstructions
        }
        foreach ($key in $tokens.Keys) {
            $placeholder = "{{" + $key + "}}"
            $expanded = $expanded -replace [regex]::Escape($placeholder), $tokens[$key]
        }

        Write-Utf8NoBom -Path $dest -Content $expanded
        Write-Ok "Generated $destName (from OpenCode)"
    }
    Write-Ok "Generated $($allFiles.Count) Kilo Code commands"
} else {
    Write-Warn "OpenCode command templates not found at $opencodeCmdSrc"
}

# ═══════════════════════════════════════════════════════════════════════════
# 10. Generate .kilo/skills/ from adapters/kilo/skills/ templates
#     Skills are explicit templates (they mirror the Claude Code skill set,
#     which is the single source for skill content).
# ═══════════════════════════════════════════════════════════════════════════

$kiloSkillsSrc = Join-Path $repoRoot 'adapters\kilo\skills'
$kiloSkillsDst = Join-Path $repoRoot '.kilo\skills'

if (Test-Path -LiteralPath $kiloSkillsSrc -PathType Container) {
    $skillDirs = Get-ChildItem -Path $kiloSkillsSrc -Directory
    foreach ($dir in $skillDirs) {
        $srcFile = Join-Path $dir.FullName 'SKILL.md'
        if (Test-Path -LiteralPath $srcFile -PathType Leaf) {
            $destDir = Join-Path $kiloSkillsDst $dir.Name
            if (-not (Test-Path -LiteralPath $destDir -PathType Container)) {
                New-Item -ItemType Directory -Path $destDir -Force | Out-Null
            }
            $destFile = Join-Path $destDir 'SKILL.md'
            Copy-Item -Path $srcFile -Destination $destFile -Force
        }
    }
    Write-Ok "Generated $($skillDirs.Count) Kilo Code skills"
} else {
    Write-Warn "Kilo Code skill templates not found at $kiloSkillsSrc"
}

# ═══════════════════════════════════════════════════════════════════════════
# 11. Generate kilo.json from opencode.jsonc
# ═══════════════════════════════════════════════════════════════════════════

$kiloJsonPath = Join-Path $repoRoot 'kilo.json'

if (Test-Path -LiteralPath $opencodeConfigPath -PathType Leaf) {
    $content = Get-Content -LiteralPath $opencodeConfigPath -Raw -Encoding UTF8
    # Strip comments (lines starting with //)
    $cleaned = ($content -split "`n" | Where-Object { $_.TrimStart() -notmatch '^//' }) -join "`n"
    
    try {
        $config = $cleaned | ConvertFrom-Json
        
        $kiloConfig = [ordered]@{}
        
        # Kilo Code schema (NOT the OpenCode schema -- the generated config is
        # consumed by Kilo Code, which validates against its own schema URL)
        $kiloConfig['$schema'] = 'https://app.kilo.ai/config.json'
        
        # Extract fields needed by Kilo Code (same as OpenCode)
        if ($config.instructions) { $kiloConfig.instructions = $config.instructions }
        if ($config.default_agent) { $kiloConfig.default_agent = $config.default_agent }
        if ($config.small_model) { $kiloConfig.small_model = $config.small_model }
        if ($config.permission) { $kiloConfig.permission = $config.permission }
        if ($config.model) { $kiloConfig.model = $config.model }
        
        # MCP block - Kilo Code uses the same format as OpenCode (local/remote)
        # Kilo spawns local servers with its own launcher; on Windows a bare
        # `npx` command needs the cmd shell wrapper (Kilo docs,
        # "Platform-Specific Local Server Commands"). Detect the generation
        # platform so Unix deploys keep the bare command array.
        $isWindowsGeneration = $env:OS -eq 'Windows_NT'
        if ($config.mcp) {
            $mcpServers = [ordered]@{}
            foreach ($server in $config.mcp.PSObject.Properties) {
                $name = $server.Name
                $val = $server.Value

                $mcpEntry = [ordered]@{}

                # Keep OpenCode format (local/remote) for Kilo Code
                $mcpEntry.type = $val.type

                if ($mcpEntry.type -eq 'remote') {
                    $mcpEntry.url = $val.url
                } elseif ($mcpEntry.type -eq 'local') {
                    $command = @($val.command)
                    if ($isWindowsGeneration -and $command.Count -gt 0 -and $command[0] -in @('npx', 'npm', 'bunx')) {
                        $command = @('cmd', '/c') + $command
                    }
                    $mcpEntry.command = $command
                    if ($val.timeout) {
                        $mcpEntry.timeout = [int]$val.timeout
                    }
                }
                
                # Copy headers/env/oauth if present
                if ($val.headers) { $mcpEntry.headers = $val.headers }
                if ($val.env) { $mcpEntry.env = $val.env }
                if ($val.oauth) { $mcpEntry.oauth = $val.oauth }
                # Kilo Desktop on Windows respawn-loops local stdio MCP servers
                # (kilo.exe launches cmd /c npx ... per restart attempt, opening
                # a new terminal window each time). Disable them in kilo.json only
                # -- OpenCode is unaffected and keeps them enabled via opencode.jsonc.
                # See kilocode#6045, #5781/#5897.
                $kiloDisabledServers = @('playwright', 'playwright-headless', 'g-search', 'memory-worth')
                if ($mcpEntry.type -eq 'local' -and $kiloDisabledServers -contains $name) {
                    $mcpEntry.disabled = $true
                }
                
                $mcpServers[$name] = $mcpEntry
            }
            $kiloConfig.mcp = $mcpServers
        }
        
        $kiloOutput = ConvertTo-StableJson -Value $kiloConfig
        Write-Utf8NoBom -Path $kiloJsonPath -Content $kiloOutput
        Write-Ok "Generated kilo.json ($($kiloConfig.Count) top-level keys, $($mcpServers.Count) MCP servers)"
    } catch {
        Write-Warn "Failed to parse opencode.jsonc for kilo.json generation: $_"
    }
} else {
    Write-Warn "opencode.jsonc not found at $opencodeConfigPath for kilo.json generation"
}

# ═══════════════════════════════════════════════════════════════════════════
# 12. Summary
# ═══════════════════════════════════════════════════════════════════════════

Write-Host ""
Write-Host "Adapter generation complete." -ForegroundColor Cyan
Write-Host "Generated files:" -ForegroundColor Gray
Write-Host "  .claude/agents/    - Claude Code subagent definitions" -ForegroundColor Gray
Write-Host "  .claude/skills/    - Claude Code slash commands as skills" -ForegroundColor Gray
Write-Host "  .claude/settings.json - Project-scoped settings" -ForegroundColor Gray
Write-Host "  .claude/hooks/       - Claude Code hook scripts referenced by settings.json" -ForegroundColor Gray
Write-Host "  .mcp.json          - MCP server configuration" -ForegroundColor Gray
Write-Host "  .opencode/agents/  - OpenCode agent definitions" -ForegroundColor Gray
Write-Host "  .opencode/commands/- OpenCode slash commands" -ForegroundColor Gray
Write-Host "  .kilo/agent/       - Kilo Code agents (generated from OpenCode + personas.json)" -ForegroundColor Gray
Write-Host "  .kilo/command/     - Kilo Code commands (generated from OpenCode)" -ForegroundColor Gray
Write-Host "  .kilo/skills/      - Kilo Code skills (explicit templates)" -ForegroundColor Gray
Write-Host "  kilo.json          - Kilo Code configuration (generated from opencode.jsonc)" -ForegroundColor Gray
Write-Host ""
Write-Host "Persona-driven files generated from: prompt-system/personas.json" -ForegroundColor Gray
Write-Host "  Personas: $($personas.Count)" -ForegroundColor Gray

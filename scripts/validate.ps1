<#
.SYNOPSIS
Validates skill structure, frontmatter, line limits, and relative Markdown links.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

$Root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$SkillsDir = Join-Path $Root 'skills'
$Errors = New-Object System.Collections.Generic.List[string]

function Add-ValidationError([string]$Message) {
    $Errors.Add($Message)
    Write-Host "ERROR: $Message" -ForegroundColor Red
}

# 1. Check no leftover CLAUDE_SKILL_DIR
$leftovers = Get-ChildItem -Path $SkillsDir -Recurse -File | Select-String -SimpleMatch 'CLAUDE_SKILL_DIR'
foreach ($match in $leftovers) {
    $rel = $match.Path.Substring($Root.Length + 1)
    Add-ValidationError "Found leftover CLAUDE_SKILL_DIR in ${rel}:$($match.LineNumber)"
}

# 2. Validate each skill directory
Get-ChildItem -Path $SkillsDir -Directory | ForEach-Object {
    $name = $_.Name
    if ($name -eq '_shared') { return }

    $skillFile = Join-Path $_.FullName 'SKILL.md'
    if (-not (Test-Path $skillFile)) {
        Add-ValidationError "${name}: missing SKILL.md"
        return
    }

    $lines = Get-Content -Path $skillFile
    if ($lines.Count -eq 0 -or $lines[0].Trim() -ne '---') {
        Add-ValidationError "${name}/SKILL.md: frontmatter must start on line 1"
    }

    if ($lines.Count -gt 500) {
        Add-ValidationError "${name}/SKILL.md: exceeds 500 lines ($($lines.Count))"
    }

    $fmEnd = -1
    for ($i = 1; $i -lt $lines.Count; $i++) {
        if ($lines[$i].Trim() -eq '---') {
            $fmEnd = $i
            break
        }
    }

    if ($fmEnd -lt 0) {
        Add-ValidationError "${name}/SKILL.md: unterminated YAML frontmatter"
        return
    }

    $fmLines = $lines[1..($fmEnd - 1)]
    $fmName = ($fmLines | Where-Object { $_ -match '^name:\s*(.+)$' } | Select-Object -First 1) -replace '^name:\s*', ''
    $fmDesc = ($fmLines | Where-Object { $_ -match '^description:\s*(.+)$' } | Select-Object -First 1) -replace '^description:\s*', ''

    if ($fmName.Trim() -ne $name) {
        Add-ValidationError "${name}/SKILL.md: frontmatter name '$fmName' does not match directory '$name'"
    }

    if ([string]::IsNullOrWhiteSpace($fmDesc)) {
        Add-ValidationError "${name}/SKILL.md: missing description in frontmatter"
    } elseif ($fmDesc.Trim().Length -gt 1024) {
        Add-ValidationError "${name}/SKILL.md: description exceeds 1024 characters ($($fmDesc.Trim().Length))"
    }

    foreach ($fmLine in $fmLines) {
        if ($fmLine -match '^[a-zA-Z0-9_-]+:\s+([^"''>|].*:\s+.*)$') {
            Add-ValidationError "${name}/SKILL.md: unquoted ': ' in YAML frontmatter value ($fmLine)"
        }
    }
}

# 3. Validate relative Markdown links inside skills/
$linkRegex = [regex]'\[[^\]]+\]\(([^)]+)\)'
Get-ChildItem -Path $SkillsDir -Recurse -Filter '*.md' -File | ForEach-Object {
    $mdFile = $_
    $mdDir = $mdFile.DirectoryName
    $content = Get-Content -Path $mdFile.FullName -Raw
    foreach ($m in $linkRegex.Matches($content)) {
        $rawLink = $m.Groups[1].Value.Trim()
        $link = ($rawLink -split '#')[0]
        if ([string]::IsNullOrWhiteSpace($link)) { continue }
        if ($link -match '^(https?://|mailto:|/)') { continue }

        $targetPath = Join-Path $mdDir $link
        if (-not (Test-Path -LiteralPath $targetPath)) {
            $rel = $mdFile.FullName.Substring($Root.Length + 1)
            Add-ValidationError "Broken link in ${rel}: $rawLink"
        }
    }
}

if ($Errors.Count -gt 0) {
    Write-Host "Validation failed with $($Errors.Count) error(s)." -ForegroundColor Red
    exit 1
}

Write-Host 'Validation passed.' -ForegroundColor Green

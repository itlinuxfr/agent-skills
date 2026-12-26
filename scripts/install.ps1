<#
.SYNOPSIS
Installs skills from this repository via directory junctions into one or more
assistant skill directories (global or project-level) on Windows.

.EXAMPLE
.\scripts\install.ps1 -Target all -DryRun
.\scripts\install.ps1 -Target claude,agy
.\scripts\install.ps1 -Project C:\path\to\my-repo
.\scripts\install.ps1 -Target all -Uninstall
#>
[CmdletBinding()]
param(
    [ValidateSet('agents', 'claude', 'copilot', 'agy', 'all')]
    [string[]]$Target = @(),

    [string]$Project = '',

    [switch]$DryRun,

    [switch]$Uninstall
)

$ErrorActionPreference = 'Stop'

$Root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$SkillsDir = Join-Path $Root 'skills'

$TargetMap = @{
    agents  = Join-Path $HOME '.agents\skills'
    claude  = Join-Path $HOME '.claude\skills'
    copilot = Join-Path $HOME '.copilot\skills'
    agy     = Join-Path $HOME '.gemini\config\skills'
}

$DestDirs = New-Object System.Collections.Generic.List[string]
function Add-Dest([string]$Path) {
    if (-not $DestDirs.Contains($Path)) {
        $DestDirs.Add($Path)
    }
}

foreach ($t in $Target) {
    if ($t -eq 'all') {
        foreach ($key in @('agents', 'claude', 'copilot', 'agy')) {
            Add-Dest $TargetMap[$key]
        }
    } else {
        Add-Dest $TargetMap[$t]
    }
}

if ($Project) {
    Add-Dest (Join-Path $Project '.agents\skills')
}

if ($DestDirs.Count -eq 0) {
    Write-Error 'Specify at least one -Target (agents, claude, copilot, agy, all) or -Project <dir>.'
    exit 1
}

$Items = Get-ChildItem -Path $SkillsDir -Directory | Where-Object {
    $_.Name -eq '_shared' -or (Test-Path (Join-Path $_.FullName 'SKILL.md'))
}

function Get-LinkTarget([System.IO.FileSystemInfo]$Entry) {
    if ($Entry.PSObject.Properties['Target'] -and $Entry.Target) {
        $raw = if ($Entry.Target -is [array]) { $Entry.Target[0] } else { [string]$Entry.Target }
        return $raw.TrimEnd('\')
    }
    return $null
}

foreach ($dest in $DestDirs) {
    Write-Host "==> $dest"
    if (-not $Uninstall -and -not (Test-Path $dest)) {
        if ($DryRun) {
            Write-Host "  [dry-run] mkdir $dest"
        } else {
            New-Item -ItemType Directory -Path $dest -Force | Out-Null
        }
    }

    foreach ($item in $Items) {
        $src = $item.FullName.TrimEnd('\')
        $dst = Join-Path $dest $item.Name
        $existing = if (Test-Path -LiteralPath $dst) { Get-Item -LiteralPath $dst -Force } else { $null }
        $isReparse = $existing -and (($existing.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0)

        if ($Uninstall) {
            if ($isReparse) {
                $linkTarget = Get-LinkTarget $existing
                if ($linkTarget -eq $src) {
                    if ($DryRun) {
                        Write-Host "  [dry-run] remove $dst"
                    } else {
                        # Use .NET Delete() so removing a junction never deletes target contents
                        [System.IO.Directory]::Delete($dst)
                        Write-Host "  removed $dst"
                    }
                } else {
                    Write-Host "  skip $dst (points elsewhere: $linkTarget)"
                }
            }
            continue
        }

        if ($isReparse) {
            $linkTarget = Get-LinkTarget $existing
            if ($linkTarget -eq $src) {
                Write-Host "  ok $($item.Name) (already linked)"
            } else {
                Write-Host "  skip $($item.Name) (existing link -> $linkTarget)"
            }
        } elseif ($existing) {
            Write-Host "  skip $($item.Name) (non-link already exists at $dst)"
        } else {
            if ($DryRun) {
                Write-Host "  [dry-run] junction $dst -> $src"
            } else {
                New-Item -ItemType Junction -Path $dst -Target $src | Out-Null
                Write-Host "  linked $($item.Name) -> $src"
            }
        }
    }
}

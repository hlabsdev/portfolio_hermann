# Lance la tache recurrente de publication du blog avec Claude Code.
# Le jeton BLOG_PUBLISH_TOKEN doit etre present dans l'environnement de la tache
# (coffre de secrets / profil utilisateur). Il ne doit jamais etre ecrit ici.
param(
    [string]$PermissionMode = ""
)
$ErrorActionPreference = "Stop"

$repo = Split-Path -Parent $PSScriptRoot
Set-Location $repo

if (-not $PermissionMode) {
    $PermissionMode = if ($env:CLAUDE_PERMISSION_MODE) { $env:CLAUDE_PERMISSION_MODE } else { "acceptEdits" }
}

if (-not (Get-Command claude -ErrorAction SilentlyContinue)) {
    [Console]::Error.WriteLine("CLI claude introuvable dans le PATH.")
    exit 127
}

$tokenFile = if ($env:BLOG_TOKEN_FILE) { $env:BLOG_TOKEN_FILE } else { Join-Path $HOME ".config/portfolio-hermann/blog.env" }
if (-not $env:BLOG_PUBLISH_TOKEN -and -not (Test-Path $tokenFile)) {
    [Console]::Error.WriteLine("BLOG_PUBLISH_TOKEN absent de l'environnement : configurer le secret Fly et le coffre de secrets de la tache.")
    exit 2
}

$prompt = Get-Content (Join-Path $repo "docs/tasks/redaction.md") -Raw
$claudeArgs = @("--permission-mode", $PermissionMode, "-p", $prompt)
if ($env:CLAUDE_EXTRA_ARGS) {
    $claudeArgs = @($env:CLAUDE_EXTRA_ARGS -split "\s+") + $claudeArgs
}

& claude @claudeArgs
exit $LASTEXITCODE

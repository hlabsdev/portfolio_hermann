# Lance la tache recurrente de publication du blog avec Claude Code.
# Le jeton BLOG_PUBLISH_TOKEN doit etre present dans l'environnement de la tache
# (coffre de secrets / profil utilisateur). Il ne doit jamais etre ecrit ici.
$ErrorActionPreference = "Stop"

$repo = Split-Path -Parent $PSScriptRoot
Set-Location $repo

if (-not (Get-Command claude -ErrorAction SilentlyContinue)) {
    [Console]::Error.WriteLine("CLI claude introuvable dans le PATH.")
    exit 127
}

if (-not $env:BLOG_PUBLISH_TOKEN) {
    [Console]::Error.WriteLine("BLOG_PUBLISH_TOKEN absent de l'environnement : configurer le secret Fly et le coffre de secrets de la tache.")
    exit 2
}

$prompt = Get-Content (Join-Path $repo "docs/claude-task.md") -Raw
& claude -p $prompt
exit $LASTEXITCODE

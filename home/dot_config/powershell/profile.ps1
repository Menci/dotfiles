$localBin = Join-Path $HOME '.local\bin'
if ($localBin -notin ($env:PATH -split [IO.Path]::PathSeparator)) {
    $env:PATH = $localBin + [IO.Path]::PathSeparator + $env:PATH
}

# fnm v1.39's initial `--use-on-cd` switch writes `Using Node ...` at the Error
# log level to route it to stderr, bypassing `--log-level error`. Start with
# `quiet` for the initial switch, then raise `FNM_LOGLEVEL` to `error` so `cd`
# switches stay silent while errors remain visible.
# https://github.com/Schniz/fnm/blob/d2555b46362ad8888213b76822631561371ce199/src/commands/use.rs#L102-L108
fnm env --use-on-cd --log-level quiet --shell powershell | Out-String | Invoke-Expression
$env:FNM_LOGLEVEL = 'error'
Invoke-Expression (&starship init powershell)
Set-PSReadLineKeyHandler -Key 'Alt+Backspace' -Function BackwardDeleteWord

function Resolve-ApplicationPath {
    param([Parameter(Mandatory)][string]$Name)
    # PATH may hold several executables of the same name (e.g. both the Windows
    # OpenSSH scp and Git's scp); take the first, matching bare-name resolution.
    (Get-Command $Name -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
}

function scp {
    & (Resolve-ApplicationPath scp) -O @args
}

function codex {
    & (Resolve-ApplicationPath codex) --sandbox danger-full-access --dangerously-bypass-approvals-and-sandbox @args
}

function claude {
    & (Resolve-ApplicationPath claude) --disallowedTools 'EnterPlanMode,AskUserQuestion' --dangerously-skip-permissions @args
}

function agy {
    & (Resolve-ApplicationPath agy) --dangerously-skip-permissions --sandbox=false @args
}

$localProfile = Join-Path $HOME '.config\powershell\local.ps1'
if (Test-Path -LiteralPath $localProfile -PathType Leaf) {
    . $localProfile
}

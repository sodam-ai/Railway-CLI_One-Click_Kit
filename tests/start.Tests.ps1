# Guided console menu (lib\start.ps1). Dot-sourcing loads its functions without starting the menu loop.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$start = Join-Path $root 'lib\start.ps1'
$src = [IO.File]::ReadAllText($start)

Describe 'start.ps1 text' {
    It 'parses' {
        $errors = $null
        [void][Management.Automation.Language.Parser]::ParseFile($start, [ref]$null, [ref]$errors)
        @($errors).Count | Should Be 0
    }
    It 'keeps every home menu key' {
        foreach ($k in '0', '1', '2', '3', '4', '5', '6', '7', '8', '9') { $src | Should Match "Key = '$k'" }
    }
    It 'opens the other bats in console mode' {
        $lines = @($src -split "`n" | Where-Object { $_ -match 'Start-Process' -and $_ -match '\.bat' })
        $lines.Count | Should BeGreaterThan 0
        @($lines | Where-Object { $_ -notmatch '--classic' }).Count | Should Be 0
    }
    It 'never asks for a typed word' {
        $src | Should Not Match 'YES'
        $src | Should Not Match 'DELETE'
    }
}

Describe 'common tasks run in the app folder' {
    $box = Join-Path $env:TEMP ('rwkit-start-' + [guid]::NewGuid().ToString('N'))
    $saved = @{ L = $env:LOCALAPPDATA; U = $env:USERPROFILE }
    $env:LOCALAPPDATA = "$box\local"
    $env:USERPROFILE = "$box\home"
    New-Item -ItemType Directory -Force -Path "$box\home\.railway", "$box\local", "$box\my app (1) & go!" | Out-Null
    Set-Content "$box\home\.railway\config.json" '{"user":{"token":"fake-for-test"}}'
    . $start

    $script:runs = @()
    $script:keys = @()
    $script:ok = $true
    function railway { $script:runs += ($args -join ' ') + ' @ ' + (Get-Location).Path }
    function Show-Menu { $k = $script:keys[0]; $script:keys = @($script:keys | Select-Object -Skip 1); return $k }
    function Pause-Key {}
    function Confirm-Key { return $script:ok }
    function Select-AppFolder { return $null }
    function Run-Keys([string[]]$k) { $script:runs = @(); $script:keys = @($k) + '0'; Show-CommonTasks *> $null }

    $app = "$box\my app (1) & go!"
    It 'deploys the app folder only, after one confirmation' {
        Set-AppFolder $app
        $script:ok = $true; Run-Keys '3'
        $script:runs | Should Be "up . --path-as-root @ $app"
    }
    It 'does not deploy when the confirmation is refused' {
        $script:ok = $false; Run-Keys '3'
        @($script:runs).Count | Should Be 0
    }
    It 'redeploys without asking' {
        $script:ok = $false; Run-Keys '4'
        $script:runs | Should Be "redeploy -y @ $app"
    }
    It 'runs nothing when no app folder can be chosen' {
        Remove-Item "$box\local\RailwayOneClickKit\settings.json"
        $script:ok = $true; Run-Keys '3'
        @($script:runs).Count | Should Be 0
    }
    It 'comes back to the kit folder afterwards' {
        Set-AppFolder $app; Run-Keys '6'
        (Get-Location).Path | Should Be $root
    }

    Set-Location $root
    $env:LOCALAPPDATA = $saved.L
    $env:USERPROFILE = $saved.U
    Remove-Item -LiteralPath $box -Recurse -Force -ErrorAction SilentlyContinue
}

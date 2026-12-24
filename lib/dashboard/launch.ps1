# Opens the app window. Exit 0 = the window is up; 1 = caller should stay in the console. ASCII only.
param([ValidateSet('home', 'install', 'features', 'uninstall')][string]$Screen = 'home')
$ErrorActionPreference = 'Stop'
try {
    $server = Join-Path $PSScriptRoot 'server.ps1'
    $common = Join-Path (Split-Path -Parent $PSScriptRoot) 'rw-common.ps1'
    foreach ($f in @($server, $common, (Join-Path $PSScriptRoot 'index.html'))) {
        if (-not (Test-Path -LiteralPath $f)) { exit 1 }
    }
    . $common
    if (-not (Find-KitBrowser)) { exit 1 }

    Write-Host '  Opening the window...'
    $dir = Join-Path $env:TEMP ('rwkit-dash-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
    $argLine = '-NoProfile -ExecutionPolicy Bypass -STA -File "' + $server + '" -Screen ' + $Screen + ' -Dir "' + $dir + '"'
    Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList $argLine -WindowStyle Hidden

    for ($i = 0; $i -lt 60; $i++) {
        if (Test-Path -LiteralPath (Join-Path $dir 'ready')) { exit 0 }
        if (Test-Path -LiteralPath (Join-Path $dir 'fail')) { break }
        Start-Sleep -Milliseconds 500
    }
    [IO.File]::WriteAllText((Join-Path $dir 'abort'), '')
    exit 1
} catch { exit 1 }

# Shared logic for the dashboard window and the console menus. Dot-source only: defines functions, runs nothing.
# Keep this file ASCII (no BOM needed). Korean text belongs in rw-cli.ps1 / server.ps1 / index.html.

function Get-KitDataDir { return (Join-Path $env:LOCALAPPDATA 'RailwayOneClickKit') }

# ---- app folder ------------------------------------------------------------
function ConvertTo-FolderKey([string]$Path) {
    return ([IO.Path]::GetFullPath($Path).TrimEnd('\') + '\')
}

# Folders that hold everything a person has. Deploying one of them whole uploads all of it.
function Get-PersonalFolders {
    $list = @('Desktop', 'DesktopDirectory', 'MyDocuments', 'MyPictures', 'MyMusic', 'MyVideos') |
        ForEach-Object { [Environment]::GetFolderPath($_) }
    $list += @($env:OneDrive, $env:OneDriveConsumer, $env:OneDriveCommercial)
    if ($env:USERPROFILE) {
        $list += @('Desktop', 'Documents', 'Downloads', 'Pictures', 'Music', 'Videos', 'OneDrive') |
            ForEach-Object { Join-Path $env:USERPROFILE $_ }
    }
    # Downloads can be moved and has no SpecialFolder name.
    $moved = (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders' -ErrorAction SilentlyContinue).'{374DE290-123F-4565-9164-39C4925E467B}'
    if ($moved) { $list += [Environment]::ExpandEnvironmentVariables($moved) }
    return @($list | Where-Object { $_ })
}

# '' = fine to deploy from; otherwise why not.
function Test-AppFolder([string]$Path, [string]$KitRoot) {
    # \\server\share is the top of a disk, like C:\. Checked on the text so no network call is needed.
    if ($Path -match '^\\\\[^\\]+\\[^\\]+\\?$') { return 'drive-root' }
    if (-not $Path -or -not (Test-Path -LiteralPath $Path -PathType Container)) { return 'missing' }
    $p = ConvertTo-FolderKey $Path
    $k = ConvertTo-FolderKey $KitRoot
    $cmp = [StringComparison]::OrdinalIgnoreCase
    if ($p.Equals([IO.Path]::GetPathRoot($p), $cmp)) { return 'drive-root' }
    # The profile itself or any folder above it (C:\Users) would upload everything the user owns.
    if ($env:USERPROFILE -and (ConvertTo-FolderKey $env:USERPROFILE).StartsWith($p, $cmp)) { return 'home' }
    if ($p.StartsWith($k, $cmp)) { return 'kit' }
    if ($k.StartsWith($p, $cmp)) { return 'contains-kit' }
    $private = @($env:windir, $env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:ProgramData)
    if ($env:USERPROFILE) { $private += @('AppData', '.ssh', '.railway') | ForEach-Object { Join-Path $env:USERPROFILE $_ } }
    foreach ($base in $private) {
        if ($base -and $p.StartsWith((ConvertTo-FolderKey $base), $cmp)) { return 'system' }
    }
    # Only the folder itself: a project inside Desktop or Documents is fine.
    foreach ($base in (Get-PersonalFolders)) {
        if ($p.Equals((ConvertTo-FolderKey $base), $cmp)) { return 'personal' }
    }
    return ''
}

function Get-AppFolder {
    $file = Join-Path (Get-KitDataDir) 'settings.json'
    if (-not (Test-Path -LiteralPath $file)) { return $null }
    # A damaged file or an unreachable network share means "not chosen yet". Test-Path throws on both.
    try {
        $folder = ([IO.File]::ReadAllText($file) | ConvertFrom-Json).appFolder
        if ($folder -is [string] -and $folder -and (Test-Path -LiteralPath $folder -PathType Container)) { return $folder }
    } catch {}
    return $null
}

function Set-AppFolder([string]$Path) {
    try {
        $dir = Get-KitDataDir
        New-Item -ItemType Directory -Force -Path $dir -ErrorAction Stop | Out-Null
        $json = @{ appFolder = $Path } | ConvertTo-Json -Compress
        [IO.File]::WriteAllText((Join-Path $dir 'settings.json'), $json, (New-Object Text.UTF8Encoding $false))
        return $true
    } catch { return $false }
}

# Windows folder dialog. A top-most owner window keeps it from opening behind the app window.
function Select-AppFolder([string]$Initial) {
    Add-Type -AssemblyName System.Windows.Forms
    # In a process started hidden (the dashboard server) the first window never becomes top-most,
    # so open and close a throw-away one before the real owner.
    $first = New-Object System.Windows.Forms.Form
    $first.ShowInTaskbar = $false
    $first.Opacity = 0
    $first.Show()
    $first.Close()
    $owner = New-Object System.Windows.Forms.Form
    $owner.TopMost = $true
    $owner.ShowInTaskbar = $false
    $owner.Opacity = 0
    $owner.Show()
    $owner.Activate()
    try {
        $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
        $dlg.ShowNewFolderButton = $true
        if ($Initial -and (Test-Path -LiteralPath $Initial)) { $dlg.SelectedPath = $Initial }
        if ($dlg.ShowDialog($owner) -eq [System.Windows.Forms.DialogResult]::OK) { return $dlg.SelectedPath }
        return $null
    } finally { $owner.Close() }
}

# ---- user PATH -------------------------------------------------------------
# Reads the stored text without expanding %VARS%, keeps the value kind, backs up before writing.
function Update-UserPath([string]$Dir, [string]$Mode, [string]$SubKey = 'Environment', [string]$BackupDir) {
    if (-not $BackupDir) { $BackupDir = Join-Path (Get-KitDataDir) 'backup' }
    $key = $null
    try {
        $key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($SubKey, $true)
        if (-not $key) { return 'failed' }
        $exists = @($key.GetValueNames()) -contains 'Path'
        $raw = [string]$key.GetValue('Path', '', [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
        $kind = [Microsoft.Win32.RegistryValueKind]::ExpandString
        if ($exists) { $kind = $key.GetValueKind('Path') }

        $want = [Environment]::ExpandEnvironmentVariables($Dir).TrimEnd('\')
        $parts = @()
        if ($raw) { $parts = @($raw -split ';') }
        $same = { param($e) $e -and [Environment]::ExpandEnvironmentVariables($e).Trim().TrimEnd('\') -ieq $want }
        $found = @($parts | Where-Object { & $same $_ }).Count -gt 0

        if ($Mode -eq 'Add') {
            if ($found) { return 'unchanged' }
            $new = if ($raw) { $raw.TrimEnd(';') + ';' + $Dir } else { $Dir }
        } elseif ($Mode -eq 'Remove') {
            if (-not $found) { return 'unchanged' }
            $new = @($parts | Where-Object { -not (& $same $_) }) -join ';'
        } else { return 'failed' }

        if ($exists) {
            New-Item -ItemType Directory -Force -Path $BackupDir -ErrorAction Stop | Out-Null
            $file = Join-Path $BackupDir ('path-' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff') + '.txt')
            [IO.File]::WriteAllText($file, $raw, (New-Object Text.UTF8Encoding $false))
        }
        $key.SetValue('Path', $new, $kind)
        if ($SubKey -eq 'Environment') { Send-EnvironmentChanged }
        return 'changed'
    } catch { return 'failed' }
    finally { if ($key) { $key.Close() } }
}

function Send-EnvironmentChanged {
    try {
        if (-not ('RailwayKit.Native' -as [type])) {
            Add-Type -Namespace RailwayKit -Name Native -MemberDefinition '[DllImport("user32.dll", CharSet = CharSet.Auto)] public static extern System.IntPtr SendMessageTimeout(System.IntPtr hWnd, uint Msg, System.UIntPtr wParam, string lParam, uint flags, uint timeout, out System.UIntPtr result);'
        }
        $out = [UIntPtr]::Zero
        [void][RailwayKit.Native]::SendMessageTimeout([IntPtr]0xffff, 0x1A, [UIntPtr]::Zero, 'Environment', 2, 3000, [ref]$out)
    } catch {}
}

# ---- app window browser ----------------------------------------------------
function Find-KitBrowser {
    foreach ($base in @($env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:LOCALAPPDATA)) {
        if (-not $base) { continue }
        foreach ($rel in @('\Microsoft\Edge\Application\msedge.exe', '\Google\Chrome\Application\chrome.exe')) {
            if (Test-Path -LiteralPath ($base + $rel)) { return ($base + $rel) }
        }
    }
    return $null
}

# ---- finding railway -------------------------------------------------------
function Get-RegistryPathText([string]$Scope) {
    return [string][Environment]::GetEnvironmentVariable('Path', $Scope)
}

# What this process already has first, then anything added to the registry since it started.
function Get-KitPath {
    $all = New-Object System.Collections.ArrayList
    $seen = @{}
    foreach ($text in @($env:Path, (Get-RegistryPathText 'Machine'), (Get-RegistryPathText 'User'))) {
        foreach ($part in ([string]$text -split ';')) {
            if (-not $part) { continue }
            $dir = [Environment]::ExpandEnvironmentVariables($part).Trim().Trim('"').TrimEnd('\')
            if ($dir -and -not $seen.ContainsKey($dir.ToLower())) { $seen[$dir.ToLower()] = 1; [void]$all.Add($dir) }
        }
    }
    return ($all -join ';')
}

function Find-OnKitPath([string[]]$Names) {
    foreach ($dir in ((Get-KitPath) -split ';')) {
        foreach ($n in $Names) {
            $full = $dir + '\' + $n
            if (Test-Path -LiteralPath $full -PathType Leaf -ErrorAction SilentlyContinue) { $full }
        }
    }
}

function Get-ExeVersion([string]$Exe) {
    # a warning on stderr must not turn a working program into a "broken" one under a caller's 'Stop'
    $ErrorActionPreference = 'Continue'
    try {
        $out = (& $Exe --version 2>$null | Out-String)
        if ($LASTEXITCODE -eq 0 -and $out -match '(\d+\.\d+\.\d+)') { return $Matches[1] }
    } catch {}
    return $null
}

function Get-InstallMethod([string]$Exe) {
    $dir = Split-Path -Parent $Exe
    if ($dir -ieq ($env:LOCALAPPDATA + '\Programs\Railway')) { return 'binary' }
    if ($dir -ieq ($env:APPDATA + '\npm') -or (Test-Path -LiteralPath ($dir + '\node_modules\@railway\cli'))) { return 'npm' }
    if ($Exe -match '\\scoop\\') { return 'scoop' }
    if ($Exe -match '\\\.cargo\\bin\\') { return 'cargo' }
    return 'other'
}

function Get-RailwayInfo {
    $hits = @(Find-OnKitPath @('railway.exe', 'railway.cmd', 'railway.bat'))
    if ($hits.Count -eq 0) { return @{ found = $false; runs = $false; version = $null; path = $null; method = 'none'; others = @() } }
    $exe = $hits[0]
    $mine = Split-Path -Parent $exe
    $others = @($hits | ForEach-Object { Split-Path -Parent $_ } | Where-Object { $_ -ine $mine } | Select-Object -Unique)
    $version = Get-ExeVersion $exe
    return @{ found = $true; runs = [bool]$version; version = $version; path = $exe; method = (Get-InstallMethod $exe); others = $others }
}

# ---- update ----------------------------------------------------------------
function Get-LatestRelease {
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        $r = Invoke-RestMethod -Uri 'https://api.github.com/repos/railwayapp/cli/releases/latest' -Headers @{ 'User-Agent' = 'railway-one-click-kit' } -TimeoutSec 15
        $ver = ([string]$r.tag_name).TrimStart('v')
        $asset = $r.assets | Where-Object { $_.name -eq ('railway-v' + $ver + '-x86_64-pc-windows-msvc.tar.gz') } | Select-Object -First 1
        if (-not $asset) { return $null }
        return @{ version = $ver; url = $asset.browser_download_url; sha256 = (([string]$asset.digest) -replace '^sha256:', '') }
    } catch { return $null }
}

# Downloads next to the old exe and only swaps after the new one proved it runs. $true on success.
function Install-ReleaseBinary($Release, [string]$Target, [scriptblock]$Download) {
    $work = Join-Path $env:TEMP ('railway-kit-' + [guid]::NewGuid().ToString('N'))
    $ErrorActionPreference = 'Continue'
    try {
        New-Item -ItemType Directory -Force -Path $work | Out-Null
        $archive = Join-Path $work 'railway.tar.gz'
        & $Download $Release.url $archive | Out-Null
        if (-not $Release.sha256 -or (Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash -ine $Release.sha256) { return $false }
        & ($env:SystemRoot + '\System32\tar.exe') -xzf $archive -C $work 2>$null
        $new = Join-Path $work 'railway.exe'
        if (-not (Test-Path -LiteralPath $new) -or (Get-ExeVersion $new) -ne $Release.version) { return $false }
        $old = $Target + '.old'
        Remove-Item -LiteralPath $old -Force -ErrorAction SilentlyContinue
        Move-Item -LiteralPath $Target -Destination $old -ErrorAction Stop
        try { Move-Item -LiteralPath $new -Destination $Target -ErrorAction Stop }
        catch { Move-Item -LiteralPath $old -Destination $Target -ErrorAction SilentlyContinue; return $false }
        Remove-Item -LiteralPath $old -Force -ErrorAction SilentlyContinue
        return $true
    } catch { return $false }
    finally { Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue }
}

# Result is judged by the version that actually runs afterwards, never by an exit code.
function Update-Railway([scriptblock]$GetRelease, [scriptblock]$Download, [scriptblock]$RunPackageManager) {
    if (-not $GetRelease) { $GetRelease = { Get-LatestRelease } }
    if (-not $Download) { $Download = { param($url, $dest) $ProgressPreference = 'SilentlyContinue'; Invoke-WebRequest -Uri $url -OutFile $dest -UseBasicParsing -TimeoutSec 600 } }
    if (-not $RunPackageManager) { $RunPackageManager = { param($exe, $pmArgs) & $exe @pmArgs | Out-Host; return $LASTEXITCODE } }

    $info = Get-RailwayInfo
    $out = @{ result = 'broken'; before = $info.version; after = $info.version; path = $info.path; others = $info.others; latest = $null; method = $info.method }
    if (-not $info.runs) { return $out }
    if (@('binary', 'npm', 'scoop') -notcontains $info.method) { $out.result = 'unsupported'; return $out }

    $rel = & $GetRelease
    if ($rel) {
        $out.latest = $rel.version
        if ([version]$info.version -ge [version]$rel.version) { $out.result = 'current'; return $out }
    }

    if ($info.method -eq 'binary') {
        if (-not $rel) { $out.result = 'unverified'; return $out }
        [void](Install-ReleaseBinary $rel $info.path $Download)
    } elseif ($info.method -eq 'npm') {
        $npm = @(Find-OnKitPath @('npm.cmd'))[0]
        if ($npm) { [void](& $RunPackageManager $npm @('install', '-g', '@railway/cli@latest')) }
    } else {
        $scoop = @(Find-OnKitPath @('scoop.cmd'))[0]
        if ($scoop) { [void](& $RunPackageManager $scoop @('update', 'railway')) }
    }

    $out.after = Get-ExeVersion $info.path
    if ($out.after -and [version]$out.after -gt [version]$info.version) { $out.result = 'updated' }
    elseif (-not $rel) { $out.result = 'unverified' }
    else { $out.result = 'failed' }
    return $out
}

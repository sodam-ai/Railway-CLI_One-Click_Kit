# Pester 3.4 tests for lib\rw-common.ps1. Run: powershell -NoProfile -Command "Invoke-Pester tests\rw-common.Tests.ps1"
# Never touches the real user PATH, %USERPROFILE% or %LOCALAPPDATA%: env vars point into a temp folder.
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path (Split-Path -Parent $here) 'lib\rw-common.ps1')

$script:realEnv = @{ LOCALAPPDATA = $env:LOCALAPPDATA; USERPROFILE = $env:USERPROFILE; APPDATA = $env:APPDATA; Path = $env:Path }
$script:box = Join-Path $env:TEMP ('rwkit-test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path "$box\local", "$box\roaming", "$box\home" | Out-Null
$env:LOCALAPPDATA = "$box\local"; $env:APPDATA = "$box\roaming"; $env:USERPROFILE = "$box\home"

function New-Dir([string]$p) { New-Item -ItemType Directory -Force -Path $p | Out-Null; return $p }

Describe 'Test-AppFolder' {
    $kit = New-Dir "$box\work\kit"
    New-Dir "$kit\lib" | Out-Null
    It 'rejects the kit folder itself' { Test-AppFolder $kit $kit | Should Be 'kit' }
    It 'rejects a folder inside the kit' { Test-AppFolder "$kit\lib" $kit | Should Be 'kit' }
    It 'rejects a folder that contains the kit' { Test-AppFolder "$box\work" $kit | Should Be 'contains-kit' }
    It 'ignores case and trailing backslash' { Test-AppFolder ($kit.ToUpper() + '\') $kit | Should Be 'kit' }
    It 'rejects a drive root' { Test-AppFolder 'C:\' $kit | Should Be 'drive-root' }
    It 'rejects the user home folder' { Test-AppFolder $env:USERPROFILE $kit | Should Be 'home' }
    It 'rejects a folder above the user home' {
        $old = $env:USERPROFILE
        try {
            $env:USERPROFILE = New-Dir "$box\people\me"
            Test-AppFolder "$box\people" $kit | Should Be 'home'
        } finally { $env:USERPROFILE = $old }
    }
    It 'rejects <name> and everything under it' -TestCases @(
        @{ name = 'AppData'; dir = 'AppData\Roaming\tool' }
        @{ name = '.ssh'; dir = '.ssh' }
        @{ name = '.railway'; dir = '.railway' }
    ) {
        param($name, $dir)
        Test-AppFolder (New-Dir "$env:USERPROFILE\$dir") $kit | Should Be 'system'
    }
    It 'rejects the Windows and Program Files folders' {
        Test-AppFolder $env:windir $kit | Should Be 'system'
        Test-AppFolder $env:ProgramFiles $kit | Should Be 'system'
    }
    It 'rejects <name> itself but accepts a project inside it' -TestCases @(
        @{ name = 'Desktop' }, @{ name = 'Documents' }, @{ name = 'Downloads' }, @{ name = 'Pictures' }, @{ name = 'OneDrive' }
    ) {
        param($name)
        Test-AppFolder (New-Dir "$env:USERPROFILE\$name") $kit | Should Be 'personal'
        Test-AppFolder (New-Dir "$env:USERPROFILE\$name\my-app") $kit | Should Be ''
    }
    # A fresh process with the real profile, like real use: inside this one Windows keeps the answer it
    # first gave under the faked profile. Test-AppFolder only reads, so nothing is touched.
    It 'rejects the Documents and Downloads folders Windows reports, wherever they are' {
        $probe = @'
$ProgressPreference = 'SilentlyContinue'
. $env:RWKIT_LIB
$downloads = (New-Object -ComObject Shell.Application).NameSpace('shell:Downloads').Self.Path
(Test-AppFolder ([Environment]::GetFolderPath('MyDocuments')) $env:RWKIT_KIT) + ' ' + (Test-AppFolder $downloads $env:RWKIT_KIT)
'@
        $fake = @{ USERPROFILE = $env:USERPROFILE; APPDATA = $env:APPDATA; LOCALAPPDATA = $env:LOCALAPPDATA }
        try {
            foreach ($name in @($fake.Keys)) { Set-Item "env:$name" $script:realEnv[$name] }
            $env:RWKIT_LIB = Join-Path (Split-Path -Parent $here) 'lib\rw-common.ps1'
            $env:RWKIT_KIT = $kit
            $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($probe))
            (powershell -NoProfile -ExecutionPolicy Bypass -EncodedCommand $encoded) | Should Be 'personal personal'
        } finally {
            foreach ($name in @($fake.Keys)) { Set-Item "env:$name" $fake[$name] }
            Remove-Item env:RWKIT_LIB, env:RWKIT_KIT -ErrorAction SilentlyContinue
        }
    }
    It 'rejects the top of a network share like a drive root' { Test-AppFolder '\\server\share' $kit | Should Be 'drive-root' }
    It 'reports a missing folder' { Test-AppFolder "$box\nope" $kit | Should Be 'missing' }
    It 'accepts a sibling whose name starts like the kit' { Test-AppFolder (New-Dir "$box\work\kit-app") $kit | Should Be '' }
    It 'accepts spaces, Korean and ! & ( )' {
        $odd = New-Dir ("$box\work\" + [char]0xB0B4 + ' ' + [char]0xC571 + ' (1) & test!')
        Test-AppFolder $odd $kit | Should Be ''
    }
}

Describe 'Get-AppFolder / Set-AppFolder' {
    It 'is null before anything is saved' { Get-AppFolder | Should Be $null }
    $app = New-Dir ("$box\apps\" + [char]0xC571 + ' one')
    It 'returns what was saved, Korean included' { Set-AppFolder $app; Get-AppFolder | Should Be $app }
    It 'keeps the settings under LOCALAPPDATA' { Test-Path "$box\local\RailwayOneClickKit\settings.json" | Should Be $true }
    It 'is null once the folder is deleted' { Remove-Item -LiteralPath $app -Force; Get-AppFolder | Should Be $null }
}

Describe 'Get-AppFolder with a damaged or unreachable setting' {
    $data = "$box\local\RailwayOneClickKit"; $file = "$data\settings.json"
    New-Item -ItemType Directory -Force -Path $data | Out-Null
    $damaged = @{
        'an unreachable network share' = '{"appFolder":"\\\\no-such-host-rwkit\\share\\app"}'
        'impossible characters'        = '{"appFolder":"a|b<c>"}'
        'a number'                     = '{"appFolder":123}'
        'a list'                       = ('{"appFolder":["' + $box.Replace('\', '\\') + '"]}')
        'not JSON at all'              = 'garbage'
    }
    foreach ($name in $damaged.Keys) {
        It "is null and does not throw for $name" {
            [IO.File]::WriteAllText($file, $damaged[$name])
            $ErrorActionPreference = 'Stop'
            Get-AppFolder | Should Be $null
        }
    }
    It 'Set-AppFolder answers false, without throwing, when the file cannot be written' {
        [IO.File]::WriteAllText($file, '{}')
        Set-ItemProperty -LiteralPath $file -Name IsReadOnly -Value $true
        $ErrorActionPreference = 'Stop'
        try { Set-AppFolder $box | Should Be $false } finally { Set-ItemProperty -LiteralPath $file -Name IsReadOnly -Value $false }
    }
    It 'Set-AppFolder answers true when it saved' { Set-AppFolder $box | Should Be $true }
}

Describe 'Update-UserPath (on a throw-away registry key)' {
    $sub = 'Software\RailwayKitTest'
    $bk = "$box\backup"
    $script:hk = "HKCU:\$sub"
    function Reset-Key([string]$value, [string]$kind) {
        Remove-Item -Path $script:hk -Recurse -Force -ErrorAction SilentlyContinue
        New-Item -Path $script:hk -Force | Out-Null
        New-ItemProperty -Path $script:hk -Name Path -Value $value -PropertyType $kind | Out-Null
        Remove-Item -LiteralPath $bk -Recurse -Force -ErrorAction SilentlyContinue
    }
    function Raw { (Get-Item $script:hk).GetValue('Path', '', 'DoNotExpandEnvironmentNames') }
    function Kind { [string](Get-Item $script:hk).GetValueKind('Path') }

    It 'adds a folder and keeps %VARS% and the value kind' {
        Reset-Key '%USERPROFILE%\x;C:\a' ExpandString
        Update-UserPath 'C:\b' Add $sub $bk | Should Be 'changed'
        Raw | Should BeExactly '%USERPROFILE%\x;C:\a;C:\b'
        Kind | Should Be 'ExpandString'
        @(Get-ChildItem $bk).Count | Should Be 1
        [IO.File]::ReadAllText((Get-ChildItem $bk).FullName) | Should BeExactly '%USERPROFILE%\x;C:\a'
    }
    It 'does nothing, and writes no backup, when already there' {
        Reset-Key '%USERPROFILE%\x;C:\a\' ExpandString
        Update-UserPath 'c:\A' Add $sub $bk | Should Be 'unchanged'
        Update-UserPath "$env:USERPROFILE\x" Add $sub $bk | Should Be 'unchanged'
        Test-Path $bk | Should Be $false
    }
    It 'removes a folder written with %VARS%' {
        Reset-Key 'C:\a;%USERPROFILE%\x;C:\c' ExpandString
        Update-UserPath "$env:USERPROFILE\x" Remove $sub $bk | Should Be 'changed'
        Raw | Should BeExactly 'C:\a;C:\c'
    }
    It 'removing something absent changes nothing' {
        Reset-Key 'C:\a' ExpandString
        Update-UserPath 'C:\zz' Remove $sub $bk | Should Be 'unchanged'
    }
    It 'keeps a plain String value as String' {
        Reset-Key 'C:\a' String
        Update-UserPath 'C:\b' Add $sub $bk | Should Be 'changed'
        Kind | Should Be 'String'
    }
    It 'creates the value when the user has none' {
        Remove-Item -Path $script:hk -Recurse -Force -ErrorAction SilentlyContinue
        New-Item -Path $script:hk -Force | Out-Null
        Update-UserPath 'C:\b' Add $sub $bk | Should Be 'changed'
        Raw | Should BeExactly 'C:\b'
    }
    Remove-Item -Path $script:hk -Recurse -Force -ErrorAction SilentlyContinue
}

# ---- update -----------------------------------------------------------------
# A real (tiny) railway.exe that only answers --version, so Update-Railway runs real files.
$script:tpl = "$box\tpl"
function New-FakeExe([string]$version) {
    New-Item -ItemType Directory -Force -Path $script:tpl | Out-Null
    $exe = "$($script:tpl)\railway-$version.exe"
    if (-not (Test-Path $exe)) {
        $code = 'public class P' + ($version -replace '\.', '_') + ' { public static int Main(string[] a) { System.Console.WriteLine("railway ' + $version + '"); return 0; } }'
        Add-Type -TypeDefinition $code -OutputType ConsoleApplication -OutputAssembly $exe
    }
    return $exe
}
function New-Archive([string]$sourceExe) {
    $work = "$box\pack-" + [guid]::NewGuid().ToString('N')
    New-Item -ItemType Directory -Force -Path $work | Out-Null
    Copy-Item $sourceExe "$work\railway.exe"
    $tgz = "$work.tar.gz"
    & "$env:SystemRoot\System32\tar.exe" -czf $tgz -C $work railway.exe
    return $tgz
}
function New-Release([string]$version, [string]$archive) {
    return @{ version = $version; url = $archive; sha256 = (Get-FileHash $archive -Algorithm SHA256).Hash.ToLower() }
}

Describe 'Get-RailwayInfo / Update-Railway' {
    $old = New-FakeExe '1.0.0'
    $new = New-FakeExe '2.0.0'
    $archive = New-Archive $new
    $binDir = "$env:LOCALAPPDATA\Programs\Railway"
    $sys = "$env:SystemRoot\System32"
    function Get-RegistryPathText([string]$Scope) { return '' }
    function Install-Binary([string]$exe) {
        Remove-Item -LiteralPath $binDir -Recurse -Force -ErrorAction SilentlyContinue
        New-Item -ItemType Directory -Force -Path $binDir | Out-Null
        Copy-Item $exe "$binDir\railway.exe"
        $env:Path = "$binDir;$sys"
    }
    function Hash([string]$f) { (Get-FileHash $f).Hash }
    $script:downloads = 0
    $download = { param($url, $dest) $script:downloads++; Copy-Item -LiteralPath $url -Destination $dest }
    $script:release = New-Release '2.0.0' $archive
    $getRelease = { $script:release }
    $script:ran = @()
    $runPm = { param($exe, $pmArgs) $script:ran += "$exe $($pmArgs -join ' ')"; return 0 }

    It 'reports nothing installed' {
        $env:Path = $sys
        $i = Get-RailwayInfo
        $i.found | Should Be $false
        $i.method | Should Be 'none'
    }
    It 'still runs when the program also writes a warning, even under Stop' {
        $npm = "$env:APPDATA\npm"
        New-Item -ItemType Directory -Force -Path $npm | Out-Null
        Set-Content "$npm\railway.cmd" "@echo off`r`necho update available 1>&2`r`necho railway 3.2.1"
        $env:Path = "$npm;$sys"
        $ErrorActionPreference = 'Stop'
        $i = Get-RailwayInfo
        $i.runs | Should Be $true
        $i.version | Should Be '3.2.1'
        Remove-Item -LiteralPath $npm -Recurse -Force
    }
    It 'recognises the kit binary and its version' {
        Install-Binary $old
        $i = Get-RailwayInfo
        $i.method | Should Be 'binary'
        $i.version | Should Be '1.0.0'
        $i.runs | Should Be $true
        @($i.others).Count | Should Be 0
    }
    It 'counts two npm shims in one folder once, and lists a second folder' {
        Install-Binary $old
        $npm = "$env:APPDATA\npm"
        New-Item -ItemType Directory -Force -Path $npm | Out-Null
        Set-Content "$npm\railway" 'sh' ; Set-Content "$npm\railway.cmd" '@echo railway 0.9.0'
        $env:Path = "$binDir;$npm;$sys"
        $i = Get-RailwayInfo
        $i.path | Should Be "$binDir\railway.exe"
        @($i.others).Count | Should Be 1
        Remove-Item -LiteralPath $npm -Recurse -Force
    }
    It 'updates the binary and reports the new version' {
        Install-Binary $old; $script:release = New-Release '2.0.0' $archive
        $r = Update-Railway $getRelease $download $runPm
        $r.result | Should Be 'updated'
        $r.before | Should Be '1.0.0'
        $r.after | Should Be '2.0.0'
        (& "$binDir\railway.exe" --version) | Should Be 'railway 2.0.0'
    }
    It 'does not download when already latest' {
        Install-Binary $new; $script:downloads = 0
        (Update-Railway $getRelease $download $runPm).result | Should Be 'current'
        $script:downloads | Should Be 0
    }
    It 'says unverified when the latest version cannot be learned' {
        Install-Binary $old; $script:downloads = 0
        (Update-Railway { $null } $download $runPm).result | Should Be 'unverified'
        $script:downloads | Should Be 0
    }
    It 'keeps the old file when the checksum differs' {
        Install-Binary $old; $h = Hash "$binDir\railway.exe"
        $bad = @{ version = '2.0.0'; url = $archive; sha256 = ('0' * 64) }
        (Update-Railway { $bad } $download $runPm).result | Should Be 'failed'
        Hash "$binDir\railway.exe" | Should Be $h
    }
    It 'does not run a download that comes without a checksum' {
        Install-Binary $old; $h = Hash "$binDir\railway.exe"
        $bare = @{ version = '2.0.0'; url = $archive; sha256 = '' }
        (Update-Railway { $bare } $download $runPm).result | Should Be 'failed'
        Hash "$binDir\railway.exe" | Should Be $h
    }
    It 'keeps the old file when the download is not the promised version' {
        Install-Binary $old; $h = Hash "$binDir\railway.exe"
        $wrong = New-Release '3.0.0' $archive
        (Update-Railway { $wrong } $download $runPm).result | Should Be 'failed'
        Hash "$binDir\railway.exe" | Should Be $h
    }
    It 'keeps the old file when it cannot be replaced' {
        Install-Binary $old; $h = Hash "$binDir\railway.exe"
        $lock = [IO.File]::Open("$binDir\railway.exe", 'Open', 'Read', 'Read')
        try { $r = Update-Railway $getRelease $download $runPm } finally { $lock.Close() }
        $r.result | Should Be 'failed'
        Hash "$binDir\railway.exe" | Should Be $h
    }
    It 'says failed when npm ran but the version did not move' {
        $npm = "$env:APPDATA\npm"
        New-Item -ItemType Directory -Force -Path $npm | Out-Null
        Set-Content "$npm\railway.cmd" '@echo railway 1.0.0'
        Set-Content "$npm\npm.cmd" '@exit /b 0'
        $env:Path = "$npm;$sys"; $script:ran = @()
        $r = Update-Railway $getRelease $download $runPm
        $r.result | Should Be 'failed'
        $script:ran.Count | Should Be 1
        $script:ran[0] | Should Match 'install -g @railway/cli@latest'
        Remove-Item -LiteralPath $npm -Recurse -Force
    }
    It 'says unsupported for an install it does not know' {
        $other = "$box\elsewhere"
        New-Item -ItemType Directory -Force -Path $other | Out-Null
        Copy-Item $old "$other\railway.exe" -Force
        $env:Path = "$other;$sys"
        (Update-Railway $getRelease $download $runPm).result | Should Be 'unsupported'
    }
    It 'says broken when the program no longer runs' {
        Install-Binary $old
        Set-Content "$binDir\railway.exe" 'not a program'
        (Update-Railway $getRelease $download $runPm).result | Should Be 'broken'
    }
}

# restore the real environment for whoever runs after us
foreach ($k in $script:realEnv.Keys) { Set-Item "env:$k" $script:realEnv[$k] }
Remove-Item -LiteralPath $script:box -Recurse -Force -ErrorAction SilentlyContinue

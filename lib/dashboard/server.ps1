# Window server for the Railway kit. ASCII only. Started hidden by launch.ps1.
# Listens on 127.0.0.1 only, one-time token, fixed action names: no command text or path comes from the page.
param([string]$Screen = 'home', [string]$Dir)
$ErrorActionPreference = 'Stop'
$Lib = Split-Path -Parent $PSScriptRoot
$KitRoot = Split-Path -Parent $Lib
. (Join-Path $Lib 'rw-common.ps1')
$env:NoDefaultCurrentDirectoryInExePath = '1'

$script:child = $null
$script:childLog = $null
$script:childEnc = $null
$script:runSeq = 0
$script:lastPing = Get-Date
$script:byeAt = $null
$script:browser = $null
$script:listener = $null
$cp949 = [Text.Encoding]::GetEncoding(949)
$utf8 = New-Object Text.UTF8Encoding $false

$AllActs = @('install', 'update', 'uninstall', 'login', 'deploy', 'deploy-new', 'redeploy', 'logs', 'build-logs', 'domain-list', 'domain-create')
$ConfirmActs = @('uninstall', 'deploy', 'deploy-new', 'redeploy', 'domain-create')
$FolderActs = @('deploy', 'deploy-new', 'redeploy', 'logs', 'build-logs', 'domain-list', 'domain-create')
$KitActs = @('install', 'update', 'uninstall')
$CliArgs = @{
    'login'         = 'login'
    'deploy'        = 'up "%RW_APP%" --path-as-root --ci'
    'deploy-new'    = 'up "%RW_APP%" --path-as-root --new -y --ci'
    'redeploy'      = 'redeploy -y'
    'logs'          = 'logs -n 200'
    'build-logs'    = 'logs --build -n 200'
    'domain-list'   = 'domain list --json'
    'domain-create' = 'domain --json'
}

function Child-Running { return ($null -ne $script:child -and -not $script:child.HasExited) }

function Stop-Tree($p) {
    if ($null -ne $p -and -not $p.HasExited) {
        try { & "$env:SystemRoot\System32\taskkill.exe" /PID $p.Id /T /F 2>&1 | Out-Null } catch {}
    }
}

function Get-Folder {
    $path = Get-AppFolder
    $reason = if ($path) { Test-AppFolder $path $KitRoot } else { 'missing' }
    return @{ path = $path; reason = [string]$reason }
}

# One quick CLI question, never longer than $Seconds. rc = $null means no answer in time.
function Invoke-Cli([string]$Exe, [string]$Arguments, [string]$WorkDir, [int]$Seconds = 15) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    if ($Exe -match '\.(cmd|bat)\z') {
        $psi.FileName = $env:ComSpec
        $psi.Arguments = '/d /s /c ""' + $Exe + '" ' + $Arguments + '"'
    } else {
        $psi.FileName = $Exe
        $psi.Arguments = $Arguments
    }
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardInput = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = $utf8
    $psi.StandardErrorEncoding = $utf8
    $psi.WorkingDirectory = $WorkDir
    $p = [System.Diagnostics.Process]::Start($psi)
    $p.StandardInput.Close()
    $out = $p.StandardOutput.ReadToEndAsync()
    $err = $p.StandardError.ReadToEndAsync()
    if (-not $p.WaitForExit($Seconds * 1000)) {
        Stop-Tree $p
        return @{ rc = $null; out = ''; err = '' }
    }
    return @{ rc = $p.ExitCode; out = $out.Result; err = $err.Result }
}

function Get-Account($Info) {
    $a = @{ login = 'unknown'; who = ''; link = 'unknown'; project = ''; workspaces = @() }
    if (-not $Info.runs) { return $a }
    $folder = Get-Folder
    $work = if ($folder.reason -eq '') { $folder.path } else { $KitRoot }

    $w = Invoke-Cli $Info.path 'whoami --json' $work
    if ($w.rc -eq 0) {
        try {
            $j = ConvertFrom-Json -InputObject $w.out
            $a.login = 'in'
            $a.who = if ($j.name) { [string]$j.name } else { [string]$j.email }
            $a.workspaces = @($j.workspaces | Where-Object { $_.id } | ForEach-Object { @{ id = [string]$_.id; name = [string]$_.name } })
        } catch {}
    } elseif ($null -ne $w.rc -and $w.err -match '(?i)unauthorized|not authenticated|not logged in|please login|railway login') {
        $a.login = 'out'
    }
    if ($a.login -ne 'in' -or $folder.reason -ne '') { return $a }

    $s = Invoke-Cli $Info.path 'status --json' $work
    if ($s.rc -eq 0) {
        $a.link = 'linked'
        try { $a.project = [string](ConvertFrom-Json -InputObject $s.out).name } catch {}
    } elseif ($null -ne $s.rc -and $s.err -match '(?i)no linked project') {
        $a.link = 'none'
    }
    return $a
}

# Returns '' when started, otherwise a short error code for the page.
function Start-Run([string]$Act, $Body) {
    if (Child-Running) { return 'busy' }
    if ($ConfirmActs -contains $Act -and $Body.confirm -ne $true) { return 'confirm' }
    $env:Path = Get-KitPath
    $folder = Get-Folder
    if ($FolderActs -contains $Act -and $folder.reason -ne '') { return 'folder' }

    $vars = @{}
    $enc = $utf8
    if ($KitActs -contains $Act) {
        $enc = $cp949
        if ($Act -eq 'update') {
            $vars.RW_CLI = Join-Path $Lib 'rw-cli.ps1'
            $inner = 'powershell -NoProfile -ExecutionPolicy Bypass -File "%RW_CLI%" update'
        } else {
            $name = if ($Act -eq 'install') { 'INSTALL.bat' } else { 'UNINSTALL.bat' }
            $vars.RW_BAT = Join-Path $KitRoot $name
            $inner = '"%RW_BAT%" --gui'
        }
    } else {
        $info = Get-RailwayInfo
        if (-not $info.runs) { return 'not-installed' }
        $extra = ''
        if ($Act -eq 'deploy' -or $Act -eq 'deploy-new') {
            $account = Get-Account $info
            $want = if ($Act -eq 'deploy') { 'linked' } else { 'none' }
            if ($account.link -ne $want) { return 'link' }
            if ($Act -eq 'deploy-new') {
                $ids = @($account.workspaces | ForEach-Object { $_.id })
                $ws = [string]$Body.workspace
                if ($ws) {
                    if ($ws -notmatch '^[A-Za-z0-9-]+\z' -or $ids -notcontains $ws) { return 'workspace' }
                    $extra = ' -w ' + $ws
                } elseif ($ids.Count -gt 1) { return 'workspace' }
            }
        }
        $vars.RW_EXE = $info.path
        if ($folder.reason -eq '') { $vars.RW_APP = $folder.path.TrimEnd('\') }
        $inner = '"%RW_EXE%" ' + $CliArgs[$Act] + $extra
    }

    $script:runSeq++
    $script:childLog = Join-Path $Dir ('run-' + $script:runSeq + '.log')
    $script:childEnc = $enc
    $vars.RW_LOG = $script:childLog

    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $env:ComSpec
    $psi.Arguments = '/d /s /c "' + $inner + ' >"%RW_LOG%" 2>&1"'
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardInput = $true
    # only project commands run in the app folder: npm would read a .npmrc from wherever it starts
    $psi.WorkingDirectory = if ($FolderActs -contains $Act) { $folder.path } else { $KitRoot }
    foreach ($k in $vars.Keys) { $psi.EnvironmentVariables[$k] = [string]$vars[$k] }
    $p = [System.Diagnostics.Process]::Start($psi)
    $p.StandardInput.Close()
    $script:child = $p
    return ''
}

function Read-Log([long]$From) {
    $text = ''
    $off = $From
    $running = Child-Running
    if ($script:childLog -and (Test-Path -LiteralPath $script:childLog)) {
        $fs = New-Object IO.FileStream($script:childLog, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
        try {
            if ($From -ge 0 -and $From -lt $fs.Length) {
                [void]$fs.Seek($From, [IO.SeekOrigin]::Begin)
                $buf = New-Object byte[] ([int]($fs.Length - $From))
                $end = $fs.Read($buf, 0, $buf.Length)
                if ($running -and $end -gt 0) { $end = [Array]::LastIndexOf($buf, [byte]10, $end - 1) + 1 }
                if ($end -gt 0) { $text = $script:childEnc.GetString($buf, 0, $end); $off = $From + $end }
            }
        } finally { $fs.Close() }
    }
    $text = $text -replace "\x1b\[[0-9;?]*[ -/]*[@-~]", '' -replace "\x1b\][^\x07]*\x07", '' -replace "\x0c", ''
    $rc = $null
    if ($null -ne $script:child -and $script:child.HasExited) { $rc = $script:child.ExitCode }
    return @{ off = $off; text = $text; running = $running; rc = $rc }
}

function Send-Reply($Ctx, [string]$Body, [string]$Type, [int]$Code, [string]$Csp) {
    $b = [Text.Encoding]::UTF8.GetBytes($Body)
    $r = $Ctx.Response
    $r.StatusCode = $Code
    $r.ContentType = $Type + '; charset=utf-8'
    $r.Headers.Add('Cache-Control', 'no-store')
    $r.Headers.Add('X-Content-Type-Options', 'nosniff')
    $r.Headers.Add('Referrer-Policy', 'no-referrer')
    if ($Csp) { $r.Headers.Add('Content-Security-Policy', $Csp) }
    $r.ContentLength64 = $b.Length
    $r.OutputStream.Write($b, 0, $b.Length)
    $r.OutputStream.Close()
}

function Send-Json($Ctx, $Object, [int]$Code = 200) {
    Send-Reply $Ctx (ConvertTo-Json -InputObject $Object -Compress -Depth 6) 'application/json' $Code ''
}

function Read-Body($Request) {
    $sr = New-Object IO.StreamReader($Request.InputStream, [Text.Encoding]::UTF8)
    $t = $sr.ReadToEnd()
    if ($t) { return (ConvertFrom-Json -InputObject $t) }
    return (New-Object psobject)
}

function Handle-Api($Ctx, [string]$Path, $Request) {
    if ($Path -eq '/api/ping') { $script:lastPing = Get-Date; $script:byeAt = $null; Send-Json $Ctx @{ ok = $true }; return }
    if ($Path -eq '/api/bye') { $script:byeAt = Get-Date; Send-Json $Ctx @{ ok = $true }; return }
    if ($Path -eq '/api/info') {
        $env:Path = Get-KitPath
        $node = @(Find-OnKitPath @('node.exe'))[0]
        $nodeVersion = if ($node) { Get-ExeVersion $node } else { $null }
        Send-Json $Ctx @{ node = $nodeVersion; rw = (Get-RailwayInfo); folder = (Get-Folder); running = (Child-Running); screen = $Screen }
        return
    }
    if ($Path -eq '/api/account') {
        $env:Path = Get-KitPath
        Send-Json $Ctx (Get-Account (Get-RailwayInfo)); return
    }
    if ($Path -eq '/api/log') {
        $from = [long]0
        $q = $Request.QueryString['from']
        if ($q) { [void][long]::TryParse($q, [ref]$from) }
        Send-Json $Ctx (Read-Log $from); return
    }
    if ($Request.HttpMethod -ne 'POST') { Send-Json $Ctx @{ err = 'method' } 405; return }
    $body = Read-Body $Request

    if ($Path -eq '/api/run') {
        $act = [string]$body.act
        if ($AllActs -cnotcontains $act) { Send-Json $Ctx @{ err = 'act' } 400; return }
        $err = Start-Run $act $body
        if (-not $err) { Send-Json $Ctx @{ ok = $true } }
        elseif ($err -eq 'busy') { Send-Json $Ctx @{ err = $err } 409 }
        else { Send-Json $Ctx @{ err = $err } 400 }
        return
    }
    if ($Path -eq '/api/stop') { Stop-Tree $script:child; Send-Json $Ctx @{ ok = $true }; return }
    if ($Path -eq '/api/pick-folder') {
        $picked = Select-AppFolder (Get-AppFolder)
        if (-not $picked) { Send-Json $Ctx @{ path = $null; reason = 'cancel' }; return }
        $reason = Test-AppFolder $picked $KitRoot
        if (-not $reason -and -not (Set-AppFolder $picked)) { $reason = 'save-failed' }
        Send-Json $Ctx @{ path = $picked; reason = [string]$reason }; return
    }
    if ($Path -eq '/api/console') {
        $item = [string]$body.item
        if ($item -notmatch '^([1-9]|[12][0-9]|30|init|link)\z') { Send-Json $Ctx @{ err = 'item' } 400; return }
        $bat = Join-Path $KitRoot 'RUN.bat'
        Start-Process -FilePath $env:ComSpec -ArgumentList ('/d /c ""' + $bat + '" --menu ' + $item + '"')
        Send-Json $Ctx @{ ok = $true }; return
    }
    if ($Path -eq '/api/open') {
        $kind = [string]$body.kind
        if ($kind -eq 'url') {
            $u = [string]$body.url
            if ($u -notmatch '^https://[A-Za-z0-9._~:/?#@!$&+,;=%-]+\z') { Send-Json $Ctx @{ err = 'url' } 400; return }
            Start-Process -FilePath $u
            Send-Json $Ctx @{ ok = $true }; return
        }
        if ($kind -eq 'folder') {
            $folder = Get-Folder
            $target = if ($folder.reason -eq '') { $folder.path } else { $KitRoot }
            Start-Process -FilePath 'explorer.exe' -ArgumentList ('"' + $target + '"')
            Send-Json $Ctx @{ ok = $true }; return
        }
        if ($kind -eq 'guide') {
            # the Korean user guide file name, spelled with code points to keep this file ASCII
            $name = -join ([char[]](0xC0AC, 0xC6A9, 0xC124, 0xBA85, 0xC11C))
            $guide = Join-Path $KitRoot ($name + '.md')
            if (-not (Test-Path -LiteralPath $guide)) { $guide = Join-Path $KitRoot 'README.md' }
            Start-Process -FilePath 'notepad.exe' -ArgumentList ('"' + $guide + '"')
            Send-Json $Ctx @{ ok = $true }; return
        }
        Send-Json $Ctx @{ err = 'kind' } 400; return
    }
    Send-Json $Ctx @{ err = 'route' } 404
}

function Test-Exit {
    if (Test-Path -LiteralPath (Join-Path $Dir 'abort')) { return $true }
    if (Child-Running) { return $false }
    $now = Get-Date
    if ($script:byeAt -and (($now - $script:byeAt).TotalSeconds -gt 6)) { return $true }
    if ($script:browser -and $script:browser.HasExited -and (($now - $script:lastPing).TotalSeconds -gt 15)) { return $true }
    if (($now - $script:lastPing).TotalSeconds -gt 300) { return $true }
    return $false
}

try {
    $page = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'index.html'), [Text.Encoding]::UTF8)
    $exe = Find-KitBrowser
    if (-not $exe) { throw 'no-browser' }
    $rng = [Security.Cryptography.RandomNumberGenerator]::Create()
    $tb = New-Object byte[] 16
    $rng.GetBytes($tb)
    $token = -join ($tb | ForEach-Object { $_.ToString('x2') })
    $port = 0
    for ($i = 0; $i -lt 40 -and -not $script:listener; $i++) {
        $try = Get-Random -Minimum 20000 -Maximum 60000
        $l = New-Object System.Net.HttpListener
        $l.Prefixes.Add('http://127.0.0.1:' + $try + '/')
        try { $l.Start(); $script:listener = $l; $port = $try } catch { $l.Close() }
    }
    if (-not $script:listener) { throw 'no-port' }

    if (Test-Path -LiteralPath (Join-Path $Dir 'abort')) { throw 'aborted' }
    $argStr = '--app=http://127.0.0.1:' + $port + '/?k=' + $token + '&s=' + $Screen +
        ' --user-data-dir="' + (Join-Path $Dir 'profile') + '" --no-first-run --no-default-browser-check --window-size=1100,860'
    $script:browser = Start-Process -FilePath $exe -ArgumentList $argStr -PassThru
    $ready = $false

    while ($true) {
        $ar = $script:listener.BeginGetContext($null, $null)
        $got = $false
        while (-not $got) {
            $got = $ar.AsyncWaitHandle.WaitOne(500)
            if (-not $got -and (Test-Exit)) { break }
        }
        if (-not $got) { break }
        $ctx = $script:listener.EndGetContext($ar)
        try {
            $req = $ctx.Request
            $path = $req.Url.AbsolutePath
            $okHost = ($req.Headers['Host'] -eq ('127.0.0.1:' + $port))
            $k = $req.QueryString['k']
            if (-not $k) { $k = $req.Headers['X-Kit-Token'] }
            if (-not $okHost -or $k -cne $token) {
                Send-Json $ctx @{ err = 'auth' } 403
                continue
            }
            # The browser process starting proves nothing; the launcher may let go only once the page is here.
            if (-not $ready) {
                [IO.File]::WriteAllText((Join-Path $Dir 'ready'), ([string]$port + ' ' + $token + ' ' + $PID))
                $ready = $true
            }
            if ($path -eq '/') {
                $nonce = [Guid]::NewGuid().ToString('N')
                $html = $page.Replace('__KIT_TOKEN__', $token).Replace('__KIT_NONCE__', $nonce)
                $csp = "default-src 'none'; script-src 'nonce-" + $nonce + "'; style-src 'unsafe-inline'; img-src data:; connect-src 'self'; base-uri 'none'; form-action 'none'; frame-ancestors 'none'"
                Send-Reply $ctx $html 'text/html' 200 $csp
            } elseif ($path.StartsWith('/api/')) {
                Handle-Api $ctx $path $req
            } else {
                Send-Reply $ctx '' 'text/plain' 404 ''
            }
        } catch {
            try { Send-Json $ctx @{ err = 'server' } 500 } catch {}
        }
    }
} catch {
    try { [IO.File]::WriteAllText((Join-Path $Dir 'fail'), [string]$_.Exception.Message) } catch {}
} finally {
    try { if ($script:listener) { $script:listener.Stop(); $script:listener.Close() } } catch {}
    try { Stop-Tree $script:child } catch {}
    try { Stop-Tree $script:browser } catch {}
    # the folder is kept when the launcher still needs to read 'fail'
    if (-not (Test-Path -LiteralPath (Join-Path $Dir 'fail'))) {
        try { Start-Sleep -Milliseconds 800; Remove-Item -LiteralPath $Dir -Recurse -Force -ErrorAction SilentlyContinue } catch {}
    }
}

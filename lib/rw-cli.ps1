# 검은 창(bat)과 대시보드 창이 함께 쓰는 명령 입구.
#   update | path-add <dir> | path-remove <dir> | folder [-Pick] | forget-folder
param([string]$Verb, [string]$Arg, [switch]$Pick)

$ErrorActionPreference = 'Continue'
# 호출하는 bat이 모두 CP949라서 출력도 CP949로 고정한다.
try { [Console]::OutputEncoding = [Text.Encoding]::GetEncoding(949) } catch {}
. (Join-Path $PSScriptRoot 'rw-common.ps1')
$KitRoot = Split-Path -Parent $PSScriptRoot

function Stop-With([int]$Code, [string]$Message) {
    if ($Message) { [Console]::Error.WriteLine($Message) }
    exit $Code
}

switch ($Verb) {
    'update' {
        $r = Update-Railway
        switch ($r.result) {
            'updated'     { Write-Output ('  [OK] 업데이트했습니다: ' + $r.before + ' -> ' + $r.after); $code = 0 }
            'current'     { Write-Output ('  [OK] 이미 최신 버전입니다: ' + $r.before); $code = 0 }
            'failed'      { Write-Output ('  [실패] 업데이트하지 못했습니다. 지금 버전 ' + $r.before + ' 그대로입니다. Railway를 쓰는 창을 모두 닫고 다시 해 보세요.'); $code = 1 }
            'unverified'  { Write-Output ('  [확인 못 함] 최신인지 확인 못 함 (인터넷 또는 GitHub 연결). 지금 버전 ' + $r.before); $code = 2 }
            'unsupported' { Write-Output ('  [안내] 이 설치 방식은 키트가 업데이트하지 않습니다: ' + $r.path); $code = 3 }
            default       { Write-Output '  [WARN] 설치된 railway가 실행되지 않습니다.'; $code = 4 }
        }
        foreach ($dir in $r.others) { Write-Output ('  참고: 다른 위치에도 railway가 있습니다: ' + $dir) }
        exit $code
    }
    'path-add' {
        $r = Update-UserPath $Arg 'Add'
        if ($r -eq 'failed') { Stop-With 1 '  [WARN] PATH를 바꾸지 못했습니다.' }
        if ($r -eq 'changed') { Write-Output ('  [OK] 사용자 PATH에 추가했습니다: ' + $Arg) } else { Write-Output '  [OK] PATH에 이미 있습니다.' }
        exit 0
    }
    'path-remove' {
        $r = Update-UserPath $Arg 'Remove'
        if ($r -eq 'failed') { Stop-With 1 '  [WARN] PATH를 바꾸지 못했습니다.' }
        if ($r -eq 'changed') { Write-Output ('  [OK] 사용자 PATH에서 뺐습니다: ' + $Arg) } else { Write-Output '  [SKIP] 사용자 PATH에 없습니다.' }
        exit 0
    }
    'folder' {
        if ($Pick) {
            $picked = Select-AppFolder (Get-AppFolder)
            if (-not $picked) { Stop-With 1 'cancelled' }
            $reason = Test-AppFolder $picked $KitRoot
            if ($reason) { Stop-With 1 $reason }
            if (-not (Set-AppFolder $picked)) { Stop-With 1 'save-failed' }
        }
        $folder = Get-AppFolder
        if (-not $folder) { Stop-With 1 'missing' }
        $reason = Test-AppFolder $folder $KitRoot
        if ($reason) { Stop-With 1 $reason }
        # 검은 창은 CP949라서, 바꾸면 달라지는 이름은 비슷한 다른 폴더로 갈 수 있다. 넘기지 않는다.
        $cp949 = [Text.Encoding]::GetEncoding(949)
        if ($cp949.GetString($cp949.GetBytes($folder)) -cne $folder) { Write-Output '*unreadable'; exit 1 }
        Write-Output $folder
        exit 0
    }
    'forget-folder' {
        Remove-Item -LiteralPath (Join-Path (Get-KitDataDir) 'settings.json') -Force -ErrorAction SilentlyContinue
        exit 0
    }
    default { Stop-With 1 'usage: rw-cli.ps1 update|path-add|path-remove|folder [-Pick]|forget-folder' }
}

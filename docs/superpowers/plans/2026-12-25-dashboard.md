# 대시보드 창 구현 계획

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans (이 세션에서 직접 구현, 끝에 새 눈 검토 1회).

**Goal:** bat을 실행하면 대시보드 창이 뜨고, 전수 조사 결함 1~4를 창과 검은 창 양쪽에서 고친다.

**Architecture:** 공용 로직은 `lib\rw-common.ps1` 하나에 두고, 검은 창은 `lib\rw-cli.ps1`로, 창은 `lib\dashboard\server.ps1`로 부른다. bat 앞부분은 `lib\dashboard\launch.ps1`을 부르고 실패하면 기존 흐름을 그대로 탄다. 설치·제거 절차는 기존 bat을 `--gui`로 재사용한다.

**Tech Stack:** cmd(CP949), Windows PowerShell 5.1, HttpListener, HTML/JS(외부 라이브러리 없음). 시험: Pester 3.4(`Should Be`), Python unittest, Playwright(Python).

**Spec:** `docs/superpowers/specs/2026-12-25-dashboard-design.md`

## Global Constraints

- 작업 위치는 worktree뿐. **커밋·푸시·PR·버전 올리기 없음.**
- bat은 CP949+CRLF. Write/Edit·PowerShell `>` 금지. `python -I`로 cp949 decode → 치환 → encode → 임시 파일 → `os.replace`.
- 한글이 있는 `.ps1`은 UTF-8 BOM.
- 아무것도 새로 설치하지 않는다(필요하면 먼저 묻는다).
- **시험은 진짜 `railway`·`npm`·HKCU PATH·`%USERPROFILE%`·`%LOCALAPPDATA%`를 건드리지 않는다.** 키트를 임시 폴더로 복사하고 가짜 도구를 PATH 앞에 둔다. 복사본에서 `Get-RegistryPathText`가 빈 값을 주게 바꾸고, `RUN.bat`의 사용자 PATH 재읽기 줄을 무력화한다. 가짜 호출 기록이 비어 있으면 그 시험은 실패로 친다.
- 기존 메뉴 항목을 없애지 않는다.
- `railway up`에 `-y`를 쓰지 않는다.
- 화면 색 `#0E1A38`·`#2B59FF`, 글꼴 Segoe UI + 맑은 고딕, 폭 400px 가로 넘침 0.

## Review Focus

1. 앱 폴더 경로에 `!` `&` `( )` 공백 한글 → 정확히 그 폴더가 대상이어야 함 (Task 1·5 시험)
2. 키트 자체가 공백·한글·`&` 경로에 있음 → 창이 열려야 함 (Task 6 시험)
3. 기억해 둔 폴더가 나중에 지워짐 → "폴더 없음"으로 다시 고르게 함. 현재 폴더로 대신 배포하지 않음 (Task 1·6 시험)
4. 업데이트 중 `railway.exe`가 실행 중이라 못 바꿈 → 기존 파일 유지, "실패" (Task 3 시험)
5. 오프라인·토큰 만료 → "확인 못 함"으로 표시, 화면이 멈추지 않음(명령당 15초 제한) (Task 6 시험)

---

### Task 1: 앱 폴더 규칙과 저장

**Files:** Create `lib/rw-common.ps1`, `tests/rw-common.Tests.ps1`

**Interfaces — Produces:**
- `Get-KitDataDir` → `$env:LOCALAPPDATA\RailwayOneClickKit`
- `Get-AppFolder` → string | `$null` (저장값이 없거나 폴더가 없으면 `$null`) / `Set-AppFolder([string]$Path)` (`settings.json`의 `appFolder`, UTF-8)
- `Test-AppFolder([string]$Path, [string]$KitRoot)` → `''` | `'missing'` | `'kit'` | `'contains-kit'` | `'drive-root'` | `'home'`
- `Select-AppFolder([string]$Initial)` → string | `$null` (맨 앞에 뜨는 소유 창 + `FolderBrowserDialog`)

- [ ] 시험 작성: `Test-AppFolder`가 키트 폴더·하위 → `'kit'`, 키트의 상위 → `'contains-kit'`, `C:\` → `'drive-root'`, `$env:USERPROFILE` → `'home'`, 없는 경로 → `'missing'`, 형제 폴더 `kit-app`(이름이 키트로 시작) → `''`, `내 앱 (1) & test!` → `''`. 대소문자·끝 `\` 차이는 같은 폴더. 저장 → 읽기 왕복, 저장 후 폴더 삭제 → `$null`
- [ ] `Invoke-Pester tests\rw-common.Tests.ps1` → 실패 확인
- [ ] 구현 (`GetFullPath` + 끝 `\`를 붙여 접두어 비교)
- [ ] 다시 실행 → 통과

### Task 2: PATH를 원문 그대로 고치기

**Files:** Modify `lib/rw-common.ps1`, `tests/rw-common.Tests.ps1`

**Interfaces — Produces:** `Update-UserPath([string]$Dir, [string]$Mode /*Add|Remove*/, [string]$SubKey='Environment', [string]$BackupDir)` → `'changed'` | `'unchanged'` | `'failed'`

- [ ] 시험 작성(키 `HKCU:\Software\RailwayKitTest`, 끝나면 삭제): `%USERPROFILE%\x;C:\a` + Add `C:\b` → 원문에 `%USERPROFILE%` 그대로, 종류 `ExpandString` 유지, 백업 파일 내용 = 이전 원문. 이미 있는 항목 Add → `'unchanged'`·백업 없음. Remove는 `%변수%`로 적힌 같은 폴더도 지움. 없는 항목 Remove → `'unchanged'`. `String` 종류는 `String` 유지
- [ ] 실패 확인 → 구현 (`OpenSubKey` + `GetValue(..,'DoNotExpandEnvironmentNames')` + `GetValueKind`; 비교만 펼쳐서) → 통과
- [ ] 실제 `Environment` 키에 쓸 때만 `WM_SETTINGCHANGE`를 알림

### Task 3: 설치 상태와 정직한 업데이트

**Files:** Modify `lib/rw-common.ps1`, `tests/rw-common.Tests.ps1`

**Interfaces — Produces:**
- `Get-RegistryPathText([string]$Scope)` → string (시험이 덮어쓰는 유일한 곳)
- `Get-KitPath` → 지금 `$env:Path` 항목 먼저, 그 뒤 Machine·User에서 없는 것만 덧붙임
- `Get-RailwayInfo` → `@{found; runs; version; path; method /*npm|binary|scoop|cargo|other|none*/; others}` (`runs`=`--version` 성공, `others`=다른 폴더 목록, 같은 폴더의 npm 파일 2개는 하나)
- `Get-LatestRelease` → `@{version; url; sha256}` | `$null` (GitHub API, 자산 `railway-v<ver>-x86_64-pc-windows-msvc.tar.gz`, `digest`)
- `Update-Railway([scriptblock]$GetRelease, [scriptblock]$Download, [scriptblock]$RunPackageManager)` → `@{result /*updated|current|failed|unverified|unsupported|broken*/; before; after; path; others}`

- [ ] 시험 작성: binary에서 최신이 높고 새 파일 버전 확인 성공 → `updated`·`after`=새 버전 / 최신과 같음 → `current`·다운로드 0회 / 릴리스 조회 `$null` → `unverified`·다운로드 0회 / sha256 불일치·새 파일 실행 실패 → `failed`·기존 파일 바이트 동일 / 대상 파일이 잠김(읽기 공유만으로 열어 둠) → `failed`·기존 유지 / npm에서 명령 뒤 버전이 그대로이고 최신보다 낮음 → `failed` / `other` → `unsupported` / `--version` 실패 → `broken`
- [ ] 실패 확인 → 구현 (binary: 임시 폴더에 받아 `tar -xzf`, 확인 뒤 `railway.exe`를 `.old`로 옮기고 새 파일 이동, 실패하면 되돌림) → 통과

### Task 4: 검은 창 진입점과 설치·제거 bat

**Files:** Create `lib/rw-cli.ps1`, `tests/fakes/` (`railway.cmd`+기록용 py, `npm.cmd`), `tests/kit_copy.py`, `tests/test_bats.py`; Modify `INSTALL.bat`, `UNINSTALL.bat`

**Interfaces — Consumes:** Task 1~3. **Produces:**
- `rw-cli.ps1 update` → 결과 문장 출력, 종료 코드 `0` updated·current / `1` failed / `2` unverified / `3` unsupported / `4` broken
- `rw-cli.ps1 path-add <dir>` · `path-remove <dir>` → `0` / `1`
- `rw-cli.ps1 folder [-Pick]` → 고른 폴더 한 줄 출력(출력 인코딩 949), 없거나 거절이면 이유를 stderr로 내고 `1`
- `rw-cli.ps1 forget-folder` → `settings.json`만 삭제(백업 폴더는 남김)
- `INSTALL.bat --gui` · `UNINSTALL.bat --gui`: 묻기·`pause`·`timeout`·`cls` 없음, 성공 `0`

- [ ] `kit_copy.py`: Global Constraints의 격리를 만드는 `make_copy(tmp) -> (kit_dir, env, log_path)`
- [ ] 시험 작성: `INSTALL.bat --gui`(가짜 railway 있음) → `railway upgrade` 호출 **없음**, 가짜가 최신이면 출력에 "이미 최신" / 업데이트 `failed` → `npm install` 재설치 호출 없음 / `broken` → 재설치 경로 진입 / `UNINSTALL.bat --gui` → 입력 대기 없이 끝, `forget-folder` 수행
- [ ] 실패 확인
- [ ] bat 패치: STEP1의 `railway upgrade` 블록(INSTALL 113-160)을 `rw-cli update` 종료 코드 분기로 교체(`4`만 `:NO_EXISTING`), STEP4·PHASE5는 `rw-cli path-add/remove`(쓰이지 않게 된 `:WRITE_PATH*_PS1` 제거), `lib\rw-cli.ps1`이 없으면 PATH를 건드리지 않고 수동 안내
- [ ] 통과 확인, 라벨 누락·CP949/CRLF 검사

### Task 5: 검은 창 메뉴 수정 (폴더·도메인·업데이트)

**Files:** Modify `RUN.bat`, `lib/start.ps1`, `tests/test_bats.py`

**Interfaces — Produces:** `RUN.bat --menu <1..30|init|link>` (창을 열지 않고 그 항목 실행 뒤 메뉴에 머묾. `init`=7, `link`=8)

- [ ] 시험 작성: 폴더 필요 항목(7-9, 11-27, 30)은 저장된 폴더에서 실행(가짜 기록의 cwd), `!&()` 한글 폴더 포함 / 13번 확인 → `up . --path-as-root` / 저장 폴더 없음·거절 → `up` 호출 0 / 26번에서 `YES` 안 함 → `domain list`만, `YES` → `domain` 1회 / 6번 → `railway upgrade` 직접 호출 없음 / `start.ps1` 원본 메뉴 키 목록이 전부 남아 있음
- [ ] 실패 확인
- [ ] `RUN.bat`: `:NEED_FOLDER`(지연 확장을 끄고 경로 읽기), 6·13·26번 교체, `--menu` 분기
- [ ] `start.ps1`: `rw-common.ps1` 불러오기, 자주 쓰는 작업을 앱 폴더에서 실행, `[9] 내 앱 폴더 바꾸기` 추가, 배포 `--path-as-root`, 다른 bat 호출에 `--classic`
- [ ] 통과 확인

### Task 6: 서버·창 열기·bat 연결

**Files:** Create `lib/dashboard/server.ps1`, `lib/dashboard/launch.ps1`, `tests/fakes/edge.py`, `tests/test_server.py`; Modify `시작하기.bat`, `INSTALL.bat`, `RUN.bat`, `UNINSTALL.bat`

**Interfaces — Consumes:** Task 1~5. **Produces:**
- `launch.ps1 -Screen home|install|features|uninstall` → 창이 열리면 `0`, 30초 초과·브라우저 없음·파일 없음이면 `1`. 주소 `/?k=<토큰>&s=<화면>`
- `GET /api/info` → `{node, rw:<Get-RailwayInfo>, folder:{path,reason}, running, screen}`
- `GET /api/account` → `{login:'in'|'out'|'unknown', who, link:'linked'|'none'|'unknown', project}` (`whoami --json`, `status --json`, 각 15초 제한)
- `POST /api/run {act, confirm}` → `install|update|uninstall|login|deploy|redeploy|logs|build-logs|domain-list|domain-create`; `200` | `400`(확인·폴더 조건 미달, `{err}`) | `409`(작업 중)
- `GET /api/log?from=` → `{off,text,running,rc}` (ANSI 제거, UTF-8/CP949는 act별)
- `POST /api/pick-folder` → `{path,reason}` / `/api/stop` / `/api/console {item}` / `/api/open {kind:'url'|'folder'|'guide', url}` / `/api/bye` · `GET /api/ping`

act → 실제 명령 (cwd=앱 폴더):
`deploy` `railway up "<폴더>" --path-as-root --ci` · `redeploy` `railway redeploy -y` · `logs` `railway logs -n 200` · `build-logs` `railway logs --build -n 200` · `domain-list` `railway domain list --json` · `domain-create` `railway domain --json` · `login` `railway login` · `install`/`uninstall` 해당 bat `--gui` · `update` `rw-cli update`
`confirm:true` 필수: `uninstall deploy redeploy domain-create`. 폴더 `reason=''` 필수: `deploy redeploy logs build-logs domain-*`. `deploy`는 `link='linked'`도 필수.

- [ ] 시험 작성: 토큰 없음·다른 Host → 403 / 알 수 없는 act → 400 / 확인 없이 deploy·domain-create → 400이고 가짜 호출 0 / deploy 인수·cwd 일치, `-y` 없음 / 저장 폴더 삭제 뒤 deploy → 400 / whoami가 20초 멈추는 가짜 → `unknown` / 요청에 실은 `folder` 값은 무시됨 / 창 종료(`bye`) 뒤 서버 종료·임시 폴더 삭제 / 키트를 `키트 & 복사 (1)` 경로에 복사해도 열림 / 브라우저 없음 → `launch.ps1` 종료 코드 1
- [ ] 실패 확인
- [ ] 구현: 참고 키트 `tools/dashboard/dash_server.ps1`의 토큰·Host·CSP nonce·bye/ping·종료 조건을 옮겨 오고 위 API로 바꿈. 자기가 띄운 프로세스만 종료
- [ ] 각 bat 맨 앞(PATH를 바꾸기 전)에 분기: `--classic`·`--gui`·`--menu`가 아니면 `launch.ps1 -Screen …`, `0`이면 `exit /b 0`. 화면: 시작하기=home, INSTALL=install, RUN=features, UNINSTALL=uninstall
- [ ] 통과 확인

### Task 7: 화면

**Files:** Create `lib/dashboard/index.html`, `tests/test_ui.py`

**Interfaces — Consumes:** Task 6의 API와 `__KIT_TOKEN__`·`__KIT_NONCE__` 자리표시.

화면 9개(설계서 4.2). 고정 문구: 도메인 확인 "누구나 접속할 수 있는 주소가 생깁니다", `contains-kit`·`kit` 안내 "키트 폴더를 앱 폴더 밖으로 옮겨 주세요", 업데이트 결과 "업데이트됨"·"이미 최신"·"실패"·"최신인지 확인 못 함". 설치·제거 결과는 종료 코드가 아니라 다시 읽은 `/api/info`로 판정. 명령 출력은 `textContent`만.

- [ ] 시험 작성(가짜 서버 응답으로): 상태 4칸과 "지금 할 일" 버튼이 상태별로 바뀜 / `unknown`이면 "확인 못 함" / 배포 확인 화면에 폴더 경로·프로젝트 이름 / 확인 전 `domain-create` 요청 없음 / 설치 종료 코드 0인데 `found=false` → 실패 표시 / 출력에 `<img onerror>`가 글자로 보임 / `?s=uninstall` → 제거 화면 / 폭 400·760·1200 가로 넘침 0, 콘솔 오류 0
- [ ] 실패 확인 → 구현(참고 키트 `dashboard.html`의 색·글꼴·카드·버튼 스타일) → 통과
- [ ] 폭 400·1200 화면을 캡처해 눈으로 확인

### Task 8: 문서와 전체 확인

**Files:** Modify `README.md`, `README.en.md`, `사용설명서.md`, `GUIDE.en.md`

- [ ] 문서: 창 실행 방식·`--classic`·앱 폴더 고르기·키트와 앱은 따로·예전 폴더 연결은 다시·도메인 확인. 사실과 다른 기존 문장(파란 배경, `.railway` 연결정보 유지) 수정
- [ ] PDF를 새 설치 없이 만들 수 있는지 확인. 안 되면 보고
- [ ] 전체 시험 실행, `.ps1` 구문 검사, bat 인코딩·라벨 검사, 비밀값·개인 경로 검색
- [ ] 진짜 PATH·`~/.railway`·`%LOCALAPPDATA%\RailwayOneClickKit`이 시험 전후 같은지 확인
- [ ] 실제 bat로 창을 한 번 열어 홈 화면 확인(로그인·배포·제거 버튼은 누르지 않음)
- [ ] 새 눈 검토 1회(브랜치 전체) → 지적 반영
- [ ] 사용자 직접 확인 목록 전달: 실제 로그인, 실제 배포 1회, 새 PC 첫 실행

---

## 추가 요청에 따른 변경 (2026-12-25, 구현 중) — spec "추가 요청" 절 참조

- Task 4: 콘솔 INSTALL 성공 끝 `pause` → `timeout /t 10`(실패는 `pause` 유지). UNINSTALL `DELETE` 입력 → `choice /c YN /n`, `errorlevel 2` 이상이면 취소. 시험: `y`면 진행, `n`·입력 없음이면 취소.
- Task 5: RUN.bat `YES` 입력 3곳 → 배포·내리기는 `choice` Y/N, 다시 배포는 확인 없음. 26번 공개 주소 만들기는 Y/N. start.ps1 `YES` 2곳 → 배포 Y/N, 다시 배포 확인 없음.
- Task 6: `POST /api/run`에 act `deploy-new`(연결 상태 `none`일 때만, `up "<folder>" --path-as-root --new -y --ci [-w <id>]`, `-w`는 whoami의 작업공간 id만 허용). `/api/account`에 `workspaces:[{id,name}]`. `confirm:true`를 요구하는 act에 `deploy-new` 추가. Global Constraint "`railway up`에 `-y`를 쓰지 않는다"의 예외는 `deploy-new` 하나뿐(`--new`와 함께, 새 프로젝트를 만든다고 적힌 버튼에서만).
- Task 7: 자동 설치·업데이트 확인·설치 뒤 로그인, 홈의 "다음 할 일" 버튼 하나, 확인 대화상자는 제거에만.

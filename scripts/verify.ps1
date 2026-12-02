# verify.ps1 —— D9 回归入口：一条命令跑完 pts-pstack 的全部机械校验
#
#   powershell -NoProfile -ExecutionPolicy Bypass -File scripts\verify.ps1
#
# 退出码：0 = 全部 PASS（SKIP 不算失败）；1 = 至少一项 FAIL。
# 每一项独立打印 [PASS]/[FAIL]/[SKIP] + 项目名 + 关键读数；任何一项检查自己出错也记 FAIL（fail-closed）。
# 本文件必须 UTF-8 带 BOM：无 BOM 时 Windows PowerShell 5.1 按 ANSI 读，中文全成乱码（M4 的坑）。
# 兼容 Windows PowerShell 5.1，无第三方依赖。

$ErrorActionPreference = 'Stop'

function Get-Root {
    $here = $PSScriptRoot
    if ([string]::IsNullOrEmpty($here)) { $here = (Get-Location).Path }
    return (Resolve-Path -LiteralPath (Join-Path $here '..')).Path
}

try { $root = Get-Root }
catch {
    Write-Output ('[FAIL] 仓库根定位 — ' + $_.Exception.Message)
    Write-Output ''
    Write-Output 'SUMMARY: 0 passed, 1 failed, 0 skipped'
    exit 1
}

$script:passed = 0
$script:failed = 0
$script:skipped = 0
$script:failedRows = New-Object System.Collections.ArrayList

$PLAYBOOKS = @('bug-fix', 'investigation', 'feature', 'perf-issue')
$HEADINGS = @('第一交付物', '步骤', '出口条件重点', '常见误判', '与其他型的分界')
$BANNED = 'cursor|subagent_type|opus|fable|gemini|Task Task run_in_background'
$PLAYBOOK_MAX = 3072
$SKILL_MAX = 6144
$PLAYBOOK_ALLOWED_EXTRA = @('.gitkeep')
$SKILL_WORDS = @('A 类', 'B 类', 'C 类', 'intent', 'Dropped')
$HOME_DIR = $env:USERPROFILE
if ([string]::IsNullOrEmpty($HOME_DIR)) { $HOME_DIR = [Environment]::GetFolderPath('UserProfile') }
if ([string]::IsNullOrEmpty($HOME_DIR)) { $DEPLOY_DIR = $null }
else { $DEPLOY_DIR = Join-Path $HOME_DIR '.dsh\skills\pts-pstack' }

function Report {
    param([string]$Status, [string]$Name, [string]$Detail)
    switch ($Status) {
        'PASS' { $script:passed++ }
        'FAIL' { $script:failed++; [void]$script:failedRows.Add($Name) }
        'SKIP' { $script:skipped++ }
        default { throw ('Report 收到未知状态: ' + $Status) }
    }
    Write-Output ('[' + $Status + '] ' + $Name + ' — ' + $Detail)
}

# 跑一条外部命令并留住退出码。跑不起来（找不到可执行文件）不抛给调用方，改为 Started=$false。
function Invoke-Native {
    param([string]$Exe, [string[]]$ArgList, [string]$WorkDir)
    $prev = $ErrorActionPreference
    $code = -1
    $out = @()
    $err = ''
    $started = $false
    try {
        $ErrorActionPreference = 'Continue'
        Push-Location -LiteralPath $WorkDir
        try {
            $out = @(& $Exe @ArgList 2>&1 | ForEach-Object { $_.ToString() })
            if ($null -ne $LASTEXITCODE) { $code = [int]$LASTEXITCODE }
            $started = $true
        }
        finally { Pop-Location }
    }
    catch {
        $err = $_.Exception.Message
    }
    finally { $ErrorActionPreference = $prev }
    return [pscustomobject]@{ Started = $started; ExitCode = $code; Output = $out; Error = $err }
}

function Get-Tail {
    param([object[]]$Lines, [int]$Count)
    $clean = @($Lines | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
    if ($clean.Count -eq 0) { return '(无输出)' }
    $start = $clean.Count - $Count
    if ($start -lt 0) { $start = 0 }
    return ($clean[$start..($clean.Count - 1)] -join ' / ')
}

# 失败时优先摘出报错行，摘不到再退回最后几行——只报尾部容易只剩空行和插入符。
function Get-KeyLines {
    param([object[]]$Lines, [int]$Max)
    $key = @($Lines | Where-Object { $_ -match '(?i)fail|error|not recognized|missing|cannot' })
    if ($key.Count -gt 0) { return (Get-Tail $key $Max) }
    return (Get-Tail $Lines $Max)
}

# 1) 四篇 playbook：存在 + 五个二级标题 + 字节数 + 违禁词
function Check-Playbooks {
    $dir = Join-Path $root 'playbooks'
    foreach ($name in $PLAYBOOKS) {
        $row = 'playbook ' + $name + '.md'
        try {
            $path = Join-Path $dir ($name + '.md')
            if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
                Report 'FAIL' $row ('文件不存在: ' + $path)
                continue
            }
            $bytes = (Get-Item -LiteralPath $path).Length
            $text = [System.IO.File]::ReadAllText($path, [System.Text.Encoding]::UTF8)
            $missing = @()
            foreach ($h in $HEADINGS) {
                if ($text -notmatch ('(?m)^##\s*' + [regex]::Escape($h))) { $missing += $h }
            }
            $hits = [regex]::Matches($text, $BANNED, 'IgnoreCase').Count
            $bad = @()
            if ($missing.Count -gt 0) { $bad += ('缺二级标题: ' + ($missing -join ' / ')) }
            if ($bytes -gt $PLAYBOOK_MAX) { $bad += ('字节 ' + $bytes + ' > 上限 ' + $PLAYBOOK_MAX) }
            if ($hits -gt 0) { $bad += ('违禁词命中 ' + $hits + ' 处') }
            if ($bad.Count -gt 0) {
                Report 'FAIL' $row ($bad -join '；')
            }
            else {
                Report 'PASS' $row ($bytes.ToString() + ' B <= ' + $PLAYBOOK_MAX + ' / 五节齐全 / 违禁词 0')
            }
        }
        catch {
            Report 'FAIL' $row ('检查本身出错: ' + $_.Exception.Message)
        }
    }
}

# 1b) playbooks/ 下不许有清单外的东西（垃圾文件不能被静默忽略）
function Check-PlaybookDir {
    $row = 'playbooks 目录清单'
    try {
        $dir = Join-Path $root 'playbooks'
        if (-not (Test-Path -LiteralPath $dir -PathType Container)) {
            Report 'FAIL' $row ('目录不存在: ' + $dir)
            return
        }
        $allowed = @($PLAYBOOKS | ForEach-Object { $_ + '.md' }) + $PLAYBOOK_ALLOWED_EXTRA
        $unexpected = @()
        foreach ($entry in @(Get-ChildItem -LiteralPath $dir -Force)) {
            if ($entry.PSIsContainer) { $unexpected += ($entry.Name + '/ (目录)') }
            elseif ($allowed -notcontains $entry.Name) { $unexpected += ($entry.Name + ' (' + $entry.Length + ' B)') }
        }
        if ($unexpected.Count -gt 0) {
            Report 'FAIL' $row ('发现 ' + $unexpected.Count + ' 个非预期条目: ' + ($unexpected -join ', ') + '；允许清单 = 四篇 .md + .gitkeep')
        }
        else {
            Report 'PASS' $row ('仅 4 篇 .md + .gitkeep，无多余条目')
        }
    }
    catch {
        Report 'FAIL' $row ('检查本身出错: ' + $_.Exception.Message)
    }
}

# 2) list-principles：普通模式与 --check 都必须 exit 0
function Check-ListPrinciples {
    $row = 'list-principles.mjs'
    try {
        $cmd = @(Get-Command node -CommandType Application -ErrorAction SilentlyContinue)
        if ($cmd.Count -eq 0) { Report 'FAIL' $row '找不到 node（Get-Command node 返回空）'; return }
        $node = $cmd[0].Source
        $mjs = Join-Path $root 'scripts\list-principles.mjs'
        if (-not (Test-Path -LiteralPath $mjs -PathType Leaf)) {
            Report 'FAIL' $row ('脚本不存在: ' + $mjs)
            return
        }
        $a = Invoke-Native -Exe $node -ArgList @('scripts\list-principles.mjs') -WorkDir $root
        $b = Invoke-Native -Exe $node -ArgList @('scripts\list-principles.mjs', '--check') -WorkDir $root
        $detail = 'list exit ' + $a.ExitCode + ' / --check exit ' + $b.ExitCode
        $ok = $a.Started -and $b.Started -and ($a.ExitCode -eq 0) -and ($b.ExitCode -eq 0)
        if ($ok) {
            Report 'PASS' $row ($detail + '；--check 末行: ' + (Get-Tail $b.Output 1))
        }
        else {
            $why = @()
            if (-not $a.Started) { $why += ('list 跑不起来: ' + $a.Error) }
            if (-not $b.Started) { $why += ('--check 跑不起来: ' + $b.Error) }
            if ($a.Started -and $a.ExitCode -ne 0) { $why += ('list: ' + (Get-KeyLines $a.Output 2)) }
            if ($b.Started -and $b.ExitCode -ne 0) { $why += ('--check: ' + (Get-KeyLines $b.Output 2)) }
            Report 'FAIL' $row ($detail + '；' + ($why -join '；'))
        }
    }
    catch {
        Report 'FAIL' $row ('检查本身出错: ' + $_.Exception.Message)
    }
}

# 3) check-eol：D8 —— 不带 -ExecutionPolicy Bypass 会恒 exit 1，这里写死
function Check-Eol {
    $row = 'check-eol.ps1'
    try {
        $cmd = @(Get-Command powershell -CommandType Application -ErrorAction SilentlyContinue)
        if ($cmd.Count -eq 0) { Report 'FAIL' $row '找不到 powershell.exe（Get-Command powershell 返回空）'; return }
        $r = Invoke-Native -Exe $cmd[0].Source -ArgList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', 'scripts\check-eol.ps1') -WorkDir $root
        if (-not $r.Started) { Report 'FAIL' $row ('跑不起来: ' + $r.Error); return }
        if ($r.ExitCode -eq 0) {
            Report 'PASS' $row ('exit 0；' + (Get-Tail $r.Output 1))
        }
        else {
            Report 'FAIL' $row ('exit ' + $r.ExitCode + '；' + (Get-KeyLines $r.Output 3))
        }
    }
    catch {
        Report 'FAIL' $row ('检查本身出错: ' + $_.Exception.Message)
    }
}

# 4) SKILL.md 体积与结构
function Check-Skill {
    $row = 'SKILL.md 体积与结构'
    try {
        $path = Join-Path $root 'SKILL.md'
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
            Report 'FAIL' $row ('文件不存在: ' + $path)
            return
        }
        $bytes = (Get-Item -LiteralPath $path).Length
        $text = [System.IO.File]::ReadAllText($path, [System.Text.Encoding]::UTF8)
        $counts = @()
        $missing = @()
        foreach ($w in $SKILL_WORDS) {
            $n = [regex]::Matches($text, [regex]::Escape($w), 'IgnoreCase').Count
            $counts += ($w + '=' + $n)
            if ($n -lt 1) { $missing += $w }
        }
        $bad = @()
        if ($bytes -gt $SKILL_MAX) { $bad += ('字节 ' + $bytes + ' > 上限 ' + $SKILL_MAX) }
        if ($missing.Count -gt 0) { $bad += ('缺词: ' + ($missing -join ' / ')) }
        $detail = $bytes.ToString() + ' B / 上限 ' + $SKILL_MAX + '；' + ($counts -join ' · ')
        if ($bad.Count -gt 0) { Report 'FAIL' $row ($detail + '；' + ($bad -join '；')) }
        else { Report 'PASS' $row $detail }
    }
    catch {
        Report 'FAIL' $row ('检查本身出错: ' + $_.Exception.Message)
    }
}

# 5) 映射表只有一处真相：list-principles.mjs 里不许出现第二份原则名单
function Check-SingleSource {
    $row = '映射表单一真相'
    try {
        $mjs = Join-Path $root 'scripts\list-principles.mjs'
        $pdir = Join-Path $root 'principles'
        if (-not (Test-Path -LiteralPath $mjs -PathType Leaf)) { Report 'FAIL' $row ('脚本不存在: ' + $mjs); return }
        if (-not (Test-Path -LiteralPath $pdir -PathType Container)) { Report 'FAIL' $row ('目录不存在: ' + $pdir); return }
        $names = @(Get-ChildItem -LiteralPath $pdir -File -Filter '*.md' | ForEach-Object { $_.BaseName })
        if ($names.Count -eq 0) { Report 'FAIL' $row ('principles/ 下没有 .md，本次扫描无意义'); return }
        $text = [System.IO.File]::ReadAllText($mjs, [System.Text.Encoding]::UTF8)
        $hits = @()
        foreach ($n in $names) {
            $c = [regex]::Matches($text, [regex]::Escape($n), 'IgnoreCase').Count
            if ($c -gt 0) { $hits += ($n + ' x' + $c) }
        }
        if ($hits.Count -gt 0) {
            Report 'FAIL' $row ('脚本里硬编码了 ' + $hits.Count + ' 个原则名: ' + ($hits -join ', '))
        }
        else {
            Report 'PASS' $row ($names.Count.ToString() + ' 个原则名 x 0 命中（扫 scripts\list-principles.mjs ' + (Get-Item -LiteralPath $mjs).Length + ' B）')
        }
    }
    catch {
        Report 'FAIL' $row ('检查本身出错: ' + $_.Exception.Message)
    }
}

# 6) D12 部署一致性：仓库改完 != 实际生效。部署目录不存在记 SKIP，不算失败。
#    比对范围 = SKILL.md + scripts/ 下顶层全部 *.ps1 / *.mjs（枚举生成，不硬编码清单）。
#    两个方向都查：部署缺文件 FAIL，部署多出仓库没有的脚本也 FAIL —— 只查缺文件会放过旧的多余文件。
#    只比 scripts/ 一层；部署根平铺的 .ps1/.mjs 与 scripts/ 子目录不在本项范围内。
function Check-Deploy {
    $row = 'D12 部署一致性'
    try {
        if ([string]::IsNullOrEmpty($DEPLOY_DIR)) {
            Report 'FAIL' $row '拿不到用户主目录（USERPROFILE 与 GetFolderPath 都为空），无法定位部署目录；fail-closed 记 FAIL'
            return
        }
        if (-not (Test-Path -LiteralPath $DEPLOY_DIR -PathType Container)) {
            Report 'SKIP' '部署目录不存在(尚未部署)' ('未比对；部署目录: ' + $DEPLOY_DIR + '；本项不计入失败')
            return
        }
        # 比对清单两半都靠枚举：仓库加脚本不必回来改这里。SKILL.md 是唯一非 scripts/ 的项。
        $relRepo = @('SKILL.md')
        $relDeploy = @('SKILL.md')
        $repoScripts = Join-Path $root 'scripts'
        if (Test-Path -LiteralPath $repoScripts -PathType Container) {
            foreach ($f in @(Get-ChildItem -LiteralPath $repoScripts -File | Where-Object { $_.Extension -eq '.ps1' -or $_.Extension -eq '.mjs' } | Sort-Object Name)) {
                $relRepo += ('scripts/' + $f.Name)
            }
        }
        $depScripts = Join-Path $DEPLOY_DIR 'scripts'
        if (Test-Path -LiteralPath $depScripts -PathType Container) {
            foreach ($f in @(Get-ChildItem -LiteralPath $depScripts -File | Where-Object { $_.Extension -eq '.ps1' -or $_.Extension -eq '.mjs' } | Sort-Object Name)) {
                $relDeploy += ('scripts/' + $f.Name)
            }
        }
        # 缺文件与哈希不等都落进 $bad；部署多出来的脚本由第二个循环补，两个方向都要报。
        $bad = @()
        foreach ($rel in $relRepo) {
            $repoPath = Join-Path $root $rel.Replace('/', '\')
            $depPath = Join-Path $DEPLOY_DIR $rel.Replace('/', '\')
            # 缺文件按「路径不是叶子」判，SKILL.md 与脚本走同一条，不另开特例；
            # 不先判存在就交给 Get-FileHash，失败只会落进 catch 的「检查本身出错」，看不出缺的是哪个。
            if (-not (Test-Path -LiteralPath $depPath -PathType Leaf)) { $bad += ($rel + ' (部署缺失)'); continue }
            $h1 = (Get-FileHash -LiteralPath $repoPath -Algorithm SHA256).Hash.ToLower()
            $h2 = (Get-FileHash -LiteralPath $depPath -Algorithm SHA256).Hash.ToLower()
            if ($h1 -ne $h2) { $bad += ($rel + ' (仓库 ' + $h1.Substring(0, 16) + '... / 部署 ' + $h2.Substring(0, 16) + '...)') }
        }
        foreach ($rel in $relDeploy) {
            if ($relRepo -notcontains $rel) { $bad += ($rel + ' (部署多余，仓库没有)') }
        }
        if ($bad.Count -eq 0) {
            Report 'PASS' $row ('SKILL.md + ' + ($relRepo.Count - 1) + ' 个脚本 SHA256 一致 (' + $relRepo.Count + ' 个文件)')
        }
        else {
            Report 'FAIL' $row ($bad.Count.ToString() + ' 个文件不一致: ' + ($bad -join '; ') + '（改完必须按计划 §十二 部署）')
        }
    }
    catch {
        Report 'FAIL' $row ('检查本身出错: ' + $_.Exception.Message)
    }
}

# 7) 入口自检：本文件自己必须带 UTF-8 BOM（没有它就轮到中文乱码）
function Check-SelfEncoding {
    $row = 'verify.ps1 自身编码'
    try {
        $bytes = [System.IO.File]::ReadAllBytes($PSCommandPath)
        $hasBom = ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)
        if ($hasBom) { Report 'PASS' $row ('UTF-8 BOM 存在 / ' + $bytes.Length + ' B') }
        else { Report 'FAIL' $row ('缺 UTF-8 BOM，Windows PowerShell 5.1 会按 ANSI 读，中文乱码 / ' + $bytes.Length + ' B') }
    }
    catch {
        Report 'FAIL' $row ('检查本身出错: ' + $_.Exception.Message)
    }
}

Write-Output ('pts-pstack verify —— root: ' + $root)
Write-Output ('PowerShell ' + $PSVersionTable.PSVersion.ToString())
Write-Output ''

Check-Playbooks
Check-PlaybookDir
Check-ListPrinciples
Check-Eol
Check-Skill
Check-SingleSource
Check-Deploy
Check-SelfEncoding

Write-Output ''
Write-Output ('SUMMARY: ' + $script:passed + ' passed, ' + $script:failed + ' failed, ' + $script:skipped + ' skipped')
if ($script:failed -gt 0) {
    Write-Output ('失败项: ' + ($script:failedRows -join '; '))
    exit 1
}
exit 0

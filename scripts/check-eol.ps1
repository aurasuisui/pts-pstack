# check-eol.ps1 —— D7 复现与验证：SKILL.md 必须以 LF 落地
# 退出码 0 = 绿，1 = 红
$ErrorActionPreference = 'Stop'

$repo = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$rel  = 'SKILL.md'

# ① blob 与工作树必须等长
$blobSize = [int](git -C $repo cat-file -s "HEAD:$rel")
if ($LASTEXITCODE -ne 0) {
    Write-Output "FAIL: git cat-file 读不到 HEAD:$rel"
    exit 1
}
$workSize = (Get-Item (Join-Path $repo $rel)).Length
Write-Output "blob  HEAD:$rel = $blobSize"
Write-Output "工作树 $rel     = $workSize"
if ($workSize -ne $blobSize) {
    Write-Output "FAIL: 工作树 $workSize -ne blob $blobSize"
    exit 1
}

# ② 全新 clone 读字节数
$tmp = Join-Path $env:TEMP 'd7-eol-check'
if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue }
git clone -q $repo $tmp
if ($LASTEXITCODE -ne 0) {
    Write-Output "FAIL: git clone 失败"
    exit 1
}
$cloneSize = -1
try {
    $cloneSize = (Get-Item (Join-Path $tmp $rel)).Length
    Write-Output "clone $rel     = $cloneSize"
}
finally {
    if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue }
}

# ③ clone 必须等于 blob
if ($cloneSize -ne $blobSize) {
    Write-Output "FAIL: clone $cloneSize -ne blob $blobSize"
    exit 1
}
Write-Output "PASS: blob / 工作树 / clone 三者一致 = $blobSize"
exit 0

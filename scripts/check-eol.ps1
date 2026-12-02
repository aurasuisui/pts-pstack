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

# ② 全新检出后读字节数
# 用「临时索引 + checkout-index」代替 git clone：两条路都走 git 的 checkout 转换
# （.gitattributes 的 eol 与 core.autocrlf 都生效），但不再搬运整份仓库。实测同一
# commit 下 clone 与 checkout-index 给出同一个字节数（绿 5997 / 红 6091）。
$tmp = Join-Path $env:TEMP 'd7-eol-check'
if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue }
$out = Join-Path $tmp 'out'
New-Item -ItemType Directory -Path $out -Force | Out-Null
$freshSize = -1
try {
    $env:GIT_INDEX_FILE = (Join-Path $tmp 'index')
    git -C $repo read-tree HEAD
    if ($LASTEXITCODE -ne 0) {
        Write-Output "FAIL: git read-tree 失败"
        exit 1
    }
    git -C $repo checkout-index -a --prefix="$out\"
    if ($LASTEXITCODE -ne 0) {
        Write-Output "FAIL: git checkout-index 失败"
        exit 1
    }
    $freshSize = (Get-Item (Join-Path $out $rel)).Length
    Write-Output "checkout $rel  = $freshSize"
}
finally {
    Remove-Item Env:GIT_INDEX_FILE -ErrorAction SilentlyContinue
    if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue }
}

# ③ 全新检出必须等于 blob
if ($freshSize -ne $blobSize) {
    Write-Output "FAIL: checkout $freshSize -ne blob $blobSize"
    exit 1
}
Write-Output "PASS: blob / 工作树 / checkout 三者一致 = $blobSize"
exit 0

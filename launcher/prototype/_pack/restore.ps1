# restore.ps1 — 从 base64 分片还原 launcher/prototype/system.html
#
# 为什么分片：system.html 是 82 KB 的单文件界面，文本通道单次传输容易损耗。
# 这里存的是 gzip + base64 后的内容，按固定长度切片，还原时拼接、解压、双重校验。
#
# 用法：
#   pwsh -File restore.ps1
#   pwsh -File restore.ps1 -Out D:\somewhere\system.html
#
# 校验：gzip 与解压后原文各算一次 SHA-256，任一不符立即中止，不会写出半成品。

param(
    [string]$Out = (Join-Path $PSScriptRoot '..\system.html')
)

$ErrorActionPreference = 'Stop'

$parts = '1','2','3a','3b','3c','3d','3e','3f','4','5','6'
$sb = New-Object System.Text.StringBuilder

foreach ($p in $parts) {
    $f = Join-Path $PSScriptRoot "system.html.gz.b64.$p"
    if (-not (Test-Path -LiteralPath $f)) { throw "缺少分片: $f" }
    [void]$sb.Append((Get-Content -LiteralPath $f -Raw).Trim())
}

$b64 = $sb.ToString()
if ($b64.Length -ne 30312) { throw "拼接后长度 $($b64.Length)，应为 30312，分片可能损坏" }

$gz = [Convert]::FromBase64String($b64)
$sha = [System.Security.Cryptography.SHA256]::Create()

$gzHash = (($sha.ComputeHash($gz) | ForEach-Object { $_.ToString('x2') }) -join '')
if ($gzHash -ne '61920a6b9ca46eaceb73e18456ab7407f55a3aab58828baeff615211dbce8829') {
    throw "gzip 校验失败: $gzHash"
}

$ms = New-Object System.IO.MemoryStream
$ms.Write($gz, 0, $gz.Length)
$ms.Position = 0
$gs = New-Object System.IO.Compression.GZipStream($ms, [System.IO.Compression.CompressionMode]::Decompress)
$outMs = New-Object System.IO.MemoryStream
$gs.CopyTo($outMs)
$gs.Dispose()

$raw = $outMs.ToArray()
$rawHash = (($sha.ComputeHash($raw) | ForEach-Object { $_.ToString('x2') }) -join '')
if ($rawHash -ne '5cf26e98e2622c0e84cd1e1f7f6f8bbdff343985606161708532c9fdb899cc36') {
    throw "HTML 校验失败: $rawHash"
}

$dir = Split-Path -Parent $Out
if ($dir -and -not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
[System.IO.File]::WriteAllBytes($Out, $raw)

"OK -> $Out"
"     $($raw.Length) bytes"
"     sha256 $rawHash"

# Quiddre Mobile OS · 桌面 APK 打包脚本（不依赖 gradle）
#
# 用法：
#   1. 设好环境变量 QUIDDRE_KS_PASS（签名口令，绝不写进仓库）
#   2. pwsh -File build.ps1
#
# 需要：JDK 11+、Android SDK（build-tools 34、platforms/android-34）
# 可用环境变量覆盖：JAVA_HOME、ANDROID_HOME、QUIDDRE_KS、QUIDDRE_KS_ALIAS
$ErrorActionPreference = 'Stop'

$app = $PSScriptRoot

# --- 工具链定位 -------------------------------------------------------------
$sdk = if ($env:ANDROID_HOME) { $env:ANDROID_HOME }
       elseif ($env:ANDROID_SDK_ROOT) { $env:ANDROID_SDK_ROOT }
       else { Join-Path $env:LOCALAPPDATA 'Android\Sdk' }

$bt   = Join-Path $sdk 'build-tools\34.0.0'
$jar  = Join-Path $sdk 'platforms\android-34\android.jar'
if (-not (Test-Path $jar)) { throw "找不到 android-34 的 android.jar：$jar" }

# JAVA_HOME 可能是坏的（指向已删除的 JDK），发现不对就用 PATH 里的 javac 所在目录
$javaExe = Join-Path $env:JAVA_HOME 'bin\java.exe'
if (-not $env:JAVA_HOME -or -not (Test-Path $javaExe)) {
    $javac = (Get-Command javac -ErrorAction SilentlyContinue)
    if (-not $javac) { throw '找不到 javac，请装 JDK 11+ 或修好 JAVA_HOME' }
    $env:JAVA_HOME = Split-Path (Split-Path $javac.Source -Parent) -Parent
}

# --- 签名 -------------------------------------------------------------------
$ks    = if ($env:QUIDDRE_KS) { $env:QUIDDRE_KS } else { Join-Path $env:USERPROFILE '.quiddre\quiddre.jks' }
$alias = if ($env:QUIDDRE_KS_ALIAS) { $env:QUIDDRE_KS_ALIAS } else { 'quiddre' }
$ksPw  = $env:QUIDDRE_KS_PASS
if (-not (Test-Path $ks)) { throw "找不到签名密钥：$ks（设 QUIDDRE_KS 指向它）" }
if (-not $ksPw) { throw '请先设置环境变量 QUIDDRE_KS_PASS（签名口令不要写进仓库）' }

# --- 版本 -------------------------------------------------------------------
$verName = '0.1.0'
$verCode = 1
$outName = "QuiddreMobile-$verName.apk"

$b = Join-Path $app 'build'
if (Test-Path $b) { Remove-Item $b -Recurse -Force }
New-Item -ItemType Directory -Path $b, "$b\obj", "$b\dex" -Force | Out-Null

Write-Host "[0/7] 图标（缺失时生成）"
if (-not (Test-Path "$app\res\mipmap-xxxhdpi\ic_launcher.png")) {
    & pwsh -NoProfile -File "$app\make_icons.ps1"
    if ($LASTEXITCODE -ne 0) { throw 'make_icons failed' }
} else { Write-Host "  已存在，跳过" }

Write-Host "[1/7] 同步界面并去掉外链字体（离线也要能开）"
$proto = Join-Path $app '..\prototype\system.html'
$html = Get-Content -LiteralPath $proto -Raw
$html = $html -replace '<link rel="stylesheet" href="https://[^"]*">', ''
Set-Content -LiteralPath "$app\assets\index.html" -Value $html -NoNewline -Encoding utf8NoBOM
Write-Host "  assets/index.html = $((Get-Item "$app\assets\index.html").Length) bytes"

Write-Host "[2/7] aapt2 compile"
& "$bt\aapt2.exe" compile --dir "$app\res" -o "$b\res.zip"
if ($LASTEXITCODE -ne 0) { throw 'aapt2 compile failed' }

Write-Host "[3/7] aapt2 link"
& "$bt\aapt2.exe" link -o "$b\base.apk" -I $jar `
    --manifest "$app\AndroidManifest.xml" `
    -A "$app\assets" `
    --min-sdk-version 21 --target-sdk-version 34 `
    --version-code $verCode --version-name $verName `
    --auto-add-overlay "$b\res.zip"
if ($LASTEXITCODE -ne 0) { throw 'aapt2 link failed' }

Write-Host "[4/7] javac"
$srcs = Get-ChildItem "$app\src" -Recurse -Filter *.java | ForEach-Object { $_.FullName }
& javac --release 8 -encoding UTF-8 -classpath $jar -d "$b\obj" $srcs
if ($LASTEXITCODE -ne 0) { throw 'javac failed' }

Write-Host "[5/7] d8"
$classes = Get-ChildItem "$b\obj" -Recurse -Filter *.class | ForEach-Object { $_.FullName }
& "$bt\d8.bat" --release --min-api 21 --lib $jar --output "$b\dex" $classes
if ($LASTEXITCODE -ne 0) { throw 'd8 failed' }

Write-Host "[6/7] 塞入 classes.dex"
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = [System.IO.Compression.ZipFile]::Open("$b\base.apk", 'Update')
try {
    $existing = $zip.GetEntry('classes.dex')
    if ($existing) { $existing.Delete() }
    [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
        $zip, "$b\dex\classes.dex", 'classes.dex',
        [System.IO.Compression.CompressionLevel]::Optimal) | Out-Null
} finally { $zip.Dispose() }

Write-Host "[7/7] zipalign + sign"
& "$bt\zipalign.exe" -f -p 4 "$b\base.apk" "$b\aligned.apk"
if ($LASTEXITCODE -ne 0) { throw 'zipalign failed' }

& "$bt\apksigner.bat" sign `
    --ks $ks --ks-key-alias $alias `
    --ks-pass "pass:$ksPw" --key-pass "pass:$ksPw" `
    --v1-signing-enabled true --v2-signing-enabled true --v3-signing-enabled true `
    --out "$app\$outName" "$b\aligned.apk"
if ($LASTEXITCODE -ne 0) { throw 'apksigner failed' }

& "$bt\apksigner.bat" verify --print-certs "$app\$outName"

$f = Get-Item "$app\$outName"
Write-Host ""
Write-Host "OK  $($f.FullName)  $([math]::Round($f.Length/1KB,1)) KB"
Write-Host "SHA256 $((Get-FileHash $f.FullName -Algorithm SHA256).Hash)"

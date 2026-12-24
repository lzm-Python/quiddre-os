# 生成 Quiddre 应用图标（五档密度），只用 Windows 自带的 System.Drawing，不依赖任何设计软件。
# 图标语义：一个 Q 环 + 右下一条青色尾线；青(#18E9FF)到紫(#9243F6)的对角渐变描边。
# 仓库里不存 PNG（二进制不适合走文本推送），需要时跑一次这个脚本即可重建。
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$root = $PSScriptRoot
$map = @{ 'mdpi' = 48; 'hdpi' = 72; 'xhdpi' = 96; 'xxhdpi' = 144; 'xxxhdpi' = 192 }

foreach ($k in $map.Keys) {
    $n = $map[$k]
    $dir = Join-Path $root "res\mipmap-$k"
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }

    $bmp = New-Object System.Drawing.Bitmap($n, $n)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'

    # 底：#04050B 深空黑
    $g.Clear([System.Drawing.Color]::FromArgb(255, 4, 5, 11))

    $cx = $n / 2.0
    $cy = $n / 2.0
    $r = $n * 0.315
    $rect = New-Object System.Drawing.RectangleF(($cx - $r), ($cy - $r), ($r * 2), ($r * 2))

    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $path.AddArc($rect, 0, 360)

    $brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
        (New-Object System.Drawing.PointF(($cx - $r), ($cy - $r))),
        (New-Object System.Drawing.PointF(($cx + $r), ($cy + $r))),
        [System.Drawing.Color]::FromArgb(255, 24, 233, 255),
        [System.Drawing.Color]::FromArgb(255, 146, 67, 246))

    $ring = New-Object System.Drawing.Pen($brush, ($n * 0.072))
    $g.DrawPath($ring, $path)

    # Q 的尾线
    $tail = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 24, 233, 255), ($n * 0.095))
    $tail.StartCap = 'Round'
    $tail.EndCap = 'Round'
    $g.DrawLine($tail,
        [float]($cx + $r * 0.34), [float]($cy + $r * 0.34),
        [float]($cx + $r * 0.99), [float]($cy + $r * 0.99))

    $bmp.Save((Join-Path $dir 'ic_launcher.png'), [System.Drawing.Imaging.ImageFormat]::Png)

    $g.Dispose(); $bmp.Dispose(); $ring.Dispose(); $tail.Dispose(); $brush.Dispose(); $path.Dispose()
    Write-Host "  mipmap-$k  ${n}x${n}"
}
Write-Host 'icons done'

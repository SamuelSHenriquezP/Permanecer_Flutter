$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$project = Split-Path $PSScriptRoot -Parent
$master = [System.Drawing.Bitmap]::new(1024,1024)
$canvas = [System.Drawing.Graphics]::FromImage($master)
$canvas.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$canvas.ScaleTransform(2,2)
$canvas.Clear([System.Drawing.ColorTranslator]::FromHtml('#4E6A57'))
$cream = [System.Drawing.SolidBrush]::new([System.Drawing.ColorTranslator]::FromHtml('#F7F6F2'))
$gold = [System.Drawing.SolidBrush]::new([System.Drawing.ColorTranslator]::FromHtml('#D5B66F'))
$stem = [System.Drawing.Drawing2D.GraphicsPath]::new()
$stem.AddBezier(246,360,240,302,240,240,269,166)
$pen = [System.Drawing.Pen]::new($cream,20)
$pen.StartCap = $pen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
$canvas.DrawPath($pen,$stem)
$leaf = [System.Drawing.Drawing2D.GraphicsPath]::new()
$leaf.AddBezier(246,294,173,302,134,254,139,198)
$leaf.AddBezier(139,198,199,195,242,230,246,294)
$leaf.CloseFigure()
$canvas.FillPath($cream,$leaf)
$leaf.Reset()
$leaf.AddBezier(252,244,250,173,301,123,370,130)
$leaf.AddBezier(370,130,371,197,320,246,252,244)
$leaf.CloseFigure()
$canvas.FillPath($cream,$leaf)
$canvas.FillEllipse($gold,330,301,46,46)
$stem.Reset()
$stem.AddBezier(193,369,234,355,273,355,310,369)
$pen.Width = 17
$canvas.DrawPath($pen,$stem)
$canvas.Dispose()
function Export-Png([string]$RelativePath, [int]$Size) {
    $destination = Join-Path $project $RelativePath
    [System.IO.Directory]::CreateDirectory((Split-Path $destination -Parent)) | Out-Null
    $bitmap = [System.Drawing.Bitmap]::new($Size,$Size)
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
    $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $graphics.DrawImage($master,0,0,$Size,$Size)
    $graphics.Dispose()
    $bitmap.Save($destination,[System.Drawing.Imaging.ImageFormat]::Png)
    $bitmap.Dispose()
}
Export-Png 'assets/icon/permanecer.png' 512
Export-Png 'web/favicon.png' 32
foreach ($size in @(192,512)) {
    Export-Png "web/icons/Icon-$size.png" $size
    Export-Png "web/icons/Icon-maskable-$size.png" $size
}
foreach ($item in @(@('mdpi',48),@('hdpi',72),@('xhdpi',96),@('xxhdpi',144),@('xxxhdpi',192))) {
    Export-Png "android/app/src/main/res/mipmap-$($item[0])/ic_launcher.png" $item[1]
}
$iconBitmap = [System.Drawing.Bitmap]::new($master,256,256)
$icon = [System.Drawing.Icon]::FromHandle($iconBitmap.GetHicon())
$file = [System.IO.File]::Create((Join-Path $project 'windows/runner/resources/app_icon.ico'))
$icon.Save($file)
$file.Dispose()
$icon.Dispose()
$iconBitmap.Dispose()
$master.Dispose()
$pen.Dispose(); $cream.Dispose(); $gold.Dispose(); $stem.Dispose(); $leaf.Dispose()
Write-Host 'Iconos exportados.'

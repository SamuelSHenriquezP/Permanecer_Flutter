$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) { throw 'Instala Flutter y agrega flutter/bin al PATH.' }
$platforms = 'android,web,windows'
$tmp = Join-Path ([System.IO.Path]::GetTempPath()) ('permanecer_' + [guid]::NewGuid().ToString('N'))
try {
  flutter create --no-pub --platforms=$platforms --org com.permanecer --project-name permanecer $tmp
  if ($LASTEXITCODE -ne 0) { throw 'flutter create fallo.' }
  foreach ($item in @('android','web','windows','.metadata','.gitignore')) {
    if (-not (Test-Path $item)) { Copy-Item (Join-Path $tmp $item) -Destination . -Recurse }
  }
  $manifest = 'android/app/src/main/AndroidManifest.xml'
  if (Test-Path $manifest) {
    $xml = Get-Content $manifest -Raw
    $xml = $xml -replace 'android:label="permanecer"','android:label="Permanecer"'
    if ($xml -notmatch 'android:allowBackup=') { $xml = $xml -replace '<application', '<application android:allowBackup="false"' }
    [System.IO.File]::WriteAllText((Join-Path $PSScriptRoot $manifest), $xml, [System.Text.UTF8Encoding]::new($false))
  }
  flutter pub get
  if ($LASTEXITCODE -ne 0) { throw 'flutter pub get fallo.' }
  dart format lib test
  if ($LASTEXITCODE -ne 0) { throw 'dart format fallo.' }
  Write-Host 'Proyecto preparado. Ejecuta flutter run -d chrome o flutter run.'
} finally { if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force } }

# Run in PowerShell from the project folder: powershell -ExecutionPolicy Bypass -File .\setup_mobile.ps1
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) { throw 'Install Flutter and add it to PATH first.' }
$temp = Join-Path ([System.IO.Path]::GetTempPath()) ('weather_advisor_' + [guid]::NewGuid().ToString('N'))
try {
    flutter create --no-pub --platforms=android,ios --project-name=weather_outfit_advisor --org=com.csci410 $temp
    if ($LASTEXITCODE -ne 0) { throw 'Flutter create failed.' }
    foreach ($platform in @('android','ios')) {
        if (-not (Test-Path $platform)) { Copy-Item (Join-Path $temp $platform) -Destination $platform -Recurse }
    }
    $manifest = Join-Path $PSScriptRoot 'android/app/src/main/AndroidManifest.xml'
    $text = Get-Content $manifest -Raw
    if ($text -notmatch 'android.permission.INTERNET') {
        $text = $text.Replace('<application', ('<uses-permission android:name="android.permission.INTERNET" />' + "`n    <application"))
        [System.IO.File]::WriteAllText($manifest, $text)
    }
    Write-Host 'Native runners ready. Run flutter pub get, then flutter run.'
} finally { if (Test-Path $temp) { Remove-Item $temp -Recurse -Force } }

param(
  [string]$ApiUrl = "http://10.0.2.2:3000"
)

Write-Host "=== 1. Testing & Building NEXORA NestJS Backend ===" -ForegroundColor Cyan
Push-Location "$PSScriptRoot\backend"
npm run typecheck
if ($LASTEXITCODE -ne 0) { Pop-Location; exit 1 }
npm run build
if ($LASTEXITCODE -ne 0) { Pop-Location; exit 1 }
npm test
if ($LASTEXITCODE -ne 0) { Pop-Location; exit 1 }
Pop-Location

Write-Host "`n=== 2. Testing & Building NEXORA Native Android APK ($ApiUrl) ===" -ForegroundColor Cyan
$env:ANDROID_HOME = "D:\my sfotware and web develope"
$env:JAVA_HOME = "D:\my sfotware and web develope\android studio\jbr"
$env:JAVA_TOOL_OPTIONS = "-Djava.net.preferIPv4Stack=true"

Push-Location "$PSScriptRoot\nexora_erp_android"
flutter test
if ($LASTEXITCODE -ne 0) { Pop-Location; exit 1 }
flutter build apk --release --dart-define="NEXORA_API_URL=$ApiUrl"
Pop-Location

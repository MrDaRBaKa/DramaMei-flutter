$ErrorActionPreference = 'Stop'
try {
    $projectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
    Set-Location -LiteralPath $projectRoot
    $flutterCommand = Get-Command flutter -ErrorAction SilentlyContinue
    $flutterExecutable = if ($flutterCommand) { $flutterCommand.Source } else { $env:FLUTTER_EXECUTABLE }
    if (-not $flutterExecutable -or -not (Test-Path -LiteralPath $flutterExecutable)) {
        throw 'Flutter was not found. Add Flutter\bin to PATH or set FLUTTER_EXECUTABLE.'
    }
    $deviceJson = & $flutterExecutable devices --machine
    if ($LASTEXITCODE -ne 0) { throw 'Flutter could not list devices. Run flutter doctor.' }
    $devices = ($deviceJson -join "`n") | ConvertFrom-Json
    $androidDevices = @($devices | Where-Object { $_.targetPlatform -like 'android*' })
    if ($androidDevices.Count -eq 0) {
        throw 'No Android device is connected. Start Pixel_8 from Android Studio Device Manager, wait for it to boot, then run RUN_LOCAL_DEMO.bat again.'
    }
    $demoDevice = $androidDevices | Where-Object { $_.id -eq 'emulator-5554' } | Select-Object -First 1
    if (-not $demoDevice) { $demoDevice = $androidDevices[0] }
    Write-Host "Starting LOCAL_DEMO on $($demoDevice.name) ($($demoDevice.id)). Coins have no monetary value."
    & $flutterExecutable run -d $demoDevice.id --dart-define=APP_ENV=local_demo
    exit $LASTEXITCODE
} catch {
    Write-Host "LOCAL_DEMO could not start: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

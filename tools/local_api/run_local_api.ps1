param([string]$ApiBaseUrl = 'http://10.0.2.2:8001', [string]$DeviceId = 'emulator-5554')
$ErrorActionPreference = 'Stop'
try {
    $projectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
    Set-Location -LiteralPath $projectRoot
    $apiUri = [Uri]$ApiBaseUrl
    if ($apiUri.Scheme -ne 'http' -or $apiUri.Host -notin @('10.0.2.2','127.0.0.1','localhost') -or $apiUri.UserInfo -or $apiUri.Query -or $apiUri.Fragment -or $apiUri.AbsolutePath -notin @('/','/api/v1','/api/v1/')) { throw 'Use a local emulator/loopback API URL without credentials.' }
    $flutterCommand = Get-Command flutter -ErrorAction SilentlyContinue
    $flutterExecutable = if ($flutterCommand) { $flutterCommand.Source } else { $env:FLUTTER_EXECUTABLE }
    if (-not $flutterExecutable -or -not (Test-Path -LiteralPath $flutterExecutable)) { throw 'Flutter was not found. Add Flutter\bin to PATH.' }
    $deviceOutput = & $flutterExecutable devices --machine
    if ($LASTEXITCODE -ne 0) { throw 'Cannot list Flutter devices. Run flutter doctor.' }
    $devices = ($deviceOutput -join "`n") | ConvertFrom-Json
    if (-not ($devices | Where-Object { $_.id -eq $DeviceId -and $_.targetPlatform -like 'android*' })) { throw 'Start Pixel_8 and wait for Android to boot; specify -DeviceId if its port differs.' }
    $hostUrl = $apiUri.GetLeftPart([UriPartial]::Authority).Replace('10.0.2.2','127.0.0.1')
    $response = Invoke-WebRequest -UseBasicParsing -Uri "$hostUrl/api/v1/categories" -TimeoutSec 5
    if ($response.StatusCode -ne 200) { throw 'The local API is not ready. Start the separately configured Laravel service first.' }
    Write-Host "Starting LOCAL_API on $DeviceId. Advertising and purchases are disabled."
    & $flutterExecutable run --debug -d $DeviceId --dart-define=APP_ENV=local_api "--dart-define=API_BASE_URL=$ApiBaseUrl"
    exit $LASTEXITCODE
} catch { Write-Host "LOCAL_API could not start: $($_.Exception.Message)" -ForegroundColor Red; exit 1 }

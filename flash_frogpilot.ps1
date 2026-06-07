# flash_frogpilot.ps1
# Flashes FrogPilot onto a comma3x over SSH (Wi-Fi) and applies saved params.
# Prerequisites: comma_key in ~/.ssh/, device on same Wi-Fi network.

$DEVICE_IP     = "192.168.4.74"
$SSH_KEY       = "$env:USERPROFILE\.ssh\comma_key"
$SSH_BASE      = "ssh -o StrictHostKeyChecking=no -o ConnectTimeout=10 -i $SSH_KEY comma@$DEVICE_IP"
$FROGPILOT_REPO   = "https://github.com/FrogAi/FrogPilot.git"
$FROGPILOT_BRANCH = "FrogPilot"

$PARAMS = @{
    ConditionalExperimental         = "1"
    CEStopLights                    = "1"
    CEStopSigns                     = "1"
    CESlowerLead                    = "1"
    StopSignsAndRedLights           = "1"
    MTSCEnabled                     = "1"
    VTSCEnabled                     = "1"
    ExperimentalLongitudinalEnabled = "1"
    SmootherBraking                 = "1"
    AggressiveAcceleration          = "1"
    SmoothCurveHandling             = "1"
    SteerRatio                      = "16.0"
    NNFFEnabled                     = "1"
    NNFFLite                        = "1"
    TurnDesires                     = "1"
    RoadEdges                       = "1"
    SpeedLimitController            = "1"
    CustomPersonalities             = "1"
    RandomEvents                    = "0"
    CustomTheme                     = "0"
    CustomIcons                     = "0"
    CustomSounds                    = "0"
    CustomSignals                   = "0"
    HolidayThemes                   = "0"
}

function Invoke-SSH {
    param([string]$Command, [string]$Description = "")
    if ($Description) { Write-Host "  -> $Description" -ForegroundColor Cyan }
    $result = Invoke-Expression "$SSH_BASE `"$Command`"" 2>&1
    return $result
}

function Assert-SSH {
    param([string]$Command, [string]$Description)
    Write-Host "  -> $Description" -ForegroundColor Cyan
    $output = Invoke-Expression "$SSH_BASE `"$Command`"" 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Host "FAILED: $Description" -ForegroundColor Red
        Write-Host $output
        exit 1
    }
    return $output
}

Write-Host ""
Write-Host "=== comma3x FrogPilot Flash Script ===" -ForegroundColor Green
Write-Host "Device: $DEVICE_IP"
Write-Host "Repo  : $FROGPILOT_REPO"
Write-Host "Branch: $FROGPILOT_BRANCH"
Write-Host ""

# Step 1: Wait for SSH
Write-Host "[1/5] Waiting for comma3x over SSH..." -ForegroundColor Yellow
$timeout = 60; $elapsed = 0
while ($true) {
    $result = Invoke-Expression "$SSH_BASE `"echo ok`"" 2>&1
    if ($result -match "ok") { Write-Host "      Device reachable." -ForegroundColor Green; break }
    if ($elapsed -ge $timeout) {
        Write-Host "ERROR: Could not reach device after ${timeout}s. Check Wi-Fi and IP." -ForegroundColor Red
        exit 1
    }
    Start-Sleep -Seconds 2; $elapsed += 2
    Write-Host "      Still waiting... ($elapsed s)" -ForegroundColor Gray
}
Write-Host ""

# Step 2: Stop openpilot services
Write-Host "[2/5] Stopping openpilot services..." -ForegroundColor Yellow
Invoke-SSH "sudo systemctl stop openpilot 2>/dev/null; sudo pkill -f 'python3 /data/openpilot' 2>/dev/null; sleep 2; echo done" "Stop openpilot"
Write-Host "      Services stopped." -ForegroundColor Green
Write-Host ""

# Step 3: Wipe and clone FrogPilot
Write-Host "[3/5] Cloning FrogPilot (this takes a few minutes)..." -ForegroundColor Yellow
Assert-SSH "rm -rf /data/openpilot && echo ok" "Remove existing openpilot directory"
Write-Host "  -> git clone $FROGPILOT_REPO -b $FROGPILOT_BRANCH /data/openpilot" -ForegroundColor Cyan
Invoke-Expression "$SSH_BASE `"git clone --depth=1 -b $FROGPILOT_BRANCH $FROGPILOT_REPO /data/openpilot 2>&1`""
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: git clone failed. Check device has internet access." -ForegroundColor Red
    exit 1
}
$cloneCheck = Invoke-Expression "$SSH_BASE `"test -f /data/openpilot/launch_openpilot.sh && echo ok`"" 2>&1
if ($cloneCheck -notmatch "ok") {
    Write-Host "ERROR: Clone appears incomplete." -ForegroundColor Red
    exit 1
}
Write-Host "      Clone complete." -ForegroundColor Green
Write-Host ""

# Step 4: Write params
Write-Host "[4/5] Writing params to /data/params/d/..." -ForegroundColor Yellow
foreach ($key in $PARAMS.Keys) {
    $val = $PARAMS[$key]
    Invoke-Expression "$SSH_BASE `"sh -c 'printf \`"%s\`" $val > /data/params/d/$key'`"" | Out-Null
    Write-Host "  Set $key = $val"
}
$check = Invoke-Expression "$SSH_BASE `"cat /data/params/d/CEStopLights`"" 2>&1
if ($check -match "1") {
    Write-Host "      Params verified (CEStopLights = 1)." -ForegroundColor Green
} else {
    Write-Host "WARNING: Param verification failed — check manually after boot." -ForegroundColor Yellow
}
Write-Host ""

# Step 5: Reboot
Write-Host "[5/5] Rebooting device..." -ForegroundColor Yellow
Invoke-Expression "$SSH_BASE `"sudo reboot`"" 2>&1
Write-Host "      Reboot command sent." -ForegroundColor Green
Write-Host ""
Write-Host "=== Done ===" -ForegroundColor Green
Write-Host "FrogPilot is rebooting. Drive ~15-20 miles at highway speed for calibration."
Write-Host "Verify params: Settings -> FrogPilot -> Longitudinal / Conditional Experimental."

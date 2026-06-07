# comma_push_params.ps1
# Pushes all config params to the comma3x over SSH.
# Run this after flashing or if params get reset by FrogPilot on first boot.

$DEVICE_IP = "192.168.4.74"
$SSH_KEY   = "$env:USERPROFILE\.ssh\comma_key"
$SSH       = "ssh -o StrictHostKeyChecking=no -i $SSH_KEY comma@$DEVICE_IP"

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

Write-Host ""
Write-Host "=== Pushing params to comma3x ===" -ForegroundColor Green

# Wait for device
Write-Host "Checking connection..." -ForegroundColor Yellow
$result = Invoke-Expression "$SSH `"echo ok`"" 2>&1
if ($result -notmatch "ok") {
    Write-Host "ERROR: Could not reach device at $DEVICE_IP. Check Wi-Fi." -ForegroundColor Red
    exit 1
}

foreach ($key in $PARAMS.Keys) {
    $val = $PARAMS[$key]
    Invoke-Expression "$SSH `"sh -c 'printf \`"%s\`" $val > /data/params/d/$key'`"" | Out-Null
    Write-Host "  Set $key = $val"
}

Write-Host ""
Write-Host "=== Done. Reboot the device for params to take effect. ===" -ForegroundColor Green

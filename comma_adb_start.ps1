# comma_adb_start.ps1
# Starts ADB on the comma3x over SSH, then connects via ADB over TCP.

$DEVICE_IP = "192.168.4.74"
$SSH_KEY   = "$env:USERPROFILE\.ssh\comma_key"

Write-Host "Starting adbd on comma3x..." -ForegroundColor Yellow
ssh -o StrictHostKeyChecking=no -i $SSH_KEY comma@$DEVICE_IP "sudo systemctl start adbd"

Write-Host "Connecting ADB over TCP..." -ForegroundColor Yellow
adb connect "${DEVICE_IP}:5555"
adb devices

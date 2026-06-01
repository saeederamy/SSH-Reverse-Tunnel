# 1. Admin Privilege Check
if (!([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "ERROR: Please run PowerShell as Administrator!" -ForegroundColor Red
    exit
}

Write-Host "--- Windows SSH Automated Setup ---" -ForegroundColor Cyan

# 2. Get the Reverse Tunnel Port from user
$reversePort = Read-Host "Enter the port you want to open for Reverse Tunneling (e.g., 8080)"
if ([string]::IsNullOrWhiteSpace($reversePort)) { $reversePort = "8080" }

# 3. Install OpenSSH Server
$capability = Get-WindowsCapability -Online | Where-Object Name -like 'OpenSSH.Server*'
if ($capability.State -ne 'Installed') {
    Write-Host "Installing OpenSSH Server..." -ForegroundColor Yellow
    Add-WindowsCapability -Online -Name $capability.Name
}

# 4. Configure sshd_config (Enable GatewayPorts)
$configPath = "$env:ProgramData\ssh\sshd_config"
if (Test-Path $configPath) {
    $content = Get-Content $configPath
    # Uncomment and set GatewayPorts to yes
    $content = $content -replace '#?GatewayPorts\s+(yes|no)', "GatewayPorts yes"
    
    # Ensure it exists if not found
    if ($content -notmatch "GatewayPorts yes") {
        $content += "`nGatewayPorts yes"
    }
    $content | Set-Content $configPath
    Write-Host "[OK] GatewayPorts set to YES in config." -ForegroundColor Green
}

# 5. Configure Firewall
Write-Host "Configuring Firewall rules..." -ForegroundColor Yellow
# Open Port 22
Remove-NetFirewallRule -Name "SSH-Server-22" -ErrorAction SilentlyContinue
New-NetFirewallRule -Name "SSH-Server-22" -DisplayName "SSH Port 22" -Enabled True -Direction Inbound -Protocol TCP -Action Allow -LocalPort 22
# Open Reverse Tunnel Port
Remove-NetFirewallRule -Name "SSH-Reverse-Port" -ErrorAction SilentlyContinue
New-NetFirewallRule -Name "SSH-Reverse-Port" -DisplayName "SSH Reverse Port $reversePort" -Enabled True -Direction Inbound -Protocol TCP -Action Allow -LocalPort $reversePort

# 6. Start/Restart Service
Restart-Service sshd
Set-Service -Name sshd -StartupType 'Automatic'

# 7. Information Display
$localIP = (Get-NetIPAddress -AddressFamily IPv4 |
    Where-Object {
        $_.InterfaceAlias -notlike '*Loopback*' -and
        $_.InterfaceAlias -notlike '*vEthernet*' -and
        $_.PrefixOrigin -ne 'WellKnown'
    } | Select-Object -First 1).IPAddress
if ([string]::IsNullOrWhiteSpace($localIP)) { $localIP = "<your-local-ip>" }
$currentUser = $env:USERNAME

Write-Host ("`n" + ("=" * 50)) -ForegroundColor Green
Write-Host "SETUP COMPLETE!" -ForegroundColor Green
Write-Host "Connection Details:" -ForegroundColor White
Write-Host "Local IP:          $localIP" -ForegroundColor Yellow
Write-Host "SSH Port:          22" -ForegroundColor Yellow
Write-Host "Reverse Port:      $reversePort" -ForegroundColor Yellow
Write-Host "Local Username:    $currentUser" -ForegroundColor Yellow
Write-Host "Password:          [Your Windows Login Password]" -ForegroundColor Yellow
Write-Host "GatewayPorts:      ENABLED" -ForegroundColor Green
Write-Host ("=" * 50)

Write-Host "`nExample Reverse Command (Run on target Linux):" -ForegroundColor Cyan
Write-Host "ssh -R ${reversePort}:localhost:80 ${currentUser}@${localIP}" -ForegroundColor White

#ps1_sysnative
# =============================================================================
# Windows Backup Manager Initialization Script
# Wanclouds VPC+ Migration Infrastructure
# =============================================================================

$ErrorActionPreference = "Continue"
$LogFile = "C:\wanclouds-init.log"

function Write-Log {
    param([string]$Message)
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    Add-Content -Path $LogFile -Value "$timestamp - $Message"
    Write-Host "$timestamp - $Message"
}

Write-Log "Starting Windows Backup Manager initialization..."

# -----------------------------------------------------------------------------
# Set Administrator Password
# -----------------------------------------------------------------------------
%{ if windows_admin_password != "" ~}
try {
    $securePass = ConvertTo-SecureString "${windows_admin_password}" -AsPlainText -Force
    Set-LocalUser -Name "Administrator" -Password $securePass
    Write-Log "Administrator password set"
} catch {
    Write-Log "WARNING: Error setting Administrator password: $_"
}
%{ endif ~}

# -----------------------------------------------------------------------------
# Initialize Data Disk
# -----------------------------------------------------------------------------
try {
    $rawDisks = Get-Disk | Where-Object { $_.PartitionStyle -eq 'RAW' }
    foreach ($disk in $rawDisks) {
        Write-Log "Found raw disk: Disk $($disk.Number), Size: $($disk.Size / 1GB) GB"
        Initialize-Disk -Number $disk.Number -PartitionStyle GPT -Confirm:$false
        $partition = New-Partition -DiskNumber $disk.Number -UseMaximumSize -AssignDriveLetter
        Format-Volume -Partition $partition -FileSystem NTFS -NewFileSystemLabel "Data" -Confirm:$false
        Write-Log "Data disk initialized as drive $($partition.DriveLetter):"
    }
} catch {
    Write-Log "WARNING: Error initializing data disk: $_"
}

# -----------------------------------------------------------------------------
# Create Directories
# -----------------------------------------------------------------------------
$dataDrive = Get-Volume | Where-Object { $_.FileSystemLabel -eq "Data" } | Select-Object -First 1
if ($dataDrive) {
    $dataRoot = "$($dataDrive.DriveLetter):"
}

@("C:\ProgramData\Wanclouds", "C:\ProgramData\Wanclouds\logs") | ForEach-Object {
    if (-not (Test-Path $_)) { New-Item -ItemType Directory -Path $_ -Force | Out-Null }
}

# -----------------------------------------------------------------------------
# Get Private IP
# -----------------------------------------------------------------------------
$privateIP = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -like "10.*" } | Select-Object -First 1).IPAddress
if (-not $privateIP) { $privateIP = "0.0.0.0" }
Write-Log "Private IP: $privateIP"

# -----------------------------------------------------------------------------
# Create Agent Environment Variables (per Wanclouds docs)
# -----------------------------------------------------------------------------
$envContent = @"
NAME=wanclouds-backup-manager-windows
USER_ID=${wanclouds_user_id}
USER_NAME=Administrator
BACKUP_MANAGER_IP=$privateIP
PASSWORD=${windows_admin_password}
IS_CLASSIC=false
"@

Set-Content -Path "C:\ProgramData\agent_env_vars.txt" -Value $envContent
Write-Log "Environment file created: C:\ProgramData\agent_env_vars.txt"

# -----------------------------------------------------------------------------
# Install OpenSSH Server
# -----------------------------------------------------------------------------
try {
    Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0
    Start-Service sshd
    Set-Service -Name sshd -StartupType Automatic
    Write-Log "OpenSSH Server installed and started"
} catch {
    Write-Log "WARNING: Error installing OpenSSH: $_"
}

# -----------------------------------------------------------------------------
# Fix SSH Key Auth for Administrator
# Windows OpenSSH ignores ~/.ssh/authorized_keys for admin accounts and
# reads from C:\ProgramData\ssh\administrators_authorized_keys instead.
# -----------------------------------------------------------------------------
try {
    $adminKeys = "C:\ProgramData\ssh\administrators_authorized_keys"
    $userKeys = "C:\Users\Administrator\.ssh\authorized_keys"
    if (Test-Path $userKeys) {
        Copy-Item $userKeys $adminKeys -Force
        icacls $adminKeys /inheritance:r /grant "SYSTEM:(F)" /grant "BUILTIN\Administrators:(F)" | Out-Null
        Restart-Service sshd -ErrorAction SilentlyContinue
        Write-Log "SSH authorized_keys copied to administrators_authorized_keys"
    }
} catch {
    Write-Log "WARNING: Error fixing SSH key auth: $_"
}

# -----------------------------------------------------------------------------
# Enable WinRM
# -----------------------------------------------------------------------------
try {
    Enable-PSRemoting -Force -SkipNetworkProfileCheck
%{ if length(source_server_ips) > 0 ~}
    $trustedHosts = "${join(",", source_server_ips)}"
    Set-Item WSMan:\localhost\Client\TrustedHosts -Value $trustedHosts -Force
    Restart-Service WinRM
    Write-Log "WinRM configured with TrustedHosts: $trustedHosts"
%{ else ~}
    Write-Log "WARNING: windows_source_server_ips is empty, so WinRM TrustedHosts was not set. Add the source server addresses before you migrate."
%{ endif ~}
} catch {
    Write-Log "WARNING: Error configuring WinRM: $_"
}

# -----------------------------------------------------------------------------
# Configure Firewall
# -----------------------------------------------------------------------------
try {
    Enable-NetFirewallRule -DisplayGroup "Remote Desktop"
    Enable-NetFirewallRule -DisplayName "Windows Remote Management (HTTP-In)"
    New-NetFirewallRule -Name "OpenSSH-Server" -DisplayName "OpenSSH Server (sshd)" -Enabled True -Direction Inbound -Protocol TCP -Action Allow -LocalPort 22 -ErrorAction SilentlyContinue
    Write-Log "Firewall rules configured"
} catch {
    Write-Log "WARNING: Error configuring firewall: $_"
}

# -----------------------------------------------------------------------------
# Download and Run Backup Manager Agent (per Wanclouds docs)
# backup-manager-windows.exe runs on the backup manager
# backup-manager-script.ps1 is for the SOURCE server, not here
# -----------------------------------------------------------------------------
Write-Log "Downloading Backup Manager agent..."

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$downloadPath = "C:\ProgramData\Wanclouds\backup-manager-windows.exe"

try {
    Invoke-WebRequest -Uri "${wanclouds_agent_download_url}/backup-manager-windows.exe" -OutFile $downloadPath -UseBasicParsing -ErrorAction Stop
    Write-Log "Downloaded from primary URL"
} catch {
    try {
        Invoke-WebRequest -Uri "https://agents.wanclouds.net/vpc-stage/backup-manager/backup-manager-windows.exe" -OutFile $downloadPath -UseBasicParsing -ErrorAction Stop
        Write-Log "Downloaded from fallback URL"
    } catch {
        Write-Log "WARNING: Could not download backup manager agent: $_"
    }
}

# -----------------------------------------------------------------------------
# Run Backup Manager Agent
# -----------------------------------------------------------------------------
if (Test-Path $downloadPath) {
    Write-Log "Running backup manager agent..."
    try {
        Start-Process -FilePath $downloadPath -NoNewWindow
        Write-Log "Backup manager agent started"
    } catch {
        Write-Log "WARNING: Error running backup manager agent: $_"
    }
}

Write-Log "Windows Backup Manager initialization complete"
Write-Log "Agent config: C:\ProgramData\agent_env_vars.txt"

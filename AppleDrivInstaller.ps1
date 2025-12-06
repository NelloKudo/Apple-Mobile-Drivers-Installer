Write-Host ""
Write-Host -ForegroundColor Green "    Apple USB and Mobile Device Ethernet drivers installer"
Write-Host ""

## Check Admin Rights
$currentUser = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = [Security.Principal.WindowsPrincipal]$currentUser
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host -ForegroundColor Yellow "    This script requires administrative privileges!"
    Write-Host -ForegroundColor Yellow "    Please run the script as an administrator if you want to install drivers."
    Pause
    Exit 1
}

$zipPath     = Join-Path $PSScriptRoot "drivers.zip"
$driverPath  = Join-Path $PSScriptRoot "drivers"
$extractPath = Join-Path $driverPath "AppleUSB"

try {
    ## Extract drivers.zip
    Write-Host -ForegroundColor Cyan "    Extracting resources..."
    Expand-Archive -Path $zipPath -DestinationPath $PSScriptRoot
       
    if (-not (Test-Path $extractPath)) {
        New-Item -ItemType Directory -Path $extractPath | Out-Null
    }

    ## Install MSI AppleMobileDeviceSupport64
    Write-Host -ForegroundColor Cyan "    Installing Apple Mobile Device Support x64..."
    Write-Host -ForegroundColor Cyan "    This step takes a while, please be patient and do not close this window..."
    
    $msiPath = Join-Path $driverPath "AppleMobileDeviceSupport64.msi"
    
    if (Test-Path $msiPath) {
        Start-Process -FilePath $msiPath -ArgumentList "/qn" -Wait
        Write-Host -ForegroundColor Green "    Done..."
    } else {
        Write-Host -ForegroundColor Red "    Warning: MSI installer not found at $msiPath"
    }

    ## Extract file .CAB (AppleUSB e AppleNet)
    Write-Host -ForegroundColor Yellow "    Extracting drivers from CAB files..."
    
    $cabUSB = Join-Path $driverPath "AppleUSB.cab"
    $cabNet = Join-Path $driverPath "AppleNet.cab"

    if (Test-Path $cabUSB) {
        expand.exe $cabUSB -F:* $extractPath | Out-Null
    }
    if (Test-Path $cabNet) {
        expand.exe $cabNet -F:* $extractPath | Out-Null
    }

    ## Install Driver .inf
    Write-Host -ForegroundColor Yellow "    Installing Apple USB and Mobile Device Ethernet drivers..."
    Write-Host -ForegroundColor Yellow "    You may encounter temporary issues with your peripherals..."
    Write-Host ""
    
    $infFiles = Get-ChildItem -Path (Join-Path $extractPath "*.inf")
    
    if ($infFiles) {
        foreach ($inf in $infFiles) {
            Write-Host "    Installing: $($inf.Name)"
            pnputil /add-driver $inf.FullName /install
            Write-Host -ForegroundColor Green "    Driver installed."
            Write-Host ""
        }
    } else {
        Write-Host -ForegroundColor Red "    No .inf files found to install."
    }

    ## CleanUp
    Write-Host "    Cleaning up temporary files..."
    if (Test-Path $extractPath) {
        Remove-Item -Path $extractPath -Recurse -Force
        Remove-Item -Path $driverPath  -Recurse -Force
    }
    
    Write-Host ""
    Write-Host -ForegroundColor Green  "    Installation complete!"
    Write-Host -ForegroundColor Yellow "    (If devices are still not working, try reconnecting your device!)"
    Write-Host -ForegroundColor Yellow "    (If devices are still not working after that, a reboot might be needed!)"

} catch {
    Write-Host -ForegroundColor Red "Installation failed. Error: $_"
}

Pause
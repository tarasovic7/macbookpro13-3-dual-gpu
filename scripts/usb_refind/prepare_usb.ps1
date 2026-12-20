[CmdletBinding()]
param(
    [switch]$ForceClean = $true,
    [string]$LogFile = ''
)

$ErrorActionPreference = 'Stop'

if ($LogFile) {
    Start-Transcript -Path $LogFile -Force | Out-Null
}

try {
    # 1. Require Administrator
    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $isAdmin) {
        throw "Tento skript musi byt spusteny v PowerShell ako Spravca (Run as Administrator)."
    }

    # 2. Strictly identify ONLY the connected SanDisk 3.2 Gen1 USB stick (never Disk 0!)
    $usbList = @(Get-Disk | Where-Object {
        $_.Number -ne 0 -and
        $_.BusType -eq 'USB' -and
        $_.FriendlyName -like '*SanDisk*' -and
        $_.UniqueId -like '*A2003ABE3BF40C15*'
    })

    if ($usbList.Count -ne 1) {
        throw "Nepodarilo sa jednoznacne najst ocakavany SanDisk USB kluc (A2003ABE3BF40C15). Akcia zrusena."
    }

    $usb = $usbList[0]
    $diskNum = $usb.Number
    Write-Host ("Najdeny USB disk {0}: {1} ({2:N2} GB, {3})" -f $diskNum, $usb.FriendlyName, ($usb.Size / 1GB), $usb.PartitionStyle) -ForegroundColor Cyan

    # 3. Ensure rEFInd binary & icons payload is available (offline read-only fallback from internal ESP S:)
    $payloadBoot = Join-Path $PSScriptRoot 'usb_payload\EFI\BOOT'
    $payloadEfi  = Join-Path $payloadBoot 'BOOTX64.EFI'
    $payloadIcons = Join-Path $payloadBoot 'icons'
    if (-not (Test-Path $payloadEfi) -or -not (Test-Path $payloadIcons)) {
        Write-Host "usb_payload chyba - pouzivam read-only zalohu rEFInd z interneho ESP (S:)..." -ForegroundColor Yellow
        $mountedS = $false
        $espLetter = 'S:'
        if (Get-PSDrive -Name 'S' -ErrorAction SilentlyContinue) {
            throw "Pismeno S: je uz obsadene; stiahni rEFInd do $payloadBoot rucne."
        }
        try {
            & mountvol $espLetter /S
            if ($LASTEXITCODE -ne 0) { throw "mountvol $espLetter /S zlyhal ($LASTEXITCODE)" }
            $mountedS = $true
            $srcEfi = Join-Path $espLetter 'EFI\refind\refind_x64.efi'
            $srcIcons = Join-Path $espLetter 'EFI\refind\icons'
            if (-not (Test-Path $srcEfi) -or -not (Test-Path $srcIcons)) {
                throw "rEFInd subory sa nenasli na $espLetter\EFI\refind\"
            }
            New-Item -ItemType Directory -Force $payloadBoot | Out-Null
            Copy-Item $srcEfi $payloadEfi -Force
            if (Test-Path $payloadIcons) { Remove-Item $payloadIcons -Recurse -Force }
            Copy-Item $srcIcons $payloadIcons -Recurse -Force
            Write-Host "Read-only kopia rEFInd do usb_payload hotova." -ForegroundColor Green
        } finally {
            if ($mountedS) {
                & mountvol $espLetter /D | Out-Null
            }
        }
    }

    # 4. Full wipe & GPT + 31 GB partition
    $part = $null
    if (-not $ForceClean) {
        $part = Get-Partition -DiskNumber $diskNum -ErrorAction SilentlyContinue |
            Where-Object { $_.Type -eq 'Basic' -and $_.Size -le 32GB } |
            Select-Object -First 1
    }

    if ($ForceClean -or $usb.PartitionStyle -ne 'GPT' -or -not $part) {
        Write-Host "Kompletne cistim USB disk $diskNum a vytvaram novu GPT + 31 GB particiu..." -ForegroundColor Yellow
        if ((Get-Disk -Number $diskNum).PartitionStyle -ne 'RAW') {
            Clear-Disk -Number $diskNum -RemoveData -RemoveOEM -Confirm:$false
            Start-Sleep -Seconds 2
        }
        if ((Get-Disk -Number $diskNum).PartitionStyle -eq 'RAW') {
            Initialize-Disk -Number $diskNum -PartitionStyle GPT
            Start-Sleep -Seconds 1
        }
        if (-not (Get-PSDrive -Name 'D' -ErrorAction SilentlyContinue)) {
            $part = New-Partition -DiskNumber $diskNum -Size 31GB -DriveLetter 'D'
        } else {
            $part = New-Partition -DiskNumber $diskNum -Size 31GB -AssignDriveLetter
        }
        Start-Sleep -Seconds 2
    }

    if (-not $part.DriveLetter) {
        if (-not (Get-PSDrive -Name 'D' -ErrorAction SilentlyContinue)) {
            $part | Set-Partition -NewDriveLetter 'D'
        } else {
            $part | Add-PartitionAccessPath -AssignDriveLetter
        }
        Start-Sleep -Seconds 1
        $part = Get-Partition -DiskNumber $diskNum -PartitionNumber $part.PartitionNumber
    }

    # 5. Format as FAT32 (REFIND_USB)
    Write-Host ("Formatujem particiu {0}: na FAT32 (REFIND_USB)..." -f $part.DriveLetter) -ForegroundColor Yellow
    $vol = Format-Volume -Partition $part -FileSystem FAT32 -NewFileSystemLabel 'REFIND_USB' -Confirm:$false
    Start-Sleep -Seconds 1

    $dl = $vol.DriveLetter
    if (-not $dl) {
        $dl = (Get-Partition -DiskNumber $diskNum -PartitionNumber $part.PartitionNumber).DriveLetter
    }
    $targetRoot = "${dl}:\"

    # 6. Copy rEFInd EFI\BOOT\ payload onto USB
    $payloadSrc = Join-Path $PSScriptRoot 'usb_payload\EFI'
    if (-not (Test-Path $payloadSrc)) {
        throw "Chyba zdrojovy priecinok $payloadSrc"
    }

    Write-Host "Kopirujem rEFInd (EFI\BOOT\) na $targetRoot ..." -ForegroundColor Cyan
    Copy-Item -Path $payloadSrc -Destination $targetRoot -Recurse -Force

    # 7. Deploy verified UEFI/ACPI payload & clean refind.conf via Deploy-USB.ps1
    $deployScript = Join-Path (Split-Path -Parent $PSScriptRoot) 'Deploy-USB.ps1'
    Write-Host "Spustam $deployScript -Profile clean -UsbDrive ${dl}: ..." -ForegroundColor Cyan
    & $deployScript -Profile clean -UsbDrive "${dl}:"

    # 8. Verify result
    Write-Host "`n=== OVERENIE USB KLUCA $targetRoot ===" -ForegroundColor Green
    Get-Disk -Number $diskNum | Select-Object Number, FriendlyName, PartitionStyle, @{N='SizeGB';E={[math]::Round($_.Size/1GB,2)}} | Format-Table -AutoSize
    Get-Volume -DriveLetter $dl | Select-Object DriveLetter, FileSystemLabel, FileSystemType, @{N='SizeGB';E={[math]::Round($_.Size/1GB,2)}} | Format-Table -AutoSize
    Get-ChildItem -Path "${dl}:\EFI\BOOT" | Select-Object Mode, Name, Length | Format-Table -AutoSize
    Get-ChildItem -Path "${dl}:\EFI\tools" | Select-Object Mode, Name, Length | Format-Table -AutoSize
    Write-Host "`nHOTOVO! USB kluc je pripraveny na restart." -ForegroundColor Green
} finally {
    if ($LogFile) {
        Stop-Transcript | Out-Null
    }
}

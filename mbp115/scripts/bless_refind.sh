#!/bin/sh
set -e

echo "=== MacBookPro11,5 rEFInd Internal ESP Bless Helper ==="
if [ ! -d "/Volumes/EFI" ]; then
  echo "Mounting internal EFI partition (disk0s1)..."
  diskutil mount disk0s1
fi

REFIND_EFI="/Volumes/EFI/EFI/refind/refind_x64.efi"
if [ ! -f "$REFIND_EFI" ]; then
  echo "ERROR: $REFIND_EFI not found!"
  echo "First run mbp115\\scripts\\Install-MBP115-InternalESP.ps1 in Admin PowerShell on Windows."
  exit 1
fi

echo "Blessing $REFIND_EFI as default Apple EFI boot loader..."
bless --mount /Volumes/EFI --setBoot --file "$REFIND_EFI" --shortform
echo ""
echo "SUCCESS! Apple EFI will now boot internal rEFInd by default:"
bless --info /Volumes/EFI

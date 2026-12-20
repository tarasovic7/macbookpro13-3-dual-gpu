/*
 * SSDT_HYBRID_HWP.asl - Milestone 2 Hybrid Mode 5 + Intel SpeedShift (CPPC v2) ACPI patch
 *                       for Apple MacBookPro13,3
 *
 * Includes everything from SSDT_HYBRID_MBP133.asl (IGPU brightness bridge to Apple GMUX
 * ABCM + S3 _PTS/_WAK keeping dGPU power rail ON) AND adds \_SB.OSCP + \_SB._OSC for
 * Platform-Wide OSPM Capabilities (UUID 0811b06e-4a27-44f9-8d60-3cbbc22e7b48) so
 * Windows 11 negotiates CPPC v2 (bits 0x20 | 0x40) with Apple's CpuSsdt (CPU0HWP/APHWP).
 *
 * In-memory DSDT patches performed by mbp133_m2_hybrid.efi (with hwp=1):
 *   - \_SB.PCI0.IGPU.DD01._BCM -> XBCM
 *   - \_PTS -> XPTS
 *   - \_WAK -> XWAK
 *   - \_SB.PCI0._INI & \PINI: "Windows 2012"/"Windows 2009" -> "Windows 2015", OSYS = 0x07DF
 *   - CpuSsdt PNVS.CFGD |= 0x00400000
 *
 * SPDX-License-Identifier: MIT
 */
DefinitionBlock ("", "SSDT", 2, "MBP133", "M2HYHWP", 0x00001000)
{
    External (_PR_.CPU0, DeviceObj)
    External (_SB_.PCI0.IGPU.DD01, DeviceObj)
    External (_SB_.PCI0.IGPU.DD01.XBCM, MethodObj)    // 1 Arg: renamed DSDT DD01._BCM
    External (_SB_.PCI0.PEG0.GFX0.ABCM, MethodObj)    // 1 Arg: native Apple GMUX brightness in PEG0GFX0
    External (_SB_.PCI0.PEG0.GFX0.SGMX, MethodObj)    // 3 Args: native Apple GMUX indexed write
    External (BRTL, FieldUnitObj)                     // 8-bit brightness value in DSDT
    External (XPTS, MethodObj)                        // 1 Arg: renamed DSDT _PTS
    External (XWAK, MethodObj)                        // 1 Arg: renamed DSDT _WAK

    Scope (\_SB)
    {
        Name (OSCP, Zero)

        Method (_OSC, 4, Serialized)  // _OSC: Platform-Wide OSPM Capabilities
        {
            CreateDWordField (Arg3, Zero, STS0)
            If ((Arg2 < 0x02))
            {
                STS0 = ((STS0 & 0xFFFFFF00) | 0x02)
                Return (Arg3)
            }

            CreateDWordField (Arg3, 0x04, CAP0)
            CreateDWordField (Arg0, Zero, IID0)
            CreateDWordField (Arg0, 0x04, IID1)
            CreateDWordField (Arg0, 0x08, IID2)
            CreateDWordField (Arg0, 0x0C, IID3)
            Name (UID0, ToUUID ("0811b06e-4a27-44f9-8d60-3cbbc22e7b48") /* Platform-Wide Capabilities */)
            CreateDWordField (UID0, Zero, EID0)
            CreateDWordField (UID0, 0x04, EID1)
            CreateDWordField (UID0, 0x08, EID2)
            CreateDWordField (UID0, 0x0C, EID3)
            If (!(((IID0 == EID0) && (IID1 == EID1)) && ((IID2 == EID2) && (IID3 == EID3))))
            {
                STS0 = ((STS0 & 0xFFFFFF00) | 0x06)
                Return (Arg3)
            }

            If ((Arg1 != One))
            {
                STS0 = ((STS0 & 0xFFFFFF00) | 0x0A)
                Return (Arg3)
            }

            OSCP = CAP0
            Return (Arg3)
        }
    }

    Scope (\_SB.PCI0.IGPU.DD01)
    {
        Method (_BCM, 1, NotSerialized)
        {
            XBCM (Arg0)
            If (CondRefOf (\_SB.PCI0.PEG0.GFX0.ABCM))
            {
                \_SB.PCI0.PEG0.GFX0.ABCM (Arg0)
            }
        }
    }

    Method (_PTS, 1, NotSerialized)
    {
        XPTS (Arg0)
    }

    Method (_WAK, 1, NotSerialized)
    {
        Local0 = XWAK (Arg0)
        If (CondRefOf (\_SB.PCI0.PEG0.GFX0.SGMX))
        {
            \_SB.PCI0.PEG0.GFX0.SGMX (0x0728, One, One)   // SWITCH_DDC -> IGD
            \_SB.PCI0.PEG0.GFX0.SGMX (0x0710, One, 0x02)  // SWITCH_DISPLAY -> IGD
            \_SB.PCI0.PEG0.GFX0.SGMX (0x0740, One, 0x03)  // SWITCH_EXTERNAL -> DIS
            Sleep (0x0A)
            // Hybrid Mode 5: NEVER touch GMUX port 0x50 (dGPU power rail stays ON)
            If (CondRefOf (\_SB.PCI0.PEG0.GFX0.ABCM))
            {
                \_SB.PCI0.PEG0.GFX0.ABCM (BRTL)
            }
        }

        Return (Local0)
    }

    Scope (\_PR.CPU0)
    {
        Name (CPC1, Package (0x11)
        {
            0x11,
            One,
            ResourceTemplate () { Register (FFixedHW, 0x08, 0x00, 0x0000000000000771, 0x04) },
            ResourceTemplate () { Register (FFixedHW, 0x08, 0x08, 0x00000000000000CE, 0x04) },
            ResourceTemplate () { Register (FFixedHW, 0x08, 0x10, 0x0000000000000771, 0x04) },
            ResourceTemplate () { Register (FFixedHW, 0x08, 0x18, 0x0000000000000771, 0x04) },
            ResourceTemplate () { Register (SystemIO, 0x08, 0x00, 0x0000000000000000, 0x01) },
            ResourceTemplate () { Register (FFixedHW, 0x08, 0x10, 0x0000000000000774, 0x04) },
            ResourceTemplate () { Register (FFixedHW, 0x08, 0x00, 0x0000000000000774, 0x04) },
            ResourceTemplate () { Register (FFixedHW, 0x08, 0x08, 0x0000000000000774, 0x04) },
            ResourceTemplate () { Register (SystemMemory, 0x00, 0x00, 0x0000000000000000, ) },
            ResourceTemplate () { Register (SystemMemory, 0x00, 0x00, 0x0000000000000000, ) },
            ResourceTemplate () { Register (SystemMemory, 0x00, 0x00, 0x0000000000000000, ) },
            ResourceTemplate () { Register (FFixedHW, 0x40, 0x00, 0x00000000000000E7, 0x04) },
            ResourceTemplate () { Register (FFixedHW, 0x40, 0x00, 0x00000000000000E8, 0x04) },
            ResourceTemplate () { Register (FFixedHW, 0x01, 0x02, 0x0000000000000777, 0x04) },
            ResourceTemplate () { Register (FFixedHW, 0x01, 0x00, 0x0000000000000770, 0x04) }
        })

        Name (CPC2, Package (0x15)
        {
            0x15,
            0x02,
            ResourceTemplate () { Register (FFixedHW, 0x08, 0x00, 0x0000000000000771, 0x04) },
            ResourceTemplate () { Register (FFixedHW, 0x08, 0x08, 0x00000000000000CE, 0x04) },
            ResourceTemplate () { Register (FFixedHW, 0x08, 0x10, 0x0000000000000771, 0x04) },
            ResourceTemplate () { Register (FFixedHW, 0x08, 0x18, 0x0000000000000771, 0x04) },
            ResourceTemplate () { Register (FFixedHW, 0x08, 0x08, 0x0000000000000771, 0x04) },
            ResourceTemplate () { Register (FFixedHW, 0x08, 0x10, 0x0000000000000774, 0x04) },
            ResourceTemplate () { Register (FFixedHW, 0x08, 0x00, 0x0000000000000774, 0x04) },
            ResourceTemplate () { Register (FFixedHW, 0x08, 0x08, 0x0000000000000774, 0x04) },
            ResourceTemplate () { Register (SystemMemory, 0x00, 0x00, 0x0000000000000000, ) },
            ResourceTemplate () { Register (SystemMemory, 0x00, 0x00, 0x0000000000000000, ) },
            ResourceTemplate () { Register (SystemMemory, 0x00, 0x00, 0x0000000000000000, ) },
            ResourceTemplate () { Register (FFixedHW, 0x40, 0x00, 0x00000000000000E7, 0x04) },
            ResourceTemplate () { Register (FFixedHW, 0x40, 0x00, 0x00000000000000E8, 0x04) },
            ResourceTemplate () { Register (FFixedHW, 0x01, 0x02, 0x0000000000000777, 0x04) },
            ResourceTemplate () { Register (FFixedHW, 0x01, 0x00, 0x0000000000000770, 0x04) },
            One,
            ResourceTemplate () { Register (FFixedHW, 0x0A, 0x20, 0x0000000000000774, 0x04) },
            ResourceTemplate () { Register (FFixedHW, 0x08, 0x18, 0x0000000000000774, 0x04) },
            ResourceTemplate () { Register (SystemMemory, 0x00, 0x00, 0x0000000000000000, ) }
        })
    }
}

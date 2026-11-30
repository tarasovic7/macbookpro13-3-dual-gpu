/*
 * Intel ACPI Component Architecture
 * AML/ASL+ Disassembler version 20260408 (32-bit version)
 * Copyright (c) 2000 - 2026 Intel Corporation
 * 
 * Disassembling to symbolic ASL+ operators
 *
 * Disassembly of ssdt6.dat
 *
 * Original Table Header:
 *     Signature        "SSDT"
 *     Length           0x00000341 (833)
 *     Revision         0x01
 *     Checksum         0x5F
 *     OEM ID           "APPLE "
 *     OEM Table ID     "PEG2SSD0"
 *     OEM Revision     0x00001000 (4096)
 *     Compiler ID      "INTL"
 *     Compiler Version 0x20140424 (538182692)
 */
DefinitionBlock ("", "SSDT", 1, "APPLE ", "PEG2SSD0", 0x00001000)
{
    /*
     * iASL Warning: There was 1 external control method found during
     * disassembly, but only 0 were resolved (1 unresolved). Additional
     * ACPI tables may be required to properly disassemble the code. This
     * resulting disassembler output file may not compile because the
     * disassembler did not know how many arguments to assign to the
     * unresolved methods. Note: SSDTs can be dynamically loaded at
     * runtime and may or may not be available via the host OS.
     *
     * To specify the tables needed to resolve external control method
     * references, the -e option can be used to specify the filenames.
     * Example iASL invocations:
     *     iasl -e ssdt1.aml ssdt2.aml ssdt3.aml -d dsdt.aml
     *     iasl -e dsdt.aml ssdt2.aml -d ssdt1.aml
     *     iasl -e ssdt*.aml -d dsdt.aml
     *
     * In addition, the -fe option can be used to specify a file containing
     * control method external declarations with the associated method
     * argument counts. Each line of the file must be of the form:
     *     External (<method pathname>, MethodObj, <argument count>)
     * Invocation:
     *     iasl -fe refs.txt -d dsdt.aml
     *
     * The following methods were unresolved and many not compile properly
     * because the disassembler had to guess at the number of arguments
     * required for each:
     */
    External (_SB_.PCI0.PEG2, DeviceObj)
    External (DBGD, UnknownObj)
    External (DTGP, MethodObj)    // Warning: Unknown method, guessing 5 arguments
    External (GD41, UnknownObj)
    External (GP41, UnknownObj)
    External (GTF0, IntObj)
    External (OSDW, IntObj)

    Scope (\_SB.PCI0.PEG2)
    {
        OperationRegion (A1E0, PCI_Config, 0x00, 0x40)
        Field (A1E0, ByteAcc, NoLock, Preserve)
        {
            Offset (0x04), 
            BMIE,   3, 
            Offset (0x19), 
            SECB,   8, 
            SBBN,   8, 
            Offset (0x1E), 
                ,   13, 
            MABT,   1
        }

        OperationRegion (A1E1, PCI_Config, 0x00, 0x011C)
        Field (A1E1, ByteAcc, NoLock, Preserve)
        {
            Offset (0x80), 
            Offset (0x81), 
            Offset (0x82), 
            Offset (0x84), 
            PSTA,   2, 
            Offset (0x88), 
            Offset (0xA0), 
            Offset (0xA1), 
            Offset (0xA2), 
            Offset (0xA4), 
            Offset (0xA8), 
            Offset (0xAA), 
                ,   5, 
            TPEN,   1, 
            Offset (0xAC), 
            SSPD,   4, 
                ,   16, 
            LACR,   1, 
            Offset (0xB0), 
                ,   4, 
            LDIS,   1, 
            LRTN,   1, 
            Offset (0xB2), 
            LSPD,   4, 
                ,   7, 
            LTRN,   1, 
                ,   1, 
            LACT,   1, 
            Offset (0xB4), 
            Offset (0xB8), 
            Offset (0xBA), 
            Offset (0xBC), 
            Offset (0xBE), 
            Offset (0xC0), 
            Offset (0xC4), 
            Offset (0xC8), 
            Offset (0xCA), 
            Offset (0xCC), 
            Offset (0xD0), 
            TSPD,   4, 
            Offset (0xD2)
        }

        Method (_PS0, 0, Serialized)  // _PS0: Power State 0
        {
            If (OSDW)
            {
                GD41 = 0x01
                PSTA = 0x00
                While ((PSTA != 0x00))
                {
                    Sleep (0x01)
                }

                Sleep (0x46)
                LDIS = 0x00
                Local0 = (Timer + 0x00989680)
                While ((Timer <= Local0))
                {
                    If (((LACT == 0x01) && (\_SB.PCI0.PEG2.SSD0.SVID != 0xFFFF)))
                    {
                        Local1 = 0x00
                        While ((LSPD != 0x02))
                        {
                            LRTN = 0x01
                            Local2 = 0x00
                            While (((LACT != 0x01) || (LTRN == 0x01)))
                            {
                                If ((Local2 > 0x01F4))
                                {
                                    Break
                                }

                                Local2++
                                Sleep (0x01)
                            }

                            If ((Local1 == 0x05))
                            {
                                Break
                            }

                            Local1++
                        }

                        Break
                    }

                    Sleep (0x0A)
                }
            }
        }

        Method (_PS3, 0, Serialized)  // _PS3: Power State 3
        {
            If (OSDW)
            {
                PSTA = 0x03
                While ((PSTA != 0x03))
                {
                    Sleep (0x01)
                }

                LDIS = 0x01
                GP41 = 0x00
                GD41 = 0x00
                Sleep (0x0384)
            }
        }

        Device (SSD0)
        {
            Name (_ADR, 0x00)  // _ADR: Address
            Method (_RMV, 0, NotSerialized)  // _RMV: Removal Status
            {
                If ((DBGD == 0x01))
                {
                    Return (0x01)
                }
                Else
                {
                    Return (0x00)
                }
            }

            OperationRegion (SSE1, PCI_Config, 0x00, 0x10)
            Field (SSE1, ByteAcc, NoLock, Preserve)
            {
                SVID,   16
            }

            Method (_DSM, 4, NotSerialized)  // _DSM: Device-Specific Method
            {
                Local0 = Package (0x04)
                    {
                        "use-msi", 
                        0x01, 
                        "sata-express-power-off", 
                        0x01
                    }
                DTGP (Arg0, Arg1, Arg2, Arg3, RefOf (Local0))
                Return (Local0)
            }
        }
    }

    Scope (\_SB.PCI0.PEG2.SSD0)
    {
        Device (PRT0)
        {
            Name (_ADR, 0xFFFF)  // _ADR: Address
            Method (_SDD, 1, NotSerialized)  // _SDD: Set Device Data
            {
                Name (GBU0, Buffer (0x07)
                {
                     0x00, 0x00, 0x00, 0x00, 0x00, 0xA0, 0x00         // .......
                })
                CreateByteField (GBU0, 0x00, GB00)
                CreateByteField (GBU0, 0x01, GB01)
                CreateByteField (GBU0, 0x02, GB02)
                CreateByteField (GBU0, 0x03, GB03)
                CreateByteField (GBU0, 0x04, GB04)
                CreateByteField (GBU0, 0x05, GB05)
                CreateByteField (GBU0, 0x06, GB06)
                If ((SizeOf (Arg0) == 0x0200))
                {
                    CreateWordField (Arg0, 0x9C, W780)
                    If ((W780 & 0x08))
                    {
                        GB00 = 0x10
                        GB01 = 0x03
                        GB06 = 0xEF
                    }
                    Else
                    {
                        GB00 = 0x90
                        GB01 = 0x03
                        GB06 = 0xEF
                    }
                }

                GTF0 = GBU0 /* \_SB_.PCI0.PEG2.SSD0.PRT0._SDD.GBU0 */
            }

            Method (_GTF, 0, NotSerialized)  // _GTF: Get Task File
            {
                Return (GTF0) /* External reference */
            }
        }
    }
}


/*
 * Intel ACPI Component Architecture
 * AML/ASL+ Disassembler version 20260408 (32-bit version)
 * Copyright (c) 2000 - 2026 Intel Corporation
 * 
 * Disassembling to symbolic ASL+ operators
 *
 * Disassembly of ssdt7.dat
 *
 * Original Table Header:
 *     Signature        "SSDT"
 *     Length           0x000019B9 (6585)
 *     Revision         0x01
 *     Checksum         0x31
 *     OEM ID           "APPLE "
 *     OEM Table ID     "PEG0GFX0"
 *     OEM Revision     0x00001000 (4096)
 *     Compiler ID      "INTL"
 *     Compiler Version 0x20140424 (538182692)
 */
DefinitionBlock ("", "SSDT", 1, "APPLE ", "PEG0GFX0", 0x00001000)
{
    /*
     * iASL Warning: There were 2 external control methods found during
     * disassembly, but only 0 were resolved (2 unresolved). Additional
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
    External (_SB_.PCI0.PEG0, DeviceObj)
    External (B0PD, UnknownObj)
    External (B1PD, UnknownObj)
    External (B2PD, UnknownObj)
    External (B3PD, UnknownObj)
    External (BRTL, IntObj)
    External (C7AE, UnknownObj)
    External (DTGP, MethodObj)    // Warning: Unknown method, guessing 5 arguments
    External (EGPS, IntObj)
    External (F004, IntObj)
    External (F006, UnknownObj)
    External (F00C, IntObj)
    External (F019, IntObj)
    External (F01A, IntObj)
    External (F01C, IntObj)
    External (F01D, IntObj)
    External (F01E, UnknownObj)
    External (F020, IntObj)
    External (F022, IntObj)
    External (F024, IntObj)
    External (F026, IntObj)
    External (F028, IntObj)
    External (F02C, IntObj)
    External (F03C, IntObj)
    External (F03D, IntObj)
    External (F03E, IntObj)
    External (F084, IntObj)
    External (F08C, IntObj)
    External (F092, IntObj)
    External (F094, IntObj)
    External (F098, IntObj)
    External (F0A2, IntObj)
    External (F0A8, IntObj)
    External (F0AA, UnknownObj)
    External (F0AC, IntObj)
    External (F0B0, IntObj)
    External (F0B2, UnknownObj)
    External (F0B4, IntObj)
    External (F0BC, IntObj)
    External (F0C0, UnknownObj)
    External (F0C8, IntObj)
    External (F0D0, IntObj)
    External (F0D2, UnknownObj)
    External (F0EC, IntObj)
    External (F0F4, IntObj)
    External (F114, IntObj)
    External (F11A, UnknownObj)
    External (F144, IntObj)
    External (F150, IntObj)
    External (F158, IntObj)
    External (F15C, IntObj)
    External (F1C4, UnknownObj)
    External (F1CC, IntObj)
    External (F1D0, UnknownObj)
    External (F1F0, UnknownObj)
    External (F1F8, IntObj)
    External (F1FC, IntObj)
    External (F200, IntObj)
    External (F204, IntObj)
    External (F208, IntObj)
    External (F214, UnknownObj)
    External (F224, IntObj)
    External (F228, IntObj)
    External (F22C, IntObj)
    External (F238, IntObj)
    External (F240, IntObj)
    External (F244, IntObj)
    External (F250, IntObj)
    External (F258, IntObj)
    External (F25C, IntObj)
    External (F260, IntObj)
    External (F508, UnknownObj)
    External (F80C, IntObj)
    External (F82C, IntObj)
    External (F84C, IntObj)
    External (F86C, IntObj)
    External (F88C, IntObj)
    External (F8AC, IntObj)
    External (F8CC, IntObj)
    External (F8EC, IntObj)
    External (F900, IntObj)
    External (F904, IntObj)
    External (F908, IntObj)
    External (F90C, IntObj)
    External (F910, IntObj)
    External (F918, IntObj)
    External (F920, IntObj)
    External (F924, IntObj)
    External (F928, IntObj)
    External (F92C, IntObj)
    External (F930, IntObj)
    External (F938, IntObj)
    External (F940, IntObj)
    External (F944, IntObj)
    External (F948, IntObj)
    External (F94C, IntObj)
    External (F950, IntObj)
    External (F958, IntObj)
    External (F960, IntObj)
    External (F964, IntObj)
    External (F968, IntObj)
    External (F96C, IntObj)
    External (F970, IntObj)
    External (F978, IntObj)
    External (F980, IntObj)
    External (F984, IntObj)
    External (F988, IntObj)
    External (F98C, IntObj)
    External (F990, IntObj)
    External (F998, IntObj)
    External (F9A0, IntObj)
    External (F9A4, IntObj)
    External (F9A8, IntObj)
    External (F9AC, IntObj)
    External (F9B0, IntObj)
    External (F9B8, IntObj)
    External (F9C0, IntObj)
    External (F9C4, IntObj)
    External (F9C8, IntObj)
    External (F9CC, IntObj)
    External (F9D0, IntObj)
    External (F9D8, IntObj)
    External (F9E0, IntObj)
    External (F9E4, IntObj)
    External (F9E8, IntObj)
    External (F9EC, IntObj)
    External (F9F0, IntObj)
    External (F9F8, IntObj)
    External (FA00, IntObj)
    External (FA04, IntObj)
    External (FA08, IntObj)
    External (FA0C, IntObj)
    External (FA10, IntObj)
    External (FA14, IntObj)
    External (FA18, IntObj)
    External (FA1C, IntObj)
    External (FA20, IntObj)
    External (FA24, IntObj)
    External (FA28, IntObj)
    External (FA2C, IntObj)
    External (FA30, IntObj)
    External (FA34, IntObj)
    External (FA38, IntObj)
    External (FA3C, IntObj)
    External (FA40, IntObj)
    External (FA44, IntObj)
    External (FA48, IntObj)
    External (FA4C, IntObj)
    External (FA50, IntObj)
    External (FA54, IntObj)
    External (FA58, IntObj)
    External (FA5C, IntObj)
    External (FA60, IntObj)
    External (FA64, IntObj)
    External (FA68, IntObj)
    External (FA6C, IntObj)
    External (FA70, IntObj)
    External (FA74, IntObj)
    External (FA78, IntObj)
    External (FA7C, IntObj)
    External (FA80, IntObj)
    External (FA84, IntObj)
    External (FA88, IntObj)
    External (FA8C, IntObj)
    External (FA90, IntObj)
    External (FA94, IntObj)
    External (FA98, IntObj)
    External (FA9C, IntObj)
    External (FAA0, IntObj)
    External (FAA4, IntObj)
    External (FAA8, IntObj)
    External (FAAC, IntObj)
    External (FAB0, IntObj)
    External (FAB4, IntObj)
    External (FAB8, IntObj)
    External (FABC, IntObj)
    External (FAC0, IntObj)
    External (FAC4, IntObj)
    External (FAC8, IntObj)
    External (FACC, IntObj)
    External (FAD0, IntObj)
    External (FAD4, IntObj)
    External (FAD8, IntObj)
    External (FADC, IntObj)
    External (FAE0, IntObj)
    External (FAE4, IntObj)
    External (FAE8, IntObj)
    External (FAEC, IntObj)
    External (FAF0, IntObj)
    External (FAF4, IntObj)
    External (FAF8, IntObj)
    External (FAFC, IntObj)
    External (FC28, IntObj)
    External (FC30, IntObj)
    External (FC38, IntObj)
    External (FCD0, IntObj)
    External (FD14, IntObj)
    External (FD34, IntObj)
    External (FD94, IntObj)
    External (FD98, IntObj)
    External (FD9C, UnknownObj)
    External (FDA0, IntObj)
    External (FDA4, IntObj)
    External (FDA8, IntObj)
    External (FDAC, IntObj)
    External (FDB0, IntObj)
    External (FDB4, IntObj)
    External (FDB8, IntObj)
    External (FDBC, IntObj)
    External (FDD8, IntObj)
    External (FLDS, UnknownObj)
    External (FSQ1, UnknownObj)
    External (FSQ2, UnknownObj)
    External (GVNV, MethodObj)    // Warning: Unknown method, guessing 1 arguments
    External (OSDW, IntObj)
    External (OSYS, UnknownObj)
    External (V004, IntObj)
    External (V00C, IntObj)
    External (V019, IntObj)
    External (V01A, IntObj)
    External (V01C, IntObj)
    External (V01D, IntObj)
    External (V020, IntObj)
    External (V022, IntObj)
    External (V024, IntObj)
    External (V026, IntObj)
    External (V028, IntObj)
    External (V02C, IntObj)
    External (V03C, IntObj)
    External (V03D, IntObj)
    External (V03E, IntObj)
    External (V084, IntObj)
    External (V08C, IntObj)
    External (V092, IntObj)
    External (V094, IntObj)
    External (V098, IntObj)
    External (V0A2, IntObj)
    External (V0A8, IntObj)
    External (V0AC, IntObj)
    External (V0B0, IntObj)
    External (V0B4, IntObj)
    External (V0BC, IntObj)
    External (V0C8, IntObj)
    External (V0D0, IntObj)
    External (V0EC, IntObj)
    External (V0F4, IntObj)
    External (V114, IntObj)
    External (V144, IntObj)
    External (V150, IntObj)
    External (V158, IntObj)
    External (V15C, IntObj)
    External (V1CC, IntObj)
    External (V1F8, IntObj)
    External (V1FC, IntObj)
    External (V200, IntObj)
    External (V204, IntObj)
    External (V208, IntObj)
    External (V224, IntObj)
    External (V228, IntObj)
    External (V22C, IntObj)
    External (V238, IntObj)
    External (V240, IntObj)
    External (V244, IntObj)
    External (V250, IntObj)
    External (V258, IntObj)
    External (V25C, IntObj)
    External (V260, IntObj)
    External (V80C, IntObj)
    External (V82C, IntObj)
    External (V84C, IntObj)
    External (V86C, IntObj)
    External (V88C, IntObj)
    External (V8AC, IntObj)
    External (V8CC, IntObj)
    External (V8EC, IntObj)
    External (V900, IntObj)
    External (V904, IntObj)
    External (V908, IntObj)
    External (V90C, IntObj)
    External (V910, IntObj)
    External (V918, IntObj)
    External (V920, IntObj)
    External (V924, IntObj)
    External (V928, IntObj)
    External (V92C, IntObj)
    External (V930, IntObj)
    External (V938, IntObj)
    External (V940, IntObj)
    External (V944, IntObj)
    External (V948, IntObj)
    External (V94C, IntObj)
    External (V950, IntObj)
    External (V958, IntObj)
    External (V960, IntObj)
    External (V964, IntObj)
    External (V968, IntObj)
    External (V96C, IntObj)
    External (V970, IntObj)
    External (V978, IntObj)
    External (V980, IntObj)
    External (V984, IntObj)
    External (V988, IntObj)
    External (V98C, IntObj)
    External (V990, IntObj)
    External (V998, IntObj)
    External (V9A0, IntObj)
    External (V9A4, IntObj)
    External (V9A8, IntObj)
    External (V9AC, IntObj)
    External (V9B0, IntObj)
    External (V9B8, IntObj)
    External (V9C0, IntObj)
    External (V9C4, IntObj)
    External (V9C8, IntObj)
    External (V9CC, IntObj)
    External (V9D0, IntObj)
    External (V9D8, IntObj)
    External (V9E0, IntObj)
    External (V9E4, IntObj)
    External (V9E8, IntObj)
    External (V9EC, IntObj)
    External (V9F0, IntObj)
    External (V9F8, IntObj)
    External (VA00, IntObj)
    External (VA04, IntObj)
    External (VA08, IntObj)
    External (VA0C, IntObj)
    External (VA10, IntObj)
    External (VA14, IntObj)
    External (VA18, IntObj)
    External (VA1C, IntObj)
    External (VA20, IntObj)
    External (VA24, IntObj)
    External (VA28, IntObj)
    External (VA2C, IntObj)
    External (VA30, IntObj)
    External (VA34, IntObj)
    External (VA38, IntObj)
    External (VA3C, IntObj)
    External (VA40, IntObj)
    External (VA44, IntObj)
    External (VA48, IntObj)
    External (VA4C, IntObj)
    External (VA50, IntObj)
    External (VA54, IntObj)
    External (VA58, IntObj)
    External (VA5C, IntObj)
    External (VA60, IntObj)
    External (VA64, IntObj)
    External (VA68, IntObj)
    External (VA6C, IntObj)
    External (VA70, IntObj)
    External (VA74, IntObj)
    External (VA78, IntObj)
    External (VA7C, IntObj)
    External (VA80, IntObj)
    External (VA84, IntObj)
    External (VA88, IntObj)
    External (VA8C, IntObj)
    External (VA90, IntObj)
    External (VA94, IntObj)
    External (VA98, IntObj)
    External (VA9C, IntObj)
    External (VAA0, IntObj)
    External (VAA4, IntObj)
    External (VAA8, IntObj)
    External (VAAC, IntObj)
    External (VAB0, IntObj)
    External (VAB4, IntObj)
    External (VAB8, IntObj)
    External (VABC, IntObj)
    External (VAC0, IntObj)
    External (VAC4, IntObj)
    External (VAC8, IntObj)
    External (VACC, IntObj)
    External (VAD0, IntObj)
    External (VAD4, IntObj)
    External (VAD8, IntObj)
    External (VADC, IntObj)
    External (VAE0, IntObj)
    External (VAE4, IntObj)
    External (VAE8, IntObj)
    External (VAEC, IntObj)
    External (VAF0, IntObj)
    External (VAF4, IntObj)
    External (VAF8, IntObj)
    External (VAFC, IntObj)
    External (VC28, IntObj)
    External (VC30, IntObj)
    External (VC38, IntObj)
    External (VCD0, IntObj)
    External (VD14, IntObj)
    External (VD34, IntObj)
    External (VD94, IntObj)
    External (VD98, IntObj)
    External (VDA0, IntObj)
    External (VDA4, IntObj)
    External (VDA8, IntObj)
    External (VDAC, IntObj)
    External (VDB0, IntObj)
    External (VDB4, IntObj)
    External (VDB8, IntObj)
    External (VDBC, IntObj)
    External (VDD8, IntObj)

    Scope (\_SB.PCI0.PEG0)
    {
        Device (GFX0)
        {
            Method (PSSR, 1, Serialized)
            {
                If ((Arg0 == 0x01))
                {
                    VDD8 = FDD8 /* External reference */
                    V900 = F900 /* External reference */
                    V904 = F904 /* External reference */
                    V908 = F908 /* External reference */
                    V90C = F90C /* External reference */
                    V910 = F910 /* External reference */
                    V80C = F80C /* External reference */
                    V920 = F920 /* External reference */
                    V924 = F924 /* External reference */
                    V928 = F928 /* External reference */
                    V92C = F92C /* External reference */
                    V930 = F930 /* External reference */
                    V82C = F82C /* External reference */
                    V940 = F940 /* External reference */
                    V944 = F944 /* External reference */
                    V948 = F948 /* External reference */
                    V94C = F94C /* External reference */
                    V950 = F950 /* External reference */
                    V84C = F84C /* External reference */
                    V960 = F960 /* External reference */
                    V964 = F964 /* External reference */
                    V968 = F968 /* External reference */
                    V96C = F96C /* External reference */
                    V970 = F970 /* External reference */
                    V86C = F86C /* External reference */
                    V980 = F980 /* External reference */
                    V984 = F984 /* External reference */
                    V988 = F988 /* External reference */
                    V98C = F98C /* External reference */
                    V990 = F990 /* External reference */
                    V88C = F88C /* External reference */
                    V9A0 = F9A0 /* External reference */
                    V9A4 = F9A4 /* External reference */
                    V9A8 = F9A8 /* External reference */
                    V9AC = F9AC /* External reference */
                    V9B0 = F9B0 /* External reference */
                    V8AC = F8AC /* External reference */
                    V9C0 = F9C0 /* External reference */
                    V9C4 = F9C4 /* External reference */
                    V9C8 = F9C8 /* External reference */
                    V9CC = F9CC /* External reference */
                    V9D0 = F9D0 /* External reference */
                    V8CC = F8CC /* External reference */
                    V9E0 = F9E0 /* External reference */
                    V9E4 = F9E4 /* External reference */
                    V9E8 = F9E8 /* External reference */
                    V9EC = F9EC /* External reference */
                    V9F0 = F9F0 /* External reference */
                    V8EC = F8EC /* External reference */
                    VC30 = FC30 /* External reference */
                    VA00 = FA00 /* External reference */
                    VA04 = FA04 /* External reference */
                    VA08 = FA08 /* External reference */
                    VA0C = FA0C /* External reference */
                    VA10 = FA10 /* External reference */
                    VA14 = FA14 /* External reference */
                    VA18 = FA18 /* External reference */
                    VA1C = FA1C /* External reference */
                    VA20 = FA20 /* External reference */
                    VA24 = FA24 /* External reference */
                    VA28 = FA28 /* External reference */
                    VA2C = FA2C /* External reference */
                    VA30 = FA30 /* External reference */
                    VA34 = FA34 /* External reference */
                    VA38 = FA38 /* External reference */
                    VA3C = FA3C /* External reference */
                    VA40 = FA40 /* External reference */
                    VA44 = FA44 /* External reference */
                    VA48 = FA48 /* External reference */
                    VA4C = FA4C /* External reference */
                    VA50 = FA50 /* External reference */
                    VA54 = FA54 /* External reference */
                    VA58 = FA58 /* External reference */
                    VA5C = FA5C /* External reference */
                    VA60 = FA60 /* External reference */
                    VA64 = FA64 /* External reference */
                    VA68 = FA68 /* External reference */
                    VA6C = FA6C /* External reference */
                    VA70 = FA70 /* External reference */
                    VA74 = FA74 /* External reference */
                    VA78 = FA78 /* External reference */
                    VA7C = FA7C /* External reference */
                    VA80 = FA80 /* External reference */
                    VA84 = FA84 /* External reference */
                    VA88 = FA88 /* External reference */
                    VA8C = FA8C /* External reference */
                    VA90 = FA90 /* External reference */
                    VA94 = FA94 /* External reference */
                    VA98 = FA98 /* External reference */
                    VA9C = FA9C /* External reference */
                    VAA0 = FAA0 /* External reference */
                    VAA4 = FAA4 /* External reference */
                    VAA8 = FAA8 /* External reference */
                    VAAC = FAAC /* External reference */
                    VAB0 = FAB0 /* External reference */
                    VAB4 = FAB4 /* External reference */
                    VAB8 = FAB8 /* External reference */
                    VABC = FABC /* External reference */
                    VAC0 = FAC0 /* External reference */
                    VAC4 = FAC4 /* External reference */
                    VAC8 = FAC8 /* External reference */
                    VACC = FACC /* External reference */
                    VAD0 = FAD0 /* External reference */
                    VAD4 = FAD4 /* External reference */
                    VAD8 = FAD8 /* External reference */
                    VADC = FADC /* External reference */
                    VAE0 = FAE0 /* External reference */
                    VAE4 = FAE4 /* External reference */
                    VAE8 = FAE8 /* External reference */
                    VAEC = FAEC /* External reference */
                    VAF0 = FAF0 /* External reference */
                    VAF4 = FAF4 /* External reference */
                    VAF8 = FAF8 /* External reference */
                    VAFC = FAFC /* External reference */
                    V918 = F918 /* External reference */
                    V938 = F938 /* External reference */
                    V958 = F958 /* External reference */
                    V978 = F978 /* External reference */
                    V998 = F998 /* External reference */
                    V9B8 = F9B8 /* External reference */
                    V9D8 = F9D8 /* External reference */
                    V9F8 = F9F8 /* External reference */
                }
                Else
                {
                    FDD8 = VDD8 /* External reference */
                    F900 = V900 /* External reference */
                    F904 = V904 /* External reference */
                    F908 = V908 /* External reference */
                    F90C = V90C /* External reference */
                    F910 = V910 /* External reference */
                    F80C = V80C /* External reference */
                    F920 = V920 /* External reference */
                    F924 = V924 /* External reference */
                    F928 = V928 /* External reference */
                    F92C = V92C /* External reference */
                    F930 = V930 /* External reference */
                    F82C = V82C /* External reference */
                    F940 = V940 /* External reference */
                    F944 = V944 /* External reference */
                    F948 = V948 /* External reference */
                    F94C = V94C /* External reference */
                    F950 = V950 /* External reference */
                    F84C = V84C /* External reference */
                    F960 = V960 /* External reference */
                    F964 = V964 /* External reference */
                    F968 = V968 /* External reference */
                    F96C = V96C /* External reference */
                    F970 = V970 /* External reference */
                    F86C = V86C /* External reference */
                    F980 = V980 /* External reference */
                    F984 = V984 /* External reference */
                    F988 = V988 /* External reference */
                    F98C = V98C /* External reference */
                    F990 = V990 /* External reference */
                    F88C = V88C /* External reference */
                    F9A0 = V9A0 /* External reference */
                    F9A4 = V9A4 /* External reference */
                    F9A8 = V9A8 /* External reference */
                    F9AC = V9AC /* External reference */
                    F9B0 = V9B0 /* External reference */
                    F8AC = V8AC /* External reference */
                    F9C0 = V9C0 /* External reference */
                    F9C4 = V9C4 /* External reference */
                    F9C8 = V9C8 /* External reference */
                    F9CC = V9CC /* External reference */
                    F9D0 = V9D0 /* External reference */
                    F8CC = V8CC /* External reference */
                    F9E0 = V9E0 /* External reference */
                    F9E4 = V9E4 /* External reference */
                    F9E8 = V9E8 /* External reference */
                    F9EC = V9EC /* External reference */
                    F9F0 = V9F0 /* External reference */
                    F8EC = V8EC /* External reference */
                    FC30 = VC30 /* External reference */
                    FA00 = VA00 /* External reference */
                    FA04 = VA04 /* External reference */
                    FA08 = VA08 /* External reference */
                    FA0C = VA0C /* External reference */
                    FA10 = VA10 /* External reference */
                    FA14 = VA14 /* External reference */
                    FA18 = VA18 /* External reference */
                    FA1C = VA1C /* External reference */
                    FA20 = VA20 /* External reference */
                    FA24 = VA24 /* External reference */
                    FA28 = VA28 /* External reference */
                    FA2C = VA2C /* External reference */
                    FA30 = VA30 /* External reference */
                    FA34 = VA34 /* External reference */
                    FA38 = VA38 /* External reference */
                    FA3C = VA3C /* External reference */
                    FA40 = VA40 /* External reference */
                    FA44 = VA44 /* External reference */
                    FA48 = VA48 /* External reference */
                    FA4C = VA4C /* External reference */
                    FA50 = VA50 /* External reference */
                    FA54 = VA54 /* External reference */
                    FA58 = VA58 /* External reference */
                    FA5C = VA5C /* External reference */
                    FA60 = VA60 /* External reference */
                    FA64 = VA64 /* External reference */
                    FA68 = VA68 /* External reference */
                    FA6C = VA6C /* External reference */
                    FA70 = VA70 /* External reference */
                    FA74 = VA74 /* External reference */
                    FA78 = VA78 /* External reference */
                    FA7C = VA7C /* External reference */
                    FA80 = VA80 /* External reference */
                    FA84 = VA84 /* External reference */
                    FA88 = VA88 /* External reference */
                    FA8C = VA8C /* External reference */
                    FA90 = VA90 /* External reference */
                    FA94 = VA94 /* External reference */
                    FA98 = VA98 /* External reference */
                    FA9C = VA9C /* External reference */
                    FAA0 = VAA0 /* External reference */
                    FAA4 = VAA4 /* External reference */
                    FAA8 = VAA8 /* External reference */
                    FAAC = VAAC /* External reference */
                    FAB0 = VAB0 /* External reference */
                    FAB4 = VAB4 /* External reference */
                    FAB8 = VAB8 /* External reference */
                    FABC = VABC /* External reference */
                    FAC0 = VAC0 /* External reference */
                    FAC4 = VAC4 /* External reference */
                    FAC8 = VAC8 /* External reference */
                    FACC = VACC /* External reference */
                    FAD0 = VAD0 /* External reference */
                    FAD4 = VAD4 /* External reference */
                    FAD8 = VAD8 /* External reference */
                    FADC = VADC /* External reference */
                    FAE0 = VAE0 /* External reference */
                    FAE4 = VAE4 /* External reference */
                    FAE8 = VAE8 /* External reference */
                    FAEC = VAEC /* External reference */
                    FAF0 = VAF0 /* External reference */
                    FAF4 = VAF4 /* External reference */
                    FAF8 = VAF8 /* External reference */
                    FAFC = VAFC /* External reference */
                    F918 = V918 /* External reference */
                    F938 = V938 /* External reference */
                    F958 = V958 /* External reference */
                    F978 = V978 /* External reference */
                    F998 = V998 /* External reference */
                    F9B8 = V9B8 /* External reference */
                    F9D8 = V9D8 /* External reference */
                    F9F8 = V9F8 /* External reference */
                }
            }

            Method (P0SR, 1, Serialized)
            {
                If ((Arg0 == 0x01))
                {
                    V224 = F224 /* External reference */
                    V1F8 = F1F8 /* External reference */
                    V260 = F260 /* External reference */
                    VC28 = FC28 /* External reference */
                    VC38 = FC38 /* External reference */
                    VD14 = FD14 /* External reference */
                    V004 = F004 /* External reference */
                    V00C = F00C /* External reference */
                    V019 = F019 /* External reference */
                    V01A = F01A /* External reference */
                    V01C = F01C /* External reference */
                    V01D = F01D /* External reference */
                    V020 = F020 /* External reference */
                    V022 = F022 /* External reference */
                    V024 = F024 /* External reference */
                    V026 = F026 /* External reference */
                    V028 = F028 /* External reference */
                    V02C = F02C /* External reference */
                    V03C = F03C /* External reference */
                    V03D = F03D /* External reference */
                    V03E = F03E /* External reference */
                    V084 = F084 /* External reference */
                    V08C = F08C /* External reference */
                    V092 = F092 /* External reference */
                    V094 = F094 /* External reference */
                    V098 = F098 /* External reference */
                    V0A2 = F0A2 /* External reference */
                    V0A8 = F0A8 /* External reference */
                    V0AC = F0AC /* External reference */
                    V0B0 = F0B0 /* External reference */
                    V0B4 = F0B4 /* External reference */
                    V0BC = F0BC /* External reference */
                    V0C8 = F0C8 /* External reference */
                    V0D0 = F0D0 /* External reference */
                    V0EC = F0EC /* External reference */
                    V114 = F114 /* External reference */
                    V144 = F144 /* External reference */
                    V150 = F150 /* External reference */
                    V158 = F158 /* External reference */
                    V15C = F15C /* External reference */
                    V1CC = F1CC /* External reference */
                    V1FC = F1FC /* External reference */
                    V200 = F200 /* External reference */
                    V204 = F204 /* External reference */
                    V208 = F208 /* External reference */
                    V228 = F228 /* External reference */
                    V22C = F22C /* External reference */
                    V238 = F238 /* External reference */
                    V240 = F240 /* External reference */
                    V244 = F244 /* External reference */
                    V250 = F250 /* External reference */
                    V258 = F258 /* External reference */
                    V25C = F25C /* External reference */
                    VCD0 = FCD0 /* External reference */
                    VD34 = FD34 /* External reference */
                    VD94 = FD94 /* External reference */
                    VD98 = FD98 /* External reference */
                    V0F4 = F0F4 /* External reference */
                    VDA0 = FDA0 /* External reference */
                    VDA4 = FDA4 /* External reference */
                    VDA8 = FDA8 /* External reference */
                    VDAC = FDAC /* External reference */
                    VDB0 = FDB0 /* External reference */
                    VDB4 = FDB4 /* External reference */
                    VDB8 = FDB8 /* External reference */
                    VDBC = FDBC /* External reference */
                }
                Else
                {
                    F224 = V224 /* External reference */
                    F1F8 = V1F8 /* External reference */
                    F260 = V260 /* External reference */
                    FC28 = VC28 /* External reference */
                    FC38 = VC38 /* External reference */
                    FD14 = VD14 /* External reference */
                    F00C = V00C /* External reference */
                    F019 = V019 /* External reference */
                    F01A = V01A /* External reference */
                    F01C = V01C /* External reference */
                    F01D = V01D /* External reference */
                    F020 = V020 /* External reference */
                    F022 = V022 /* External reference */
                    F024 = V024 /* External reference */
                    F026 = V026 /* External reference */
                    F028 = V028 /* External reference */
                    F02C = V02C /* External reference */
                    F03C = V03C /* External reference */
                    F03D = V03D /* External reference */
                    F03E = V03E /* External reference */
                    F084 = V084 /* External reference */
                    F08C = V08C /* External reference */
                    F092 = V092 /* External reference */
                    F094 = V094 /* External reference */
                    F098 = V098 /* External reference */
                    F0A2 = V0A2 /* External reference */
                    F0A8 = V0A8 /* External reference */
                    F0AC = V0AC /* External reference */
                    F0B0 = V0B0 /* External reference */
                    F0B4 = V0B4 /* External reference */
                    F0BC = V0BC /* External reference */
                    F0C8 = V0C8 /* External reference */
                    F0D0 = V0D0 /* External reference */
                    F0EC = V0EC /* External reference */
                    F114 = V114 /* External reference */
                    F144 = V144 /* External reference */
                    F150 = V150 /* External reference */
                    F158 = V158 /* External reference */
                    F15C = V15C /* External reference */
                    F1CC = V1CC /* External reference */
                    F1FC = V1FC /* External reference */
                    F200 = V200 /* External reference */
                    F204 = V204 /* External reference */
                    F208 = V208 /* External reference */
                    F228 = V228 /* External reference */
                    F22C = V22C /* External reference */
                    F238 = V238 /* External reference */
                    F240 = V240 /* External reference */
                    F244 = V244 /* External reference */
                    F250 = V250 /* External reference */
                    F258 = V258 /* External reference */
                    F25C = V25C /* External reference */
                    FCD0 = VCD0 /* External reference */
                    FD34 = VD34 /* External reference */
                    FD94 = VD94 /* External reference */
                    FD98 = VD98 /* External reference */
                    F0F4 = V0F4 /* External reference */
                    FDA0 = VDA0 /* External reference */
                    FDA4 = VDA4 /* External reference */
                    FDA8 = VDA8 /* External reference */
                    FDAC = VDAC /* External reference */
                    FDB0 = VDB0 /* External reference */
                    FDB4 = VDB4 /* External reference */
                    FDB8 = VDB8 /* External reference */
                    FDBC = VDBC /* External reference */
                    F004 = V004 /* External reference */
                }
            }

            Method (PUPD, 2, Serialized)
            {
                If ((Arg0 == 0x00))
                {
                    PSSR (0x01)
                    P0SR (0x01)
                    FLDS = 0x01
                    Local0 = (Timer + 0x00989680)
                    While ((Timer <= Local0))
                    {
                        If ((F214 == 0x00))
                        {
                            Break
                        }
                    }

                    FSQ1 = 0x00
                    FSQ2 = 0x01
                    If ((Arg1 == 0x04))
                    {
                        B0PD = 0x01
                        B1PD = 0x01
                        B2PD = 0x01
                        B3PD = 0x01
                    }

                    If ((Arg1 == 0x02))
                    {
                        B0PD = 0x01
                        B1PD = 0x01
                    }

                    C7AE = 0x01
                }
                Else
                {
                    C7AE = 0x00
                    PSSR (0x00)
                    P0SR (0x00)
                    F006 = 0x00
                    F01E = 0x00
                    F0AA = 0x00
                    F0C0 = 0x00
                    F0D2 = 0x00
                    F1C4 = 0x00
                    F1D0 = 0x00
                    F1F0 = 0x00
                    FD9C = 0x00
                    F0B2 = 0x00
                    FSQ1 = 0x00
                    FSQ2 = 0x00
                    If ((Arg1 == 0x04))
                    {
                        B0PD = 0x00
                        B1PD = 0x00
                        B2PD = 0x00
                        B3PD = 0x00
                    }

                    If ((Arg1 == 0x02))
                    {
                        B0PD = 0x00
                        B1PD = 0x00
                    }

                    FLDS = 0x00
                    F508 = 0x01
                    Local1 = (Timer + 0x000F4240)
                    While ((Timer <= Local1))
                    {
                        If ((F11A == 0x00))
                        {
                            Break
                        }
                    }
                }
            }

            Name (_ADR, 0x00)  // _ADR: Address
            OperationRegion (IOBR, SystemIO, 0x07C2, 0x04)
            Field (IOBR, ByteAcc, NoLock, Preserve)
            {
                BOX0,   8, 
                BOX1,   8, 
                BOX2,   8, 
                BOX3,   8
            }

            OperationRegion (DPR1, SystemIO, 0x07D0, 0x01)
            Field (DPR1, ByteAcc, NoLock, Preserve)
            {
                GRD,    8
            }

            OperationRegion (DPR2, SystemIO, 0x07D4, 0x01)
            Field (DPR2, ByteAcc, NoLock, Preserve)
            {
                GWR,    8
            }

            Method (WFRD, 0, NotSerialized)
            {
                Local0 = 0xC8
                Local1 = GWR /* \_SB_.PCI0.PEG0.GFX0.GWR_ */
                While ((Local0 && ((Local1 & 0x01) == 0x01)))
                {
                    Local2 = GRD /* \_SB_.PCI0.PEG0.GFX0.GRD_ */
                    Local1 = GWR /* \_SB_.PCI0.PEG0.GFX0.GWR_ */
                    Stall (0x64)
                    Local0--
                }

                Return ((Local0 == Zero))
            }

            Method (WFCD, 0, NotSerialized)
            {
                Local0 = 0xC8
                Local1 = GWR /* \_SB_.PCI0.PEG0.GFX0.GWR_ */
                While ((Local0 && ((Local1 & 0x01) == 0x00)))
                {
                    Local1 = GWR /* \_SB_.PCI0.PEG0.GFX0.GWR_ */
                    Stall (0x64)
                    Local0--
                }

                If ((Local1 & 0x01))
                {
                    Local2 = GRD /* \_SB_.PCI0.PEG0.GFX0.GRD_ */
                }

                Return ((Local0 == Zero))
            }

            Method (SGMX, 3, NotSerialized)
            {
                BOX0 = (0xFF & Arg2)
                If ((Arg1 >= 0x02))
                {
                    BOX1 = (0xFF & (Arg2 >> 0x08))
                }

                If ((Arg1 == 0x04))
                {
                    BOX2 = (0xFF & (Arg2 >> 0x10))
                    BOX3 = (0xFF & (Arg2 >> 0x18))
                }

                If (WFRD ()){}
                GWR = (0xFF & Arg0)
                If (WFCD ()){}
            }

            OperationRegion (EGNV, SystemMemory, GVNV (0x00020000), Field (EGNV, DWordAcc, NoLock, Preserve)
                {
                    EG00,   32768, 
                    EG01,   32768, 
                    EG02,   32768, 
                    EG03,   32768, 
                    EG04,   32768, 
                    EG05,   32768, 
                    EG06,   32768, 
                    EG07,   32768, 
                    EG08,   32768, 
                    EG09,   32768, 
                    EG0A,   32768, 
                    EG0B,   32768, 
                    EG0C,   32768, 
                    EG0D,   32768, 
                    EG0E,   32768, 
                    EG0F,   32768, 
                    EG10,   32768, 
                    EG11,   32768, 
                    EG12,   32768, 
                    EG13,   32768, 
                    EG14,   32768, 
                    EG15,   32768, 
                    EG16,   32768, 
                    EG17,   32768, 
                    EG18,   32768, 
                    EG19,   32768, 
                    EG1A,   32768, 
                    EG1B,   32768, 
                    EG1C,   32768, 
                    EG1D,   32768, 
                    EG1E,   32768, 
                    EG1F,   32768
                })
            Name (VBUF, Buffer (0x1000){})
            Method (_ROM, 2, Serialized)  // _ROM: Read-Only Memory
            {
                If ((Arg0 == 0x00))
                {
                    CPVB (ToBuffer (EG00), Arg0, Arg1)
                    Return (VBUF) /* \_SB_.PCI0.PEG0.GFX0.VBUF */
                }

                If ((Arg0 == 0x1000))
                {
                    CPVB (ToBuffer (EG01), Arg0, Arg1)
                    Return (VBUF) /* \_SB_.PCI0.PEG0.GFX0.VBUF */
                }

                If ((Arg0 == 0x2000))
                {
                    CPVB (ToBuffer (EG02), Arg0, Arg1)
                    Return (VBUF) /* \_SB_.PCI0.PEG0.GFX0.VBUF */
                }

                If ((Arg0 == 0x3000))
                {
                    CPVB (ToBuffer (EG03), Arg0, Arg1)
                    Return (VBUF) /* \_SB_.PCI0.PEG0.GFX0.VBUF */
                }

                If ((Arg0 == 0x4000))
                {
                    CPVB (ToBuffer (EG04), Arg0, Arg1)
                    Return (VBUF) /* \_SB_.PCI0.PEG0.GFX0.VBUF */
                }

                If ((Arg0 == 0x5000))
                {
                    CPVB (ToBuffer (EG05), Arg0, Arg1)
                    Return (VBUF) /* \_SB_.PCI0.PEG0.GFX0.VBUF */
                }

                If ((Arg0 == 0x6000))
                {
                    CPVB (ToBuffer (EG06), Arg0, Arg1)
                    Return (VBUF) /* \_SB_.PCI0.PEG0.GFX0.VBUF */
                }

                If ((Arg0 == 0x7000))
                {
                    CPVB (ToBuffer (EG07), Arg0, Arg1)
                    Return (VBUF) /* \_SB_.PCI0.PEG0.GFX0.VBUF */
                }

                If ((Arg0 == 0x8000))
                {
                    CPVB (ToBuffer (EG08), Arg0, Arg1)
                    Return (VBUF) /* \_SB_.PCI0.PEG0.GFX0.VBUF */
                }

                If ((Arg0 == 0x9000))
                {
                    CPVB (ToBuffer (EG09), Arg0, Arg1)
                    Return (VBUF) /* \_SB_.PCI0.PEG0.GFX0.VBUF */
                }

                If ((Arg0 == 0xA000))
                {
                    CPVB (ToBuffer (EG0A), Arg0, Arg1)
                    Return (VBUF) /* \_SB_.PCI0.PEG0.GFX0.VBUF */
                }

                If ((Arg0 == 0xB000))
                {
                    CPVB (ToBuffer (EG0B), Arg0, Arg1)
                    Return (VBUF) /* \_SB_.PCI0.PEG0.GFX0.VBUF */
                }

                If ((Arg0 == 0xC000))
                {
                    CPVB (ToBuffer (EG0C), Arg0, Arg1)
                    Return (VBUF) /* \_SB_.PCI0.PEG0.GFX0.VBUF */
                }

                If ((Arg0 == 0xD000))
                {
                    CPVB (ToBuffer (EG0D), Arg0, Arg1)
                    Return (VBUF) /* \_SB_.PCI0.PEG0.GFX0.VBUF */
                }

                If ((Arg0 == 0xE000))
                {
                    CPVB (ToBuffer (EG0E), Arg0, Arg1)
                    Return (VBUF) /* \_SB_.PCI0.PEG0.GFX0.VBUF */
                }

                If ((Arg0 == 0xF000))
                {
                    CPVB (ToBuffer (EG0F), Arg0, Arg1)
                    Return (VBUF) /* \_SB_.PCI0.PEG0.GFX0.VBUF */
                }

                If ((Arg0 == 0x00010000))
                {
                    CPVB (ToBuffer (EG10), Arg0, Arg1)
                    Return (VBUF) /* \_SB_.PCI0.PEG0.GFX0.VBUF */
                }

                If ((Arg0 == 0x00011000))
                {
                    CPVB (ToBuffer (EG11), Arg0, Arg1)
                    Return (VBUF) /* \_SB_.PCI0.PEG0.GFX0.VBUF */
                }

                If ((Arg0 == 0x00012000))
                {
                    CPVB (ToBuffer (EG12), Arg0, Arg1)
                    Return (VBUF) /* \_SB_.PCI0.PEG0.GFX0.VBUF */
                }

                If ((Arg0 == 0x00013000))
                {
                    CPVB (ToBuffer (EG13), Arg0, Arg1)
                    Return (VBUF) /* \_SB_.PCI0.PEG0.GFX0.VBUF */
                }

                If ((Arg0 == 0x00014000))
                {
                    CPVB (ToBuffer (EG14), Arg0, Arg1)
                    Return (VBUF) /* \_SB_.PCI0.PEG0.GFX0.VBUF */
                }

                If ((Arg0 == 0x00015000))
                {
                    CPVB (ToBuffer (EG15), Arg0, Arg1)
                    Return (VBUF) /* \_SB_.PCI0.PEG0.GFX0.VBUF */
                }

                If ((Arg0 == 0x00016000))
                {
                    CPVB (ToBuffer (EG16), Arg0, Arg1)
                    Return (VBUF) /* \_SB_.PCI0.PEG0.GFX0.VBUF */
                }

                If ((Arg0 == 0x00017000))
                {
                    CPVB (ToBuffer (EG17), Arg0, Arg1)
                    Return (VBUF) /* \_SB_.PCI0.PEG0.GFX0.VBUF */
                }

                If ((Arg0 == 0x00018000))
                {
                    CPVB (ToBuffer (EG18), Arg0, Arg1)
                    Return (VBUF) /* \_SB_.PCI0.PEG0.GFX0.VBUF */
                }

                If ((Arg0 == 0x00019000))
                {
                    CPVB (ToBuffer (EG19), Arg0, Arg1)
                    Return (VBUF) /* \_SB_.PCI0.PEG0.GFX0.VBUF */
                }

                If ((Arg0 == 0x0001A000))
                {
                    CPVB (ToBuffer (EG1A), Arg0, Arg1)
                    Return (VBUF) /* \_SB_.PCI0.PEG0.GFX0.VBUF */
                }

                If ((Arg0 == 0x0001B000))
                {
                    CPVB (ToBuffer (EG1B), Arg0, Arg1)
                    Return (VBUF) /* \_SB_.PCI0.PEG0.GFX0.VBUF */
                }

                If ((Arg0 == 0x0001C000))
                {
                    CPVB (ToBuffer (EG1C), Arg0, Arg1)
                    Return (VBUF) /* \_SB_.PCI0.PEG0.GFX0.VBUF */
                }

                If ((Arg0 == 0x0001D000))
                {
                    CPVB (ToBuffer (EG1D), Arg0, Arg1)
                    Return (VBUF) /* \_SB_.PCI0.PEG0.GFX0.VBUF */
                }

                If ((Arg0 == 0x0001E000))
                {
                    CPVB (ToBuffer (EG1E), Arg0, Arg1)
                    Return (VBUF) /* \_SB_.PCI0.PEG0.GFX0.VBUF */
                }

                If ((Arg0 == 0x0001F000))
                {
                    CPVB (ToBuffer (EG1F), Arg0, Arg1)
                    Return (VBUF) /* \_SB_.PCI0.PEG0.GFX0.VBUF */
                }

                Return (VBUF) /* \_SB_.PCI0.PEG0.GFX0.VBUF */
            }

            Method (CPVB, 3, Serialized)
            {
                CopyObject (Arg0, VBUF) /* \_SB_.PCI0.PEG0.GFX0.VBUF */
            }

            Name (BRTN, Package (0x12)
            {
                0x50, 
                0x2F, 
                0x00, 
                0x07, 
                0x0D, 
                0x14, 
                0x1B, 
                0x21, 
                0x28, 
                0x2F, 
                0x35, 
                0x3C, 
                0x43, 
                0x49, 
                0x50, 
                0x57, 
                0x5D, 
                0x64
            })
            Method (ABCM, 1, NotSerialized)
            {
                BRTL = Arg0
                Divide ((Arg0 * 0x03FF), 0x64, Local1, Local0)
                SGMX (0x0774, 0x04, Local0)
                Return (Zero)
            }

            Method (ABCL, 0, NotSerialized)
            {
                If ((OSYS < 0x07DC))
                {
                    BRTN [0x00] = DerefOf (BRTN [0x0F])
                    BRTN [0x01] = DerefOf (BRTN [0x0A])
                    Return (BRTN) /* \_SB_.PCI0.PEG0.GFX0.BRTN */
                }
                Else
                {
                    Return (Package (0x67)
                    {
                        0x50, 
                        0x32, 
                        0x00, 
                        0x01, 
                        0x02, 
                        0x03, 
                        0x04, 
                        0x05, 
                        0x06, 
                        0x07, 
                        0x08, 
                        0x09, 
                        0x0A, 
                        0x0B, 
                        0x0C, 
                        0x0D, 
                        0x0E, 
                        0x0F, 
                        0x10, 
                        0x11, 
                        0x12, 
                        0x13, 
                        0x14, 
                        0x15, 
                        0x16, 
                        0x17, 
                        0x18, 
                        0x19, 
                        0x1A, 
                        0x1B, 
                        0x1C, 
                        0x1D, 
                        0x1E, 
                        0x1F, 
                        0x20, 
                        0x21, 
                        0x22, 
                        0x23, 
                        0x24, 
                        0x25, 
                        0x26, 
                        0x27, 
                        0x28, 
                        0x29, 
                        0x2A, 
                        0x2B, 
                        0x2C, 
                        0x2D, 
                        0x2E, 
                        0x2F, 
                        0x30, 
                        0x31, 
                        0x32, 
                        0x33, 
                        0x34, 
                        0x35, 
                        0x36, 
                        0x37, 
                        0x38, 
                        0x39, 
                        0x3A, 
                        0x3B, 
                        0x3C, 
                        0x3D, 
                        0x3E, 
                        0x3F, 
                        0x40, 
                        0x41, 
                        0x42, 
                        0x43, 
                        0x44, 
                        0x45, 
                        0x46, 
                        0x47, 
                        0x48, 
                        0x49, 
                        0x4A, 
                        0x4B, 
                        0x4C, 
                        0x4D, 
                        0x4E, 
                        0x4F, 
                        0x50, 
                        0x51, 
                        0x52, 
                        0x53, 
                        0x54, 
                        0x55, 
                        0x56, 
                        0x57, 
                        0x58, 
                        0x59, 
                        0x5A, 
                        0x5B, 
                        0x5C, 
                        0x5D, 
                        0x5E, 
                        0x5F, 
                        0x60, 
                        0x61, 
                        0x62, 
                        0x63, 
                        0x64
                    })
                }
            }

            Device (LCD)
            {
                Method (_ADR, 0, Serialized)  // _ADR: Address
                {
                    Return (0x0110)
                }

                Method (_BCL, 0, NotSerialized)  // _BCL: Brightness Control Levels
                {
                    Return (ABCL ())
                }

                Method (_BCM, 1, NotSerialized)  // _BCM: Brightness Control Method
                {
                    ABCM (Arg0)
                }

                Method (_BQC, 0, NotSerialized)  // _BQC: Brightness Query Current
                {
                    Return (BRTL) /* External reference */
                }
            }

            Method (_DOD, 0, Serialized)  // _DOD: Display Output Devices
            {
                Return (Package (0x01)
                {
                    0x0110
                })
            }

            Name (ATIB, Buffer (0x0100){})
            Method (ATIF, 2, Serialized)
            {
                If ((Arg0 == 0x00))
                {
                    Return (AF00 ())
                }

                If ((Arg0 == 0x01))
                {
                    Return (AF01 ())
                }

                If ((Arg0 == 0x02))
                {
                    Return (AF02 ())
                }
                Else
                {
                    CreateWordField (ATIB, 0x00, SSZE)
                    CreateWordField (ATIB, 0x02, VERN)
                    CreateDWordField (ATIB, 0x04, NMSK)
                    CreateDWordField (ATIB, 0x08, SFUN)
                    SSZE = 0x00
                    VERN = 0x00
                    NMSK = 0x00
                    SFUN = 0x00
                    Return (ATIB) /* \_SB_.PCI0.PEG0.GFX0.ATIB */
                }
            }

            Method (AF00, 0, NotSerialized)
            {
                CreateWordField (ATIB, 0x00, SSZE)
                CreateWordField (ATIB, 0x02, VERN)
                CreateDWordField (ATIB, 0x04, NMSK)
                CreateDWordField (ATIB, 0x08, SFUN)
                SSZE = 0x0C
                VERN = 0x01
                NMSK = 0x0C
                SFUN = 0x03
                Return (ATIB) /* \_SB_.PCI0.PEG0.GFX0.ATIB */
            }

            Method (AF01, 0, NotSerialized)
            {
                CreateWordField (ATIB, 0x00, SSZE)
                CreateDWordField (ATIB, 0x02, VMSK)
                CreateDWordField (ATIB, 0x06, FLGS)
                SSZE = 0x0A
                VMSK = 0x03
                FLGS = 0x01
                Return (ATIB) /* \_SB_.PCI0.PEG0.GFX0.ATIB */
            }

            Method (AF02, 0, NotSerialized)
            {
                CreateWordField (ATIB, 0x00, SSZE)
                CreateDWordField (ATIB, 0x02, PSBI)
                CreateByteField (ATIB, 0x06, EXPM)
                CreateByteField (ATIB, 0x07, THRM)
                CreateByteField (ATIB, 0x08, THID)
                CreateByteField (ATIB, 0x09, FPWR)
                CreateByteField (ATIB, 0x0A, FPID)
                CreateByteField (ATIB, 0x0B, SPWR)
                CreateByteField (ATIB, 0x0C, PBBL)
                SSZE = 0x0D
                PSBI = 0x08
                FPWR = 0x00
                FPID = EGPS /* External reference */
                Return (ATIB) /* \_SB_.PCI0.PEG0.GFX0.ATIB */
            }

            Method (_PRW, 0, NotSerialized)  // _PRW: Power Resources for Wake
            {
                If (OSDW)
                {
                    Return (Package (0x02)
                    {
                        0x09, 
                        0x03
                    })
                }
                Else
                {
                    Return (Package (0x02)
                    {
                        0x09, 
                        0x03
                    })
                }
            }

            OperationRegion (PEGH, PCI_Config, 0x00, 0x40)
            Field (PEGH, ByteAcc, NoLock, Preserve)
            {
                VID0,   16, 
                DID0,   16
            }

            OperationRegion (GBAR, SystemMemory, 0xE0008000, 0x0100)
            Field (GBAR, DWordAcc, NoLock, Preserve)
            {
                Offset (0xB0), 
                    ,   4, 
                LNKD,   1, 
                LCRL,   1, 
                Offset (0xB2), 
                    ,   4, 
                LSTS,   6, 
                    ,   1, 
                LTRN,   1, 
                Offset (0xD0), 
                LTLS,   4
            }

            Method (PWRD, 1, NotSerialized)
            {
                If (Arg0)
                {
                    PUPD (0x00, 0x04)
                    Return (0x00)
                }
                Else
                {
                    PUPD (0x01, 0x04)
                    While (LTRN)
                    {
                        Sleep (0x0A)
                    }

                    If ((LSTS == 0x08))
                    {
                        Return (0x00)
                    }
                    Else
                    {
                        Return (0x01)
                    }
                }
            }

            Method (PWG1, 1, NotSerialized)
            {
                If (Arg0)
                {
                    PUPD (0x00, 0x04)
                    Return (0x00)
                }
                Else
                {
                    PUPD (0x01, 0x04)
                    LTLS = 0x01
                    LCRL = 0x01
                    While (LTRN)
                    {
                        Sleep (0x0A)
                    }

                    If ((LSTS == 0x08))
                    {
                        Return (0x00)
                    }
                    Else
                    {
                        Return (0x01)
                    }
                }
            }

            Method (PWG3, 1, NotSerialized)
            {
                LTLS = 0x03
                LCRL = 0x01
                While (LTRN)
                {
                    Sleep (0x0A)
                }

                If ((LSTS == 0x08))
                {
                    Return (0x00)
                }
                Else
                {
                    Return (0x01)
                }
            }

            Method (_DSM, 4, NotSerialized)  // _DSM: Device-Specific Method
            {
                If ((Arg0 == ToUUID ("a0b5b7c6-1318-441c-b0c9-fe695eaf949b") /* Unknown UUID */))
                {
                    If (((VID0 & 0xFFFF) != 0xFFFF))
                    {
                        Local0 = Package (0x02)
                            {
                                "hda-gfx", 
                                Buffer (0x0A)
                                {
                                    "onboard-2"
                                }
                            }
                        DTGP (Arg0, Arg1, Arg2, Arg3, RefOf (Local0))
                        Return (Local0)
                    }
                }

                Return (0x80000002)
            }
        }

        Device (HDAU)
        {
            Name (_ADR, 0x01)  // _ADR: Address
            OperationRegion (HDAH, PCI_Config, 0x00, 0x40)
            Field (HDAH, ByteAcc, NoLock, Preserve)
            {
                VID0,   16, 
                DID0,   16
            }

            Method (_DSM, 4, NotSerialized)  // _DSM: Device-Specific Method
            {
                If ((Arg0 == ToUUID ("a0b5b7c6-1318-441c-b0c9-fe695eaf949b") /* Unknown UUID */))
                {
                    If (((VID0 & 0xFFFF) != 0xFFFF))
                    {
                        Local0 = Package (0x02)
                            {
                                "hda-gfx", 
                                Buffer (0x0A)
                                {
                                    "onboard-2"
                                }
                            }
                        DTGP (Arg0, Arg1, Arg2, Arg3, RefOf (Local0))
                        Return (Local0)
                    }
                }

                Return (0x80000002)
            }
        }
    }
}


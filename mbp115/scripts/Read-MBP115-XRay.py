#!/usr/bin/env python3
"""
Read-MBP115-XRay.py - Windows ACPI 'M115' Reader & ExitBootServices() Diff Tool
Reads the live 4096-byte ACPI 'M115' table (no Admin needed) via
kernel32!GetSystemFirmwareTable('ACPI', 'M115'), decodes BeforeEbs / AfterEbs /
PostAction snapshots, prints every register diff, queries live PnP Display status,
and saves raw .bin + decoded .txt reports to mbp115/diag/.

Usage:
  python mbp115/scripts/Read-MBP115-XRay.py [--tag normal_xray]
  python mbp115/scripts/Read-MBP115-XRay.py --diff mbp115/diag/m115_mode1_*.bin mbp115/diag/m115_mode2_*.bin
  python mbp115/scripts/Read-MBP115-XRay.py --self-test
"""

import argparse
import ctypes
import datetime
import os
import struct
import subprocess
import sys
from typing import Dict, List

ACPI_PROVIDER = 0x41435049  # 'ACPI'
M115_SIG_ID = struct.unpack("<I", b"M115")[0]  # 0x3531314D
M115_MAGIC = 0x3531314D

HDR_FMT = "<4sIBB6s8sIII"
META_FMT = "<11I2Q16s16s4s"
SNAP_FMT = "<64I64I4I16I1I4I64I4I13I8I6Q60I"
SNAP_SIZE = struct.calcsize(SNAP_FMT)
TOTAL_HEADER = struct.calcsize(HDR_FMT) + struct.calcsize(META_FMT)

assert SNAP_SIZE == 1256, f"Expected SNAP_SIZE=1256, got {SNAP_SIZE}"
assert TOTAL_HEADER == 132, f"Expected TOTAL_HEADER=132, got {TOTAL_HEADER}"

MODE_NAMES = {
    1: "mode1_normal_xray",
    2: "mode2_setos15_xray",
    3: "mode3_normal_unhide_igpu",
    4: "mode4_setos15_fix_fbloc",
}

ECAM_OFFS = [0x100, 0x248, 0x444, 0xC74]
AUD_OFFS = [0x00, 0x04, 0x10, 0x14]
IGPU_MMIO_NAMES = ["PWR_WELL_CTL2(0x45404)", "DDI_BUF_CTL_A(0x64000)", "PP_STATUS(0xC7200)", "PP_CTRL(0xC7204)"]
AMD_CORE_NAMES = [
    "CONFIG_MEMSIZE(0x150A)",
    "CONFIG_APER_SIZE(0x150C)",
    "BIF_FB_EN(0x1524)",
    "MC_VM_FB_LOC(0x0809)",
    "GRBM_STATUS(0x2004)",
    "BIOS_SCRATCH_0",
    "BIOS_SCRATCH_1",
    "BIOS_SCRATCH_2",
    "BIOS_SCRATCH_3",
    "BIOS_SCRATCH_4",
    "BIOS_SCRATCH_5",
    "BIOS_SCRATCH_6",
    "BIOS_SCRATCH_7",
]
GMUX_NAMES = ["ProbeSig", "0x10_DISP", "0x14_IRQ_EN", "0x16_IRQ_ST", "0x28_DDC", "0x40_EXT", "0x50_PWR", "0x74_BRIGHT"]
IOMMU_NAMES = [
    "IOMMU_0(IGPU) GSTS", "IOMMU_0(IGPU) RTADDR", "IOMMU_0(IGPU) FSTS",
    "IOMMU_1(ALL)  GSTS", "IOMMU_1(ALL)  RTADDR", "IOMMU_1(ALL)  FSTS",
]
EXTRA_NAMED_16 = [
    "SRBM_0x00CC", "SRBM_0x00CE", "VGA_HDP_0x0393", "VGA_0x0394",
    "BIF_0x0B8E", "MC_HUB_0x0CB2", "DCE_0x1A00", "DCE_0x1A01",
    "DCE_0x1A04", "DCE_0x1A05", "DCE_0x1A06", "DCE_0x1A07",
    "DCE_0x1A08", "DCE_0x1B9C", "VM_CTX_0x0528", "VM_CTX_0x0529",
]


def extra_name(idx: int) -> str:
    if idx < 32:
        return f"MC_VM[{0x0800 + idx:#06x}]"
    if idx < 44:
        return f"HDP[{0x0B00 + (idx - 32):#06x}]"
    return EXTRA_NAMED_16[idx - 44]


def reg_label(sec: str, idx: int) -> str:
    if sec in ("HostBridge", "Peg0", "AmdPci"):
        return f"{sec}[+{idx * 4:#04x}]"
    if sec == "Peg0Ecam":
        return f"Peg0Ecam[{ECAM_OFFS[idx]:#05x}]"
    if sec == "IgpuHdr":
        return f"Igpu[+{idx * 4:#04x}]"
    if sec == "IgpuAsls":
        return "Igpu[+0xFC ASLS]"
    if sec == "IgpuMmio":
        return IGPU_MMIO_NAMES[idx]
    if sec == "AmdAudio":
        return f"AmdAudio[+{AUD_OFFS[idx]:#04x}]"
    if sec == "AmdMmioCore":
        return AMD_CORE_NAMES[idx]
    if sec == "Gmux":
        return f"GMUX[{GMUX_NAMES[idx]}]"
    if sec == "Iommu":
        return IOMMU_NAMES[idx]
    if sec == "AmdExtra":
        return f"AmdExtra[{extra_name(idx)}]"
    return f"{sec}[{idx}]"


def parse_snap(buf: bytes) -> Dict[str, List[int]]:
    vals = struct.unpack(SNAP_FMT, buf)
    idx = 0
    out: Dict[str, List[int]] = {}
    fields = [
        ("HostBridge", 64), ("Peg0", 64), ("Peg0Ecam", 4),
        ("IgpuHdr", 16), ("IgpuAsls", 1), ("IgpuMmio", 4),
        ("AmdPci", 64), ("AmdAudio", 4), ("AmdMmioCore", 13),
        ("Gmux", 8), ("Iommu", 6), ("AmdExtra", 60),
    ]
    for name, count in fields:
        out[name] = list(vals[idx:idx + count])
        idx += count
    return out


def parse_m115_table(data: bytes) -> dict:
    if len(data) != 4096:
        raise ValueError(f"Expected 4096 bytes, got {len(data)}")
    hdr = struct.unpack_from(HDR_FMT, data, 0)
    sig, length, rev, csum, oem_id, oem_tid, oem_rev, creator_id, creator_rev = hdr
    if sig != b"M115":
        raise ValueError(f"Bad ACPI signature: {sig!r}")
    meta = struct.unpack_from(META_FMT, data, struct.calcsize(HDR_FMT))
    (magic, version, mode, flags, calls, retries, amd_bar_idx,
     gmux_ver, gmux_max_brt, gp_status, gp_val,
     ecam_base, amd_mmio_base, opregion_sig, vbt_sig, _res) = meta
    if magic != M115_MAGIC:
        raise ValueError(f"Bad Magic: {magic:#x}")
    off0 = TOTAL_HEADER
    return {
        "length": length,
        "checksum_ok": (sum(data) & 0xFF) == 0,
        "sum8": sum(data) & 0xFF,
        "version": version,
        "mode": mode,
        "mode_name": MODE_NAMES.get(mode, f"mode{mode}"),
        "flags": flags,
        "ebs_calls": calls,
        "ebs_retries": retries,
        "amd_bar_idx": amd_bar_idx,
        "amd_mmio_base": amd_mmio_base,
        "gmux_ver": gmux_ver,
        "gmux_max_brt": gmux_max_brt,
        "gp_status": gp_status,
        "gp_val": gp_val,
        "ecam_base": ecam_base,
        "opregion_sig": opregion_sig.split(b"\x00", 1)[0].decode("ascii", "replace"),
        "vbt_sig": vbt_sig.split(b"\x00", 1)[0].decode("ascii", "replace"),
        "BeforeEbs": parse_snap(data[off0:off0 + SNAP_SIZE]),
        "AfterEbs": parse_snap(data[off0 + SNAP_SIZE:off0 + 2 * SNAP_SIZE]),
        "PostAction": parse_snap(data[off0 + 2 * SNAP_SIZE:off0 + 3 * SNAP_SIZE]),
    }


def read_live_m115() -> bytes:
    k32 = ctypes.windll.kernel32
    sz = k32.GetSystemFirmwareTable(ACPI_PROVIDER, M115_SIG_ID, None, 0)
    if sz == 0:
        err = ctypes.GetLastError()
        raise RuntimeError(f"ACPI table 'M115' not found in Windows (GetLastError={err}). Boot via mbp115_ebs_xray.efi first.")
    buf = ctypes.create_string_buffer(sz)
    got = k32.GetSystemFirmwareTable(ACPI_PROVIDER, M115_SIG_ID, buf, sz)
    if got != sz:
        raise RuntimeError(f"GetSystemFirmwareTable short read ({got}/{sz})")
    return buf.raw


def decode_flags(flags: int) -> str:
    bits = [
        (0, "BEFORE_EBS"),
        (1, "AFTER_EBS"),
        (2, "POST_ACTION"),
        (3, "SETOS_CALLED"),
        (4, "IGPU_BARS_RESTORED"),
        (5, "D2EN_CHANGED"),
        (6, "FBLOC_WRITTEN"),
    ]
    on = [name for bit, name in bits if (flags >> bit) & 1]
    return "|".join(on) if on else "NONE"


def diff_snaps(a: Dict[str, List[int]], b: Dict[str, List[int]]) -> List[str]:
    lines: List[str] = []
    for sec in a:
        if sec not in b:
            continue
        va, vb = a[sec], b[sec]
        width = 16 if sec == "Iommu" else 8
        for i in range(min(len(va), len(vb))):
            if va[i] != vb[i]:
                lines.append(f"  {reg_label(sec, i):34s}: 0x{va[i]:0{width}X} -> 0x{vb[i]:0{width}X}")
    return lines


def query_pnp_display() -> str:
    ps = (
        "Get-PnpDevice -Class Display -ErrorAction SilentlyContinue | "
        "Select-Object Status, Problem, ProblemCode, FriendlyName, InstanceId | Format-Table -AutoSize | Out-String"
    )
    try:
        r = subprocess.run(["powershell", "-NoProfile", "-Command", ps], capture_output=True, text=True, timeout=15)
        return r.stdout.strip()
    except Exception as exc:
        return f"(PnP query failed: {exc})"


def format_report(t: dict, pnp_txt: str = "") -> str:
    out: List[str] = []
    out.append(f"=== MacBookPro11,5 M115 X-Ray Report ({t['mode_name']}) ===")
    out.append(f"Version={t['version']}  Mode={t['mode']}  Flags=0x{t['flags']:08X} [{decode_flags(t['flags'])}]")
    out.append(f"ChecksumOK={t['checksum_ok']} (sum8={t['sum8']})  EBS Calls={t['ebs_calls']}  Retries={t['ebs_retries']}")
    out.append(f"ECAM=0x{t['ecam_base']:08X}  AMD MMIO BAR{t['amd_bar_idx']}=0x{t['amd_mmio_base']:08X}")
    out.append(f"GMUX Ver=0x{t['gmux_ver']:08X}  MaxBrightness=0x{t['gmux_max_brt']:08X}")
    out.append(f"Apple NVRAM gpu-power-prefs: Status=0x{t['gp_status']:08X} Val=0x{t['gp_val']:08X}")
    out.append(f"OpRegionSig={t['opregion_sig']!r}  VbtSig={t['vbt_sig']!r}")

    b = t["BeforeEbs"]
    a = t["AfterEbs"]
    out.append("\n--- Key Registers (BeforeEbs -> AfterEbs) ---")
    out.append(f"  HostBridge +0x54 DEVEN : 0x{b['HostBridge'][0x54 // 4]:08X} -> 0x{a['HostBridge'][0x54 // 4]:08X}")
    out.append(f"  HostBridge +0x58 PAVPC : 0x{b['HostBridge'][0x58 // 4]:08X} -> 0x{a['HostBridge'][0x58 // 4]:08X}")
    out.append(f"  HostBridge +0x80 HB80  : 0x{b['HostBridge'][0x80 // 4]:08X} -> 0x{a['HostBridge'][0x80 // 4]:08X}")
    out.append(f"  00:02.0 VID:DID        : 0x{b['IgpuHdr'][0]:08X} -> 0x{a['IgpuHdr'][0]:08X}")
    out.append(f"  00:02.0 CMD            : 0x{b['IgpuHdr'][1]:08X} -> 0x{a['IgpuHdr'][1]:08X}")
    out.append(f"  00:02.0 BAR0 / BAR2    : 0x{b['IgpuHdr'][4]:08X} / 0x{b['IgpuHdr'][6]:08X} -> 0x{a['IgpuHdr'][4]:08X} / 0x{a['IgpuHdr'][6]:08X}")
    out.append(f"  00:02.0 ASLS (+0xFC)   : 0x{b['IgpuAsls'][0]:08X} -> 0x{a['IgpuAsls'][0]:08X}")
    out.append(f"  01:00.0 VID:DID / CMD  : 0x{b['AmdPci'][0]:08X} / 0x{b['AmdPci'][1]:08X} -> 0x{a['AmdPci'][0]:08X} / 0x{a['AmdPci'][1]:08X}")
    for i, nm in enumerate(AMD_CORE_NAMES[:5]):
        out.append(f"  AMD {nm:22s}: 0x{b['AmdMmioCore'][i]:08X} -> 0x{a['AmdMmioCore'][i]:08X}")
    for i, nm in enumerate(GMUX_NAMES):
        out.append(f"  GMUX {nm:13s}     : 0x{b['Gmux'][i]:08X} -> 0x{a['Gmux'][i]:08X}")
    for i, nm in enumerate(IOMMU_NAMES):
        out.append(f"  {nm:23s}: 0x{b['Iommu'][i]:016X} -> 0x{a['Iommu'][i]:016X}")

    out.append("\n--- ALL DIFFS: BeforeEbs -> AfterEbs ---")
    d1 = diff_snaps(b, a)
    out.extend(d1 if d1 else ["  (no differences)"])

    if t["flags"] & (1 << 2):
        out.append("\n--- ALL DIFFS: AfterEbs -> PostAction ---")
        d2 = diff_snaps(a, t["PostAction"])
        out.extend(d2 if d2 else ["  (no differences)"])

    if pnp_txt:
        out.append("\n--- Windows Live Display PnP ---")
        out.append(pnp_txt)

    return "\n".join(out)


def run_self_test() -> int:
    hdr = bytearray(struct.pack(HDR_FMT, b"M115", 4096, 1, 0, b"MBP115", b"EBSPROBE", 1, 0x45353131, 1))
    meta = struct.pack(
        META_FMT,
        M115_MAGIC, 1, 1, 0x03, 1, 0, 2, 0x03001D00, 0x03FF, 0, 0,
        0xE0000000, 0xB0000000, b"IntelGraphicsMem", b"$VBT HASWELL    ", b"\x00" * 4,
    )
    b_vals = [0] * 302 + [0] * 6
    b_vals[0x54 // 4] = 0x0000003F
    b_vals[64 + 64 + 4 + 16 + 1 + 4 + 64 + 4 + 3] = 0x007F0000  # MC_VM_FB_LOC
    snap_b = bytearray(struct.pack(SNAP_FMT, *b_vals))
    a_vals = list(b_vals)
    a_vals[0x54 // 4] = 0x0000000F
    a_vals[0x80 // 4] = 0x00000001
    a_vals[64 + 64 + 4 + 16 + 1 + 4 + 64 + 4 + 3] = 0xF47FF400
    snap_a = bytearray(struct.pack(SNAP_FMT, *a_vals))
    snap_p = bytearray(SNAP_SIZE)
    raw = bytearray(hdr + meta + snap_b + snap_a + snap_p + b"\x00" * (4096 - TOTAL_HEADER - 3 * SNAP_SIZE))
    raw[9] = (256 - (sum(raw) & 0xFF)) & 0xFF
    parsed = parse_m115_table(bytes(raw))
    assert parsed["checksum_ok"]
    assert parsed["opregion_sig"] == "IntelGraphicsMem"
    assert parsed["vbt_sig"] == "$VBT HASWELL    "
    diffs = diff_snaps(parsed["BeforeEbs"], parsed["AfterEbs"])
    assert len(diffs) == 3, f"Expected 3 diffs, got {len(diffs)}: {diffs}"
    print("Self-test PASSED (4096-byte M115 layout, checksum, and diff verified).")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--tag", default="")
    ap.add_argument("--diff", nargs=2, metavar=("BIN_A", "BIN_B"))
    ap.add_argument("--self-test", action="store_true")
    args = ap.parse_args()

    if args.self_test:
        return run_self_test()

    if args.diff:
        ta = parse_m115_table(open(args.diff[0], "rb").read())
        tb = parse_m115_table(open(args.diff[1], "rb").read())
        print(f"=== DIFF {os.path.basename(args.diff[0])} vs {os.path.basename(args.diff[1])} ===")
        print("--- BeforeEbs vs BeforeEbs ---")
        print("\n".join(diff_snaps(ta["BeforeEbs"], tb["BeforeEbs"])) or "  (identical)")
        print("--- AfterEbs vs AfterEbs ---")
        print("\n".join(diff_snaps(ta["AfterEbs"], tb["AfterEbs"])) or "  (identical)")
        return 0

    raw = read_live_m115()
    parsed = parse_m115_table(raw)
    pnp = query_pnp_display()
    rep = format_report(parsed, pnp)
    print(rep)

    repo_root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    out_dir = os.path.join(repo_root, "diag")
    os.makedirs(out_dir, exist_ok=True)
    ts = datetime.datetime.now().strftime("%Y%m%d-%H%M%S")
    suffix = f"_{args.tag}" if args.tag else ""
    stem = f"m115_{parsed['mode_name']}{suffix}_{ts}"
    bin_path = os.path.join(out_dir, f"{stem}.bin")
    txt_path = os.path.join(out_dir, f"{stem}.txt")
    with open(bin_path, "wb") as f:
        f.write(raw)
    with open(txt_path, "w", encoding="utf-8") as f:
        f.write(rep + "\n")
    print(f"\nSaved: {bin_path}")
    print(f"Saved: {txt_path}")
    return 0


if __name__ == "__main__":
    sys.exit(main())

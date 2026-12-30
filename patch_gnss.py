#!/usr/bin/env python3
"""
Binary patcher for AOSP x86_64 android.hardware.gnss@2.1-service:
  1. Replaces the hardcoded Googleplex (37.421998, -122.084000) double constants
     with target WGS-84 latitude/longitude.
  2. Patches getMockLocationV2_0 (vaddr 0xe670, file offset 0xd670) with 93 bytes
     of position-independent x86_64 machine code that invokes SYS_clock_gettime(CLOCK_REALTIME)
     and writes live UTC epoch milliseconds into GnssLocation.v1_0.timestamp ([rbx+0x38]).
     Without this patch, AOSP's hardcoded kMockTimestamp (1519930775453) causes GMS
     FusedLocationProvider to drop every GPS fix after the very first one.
"""
import struct
import sys


def main() -> None:
    if len(sys.argv) != 5:
        print("Usage: patch_gnss.py <pristine_hal> <output_hal> <lat> <lng>")
        sys.exit(1)

    src, dst, lat, lng = sys.argv[1], sys.argv[2], float(sys.argv[3]), float(sys.argv[4])
    raw = bytearray(open(src, "rb").read())

    # 1. Patch Googleplex lat/lng double constants
    for lo, hi, val in [(37.40, 37.45, lat), (-122.10, -122.05, lng)]:
        hits = [
            off
            for off in range(0, len(raw) - 8)
            if lo <= struct.unpack_from("<d", raw, off)[0] <= hi
        ]
        if not hits:
            raise RuntimeError(
                f"Googleplex double constant not found in {src} for range {lo}..{hi}"
            )
        for off in hits:
            struct.pack_into("<d", raw, off, val)
        print(f"Patched {len(hits)} offsets to {val}: {[hex(x) for x in hits]}")

    # 2. Inline-patch getMockLocationV2_0 @ file offset 0xd670 (vaddr 0xe670, 96 bytes available)
    expected_prologue = bytes.fromhex("534889fbe827210000")
    if raw[0xd670 : 0xd679] == expected_prologue:
        code = bytearray()
        code += b"\x53"                                               # push rbx
        code += b"\x48\x89\xfb"                                       # mov rbx, rdi
        code += b"\xe8" + struct.pack("<i", 0x107A0 - 0xE679)         # call elapsedRealtimeNano@plt
        code += b"\x48\x8d\x35" + struct.pack("<i", 0x5F20 - 0xE680)  # lea rsi, [rip + (0x5f20 - 0xe680)]
        code += b"\x48\x89\xdf"                                       # mov rdi, rbx
        code += b"\x6a\x08\x59"                                       # push 8; pop rcx
        code += b"\xf3\x48\xa5"                                       # rep movsq (64 bytes -> [rbx..rbx+0x3f])
        code += b"\x48\xc7\x43\x40\x03\x00\x00\x00"                   # mov qword ptr [rbx+0x40], 3
        code += b"\x48\x89\x43\x48"                                   # mov [rbx+0x48], rax (elapsedRealtimeNs)
        code += b"\x48\x83\xec\x10"                                   # sub rsp, 16
        code += b"\x31\xff"                                           # xor edi, edi (CLOCK_REALTIME = 0)
        code += b"\x48\x89\xe6"                                       # mov rsi, rsp
        code += b"\x31\xc0\xb0\xe4"                                   # xor eax, eax; mov al, 228 (SYS_clock_gettime)
        code += b"\x0f\x05"                                           # syscall
        code += b"\xb9\x40\x42\x0f\x00"                               # mov ecx, 1000000 (0xf4240)
        code += b"\x48\x89\x4b\x50"                                   # mov [rbx+0x50], rcx (timeUncertaintyNs)
        code += b"\x8b\x44\x24\x08"                                   # mov eax, [rsp+8] (tv_nsec)
        code += b"\x31\xd2"                                           # xor edx, edx
        code += b"\xf7\xf1"                                           # div ecx (eax = tv_nsec / 1000000)
        code += b"\x48\x69\x14\x24\xe8\x03\x00\x00"                   # imul rdx, [rsp], 1000 (tv_sec * 1000)
        code += b"\x48\x01\xd0"                                       # add rax, rdx (UTC epoch ms)
        code += b"\x48\x89\x43\x38"                                   # mov [rbx+0x38], rax (GnssLocation.timestamp)
        code += b"\x48\x83\xc4\x10"                                   # add rsp, 16
        code += b"\x48\x89\xd8"                                       # mov rax, rbx
        code += b"\x5b\xc3"                                           # pop rbx; ret
        assert len(code) <= 96
        code += b"\xcc" * (96 - len(code))
        raw[0xd670 : 0xd670 + 96] = code
        print("Patched getMockLocationV2_0 @ 0xd670 with live CLOCK_REALTIME UTC ms timestamp")
    else:
        print(
            "WARNING: Prologue at 0xd670 did not match expected redroid:11.0.0 x86_64 GNSS 2.1 HAL; "
            "live-timestamp patch skipped."
        )

    open(dst, "wb").write(raw)


if __name__ == "__main__":
    main()

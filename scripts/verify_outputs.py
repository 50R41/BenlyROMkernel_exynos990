#!/usr/bin/env python3
"""Hard verification gate for c2s kernel build outputs.

Checks the flashable ZIP and boot.img produced by build.sh:
- exactly one ZIP in build/out/c2s, containing files/boot.img + files/dtbo.img
- boot.img is a valid Android boot image header v2, page size 2048
  (values pinned by build.sh: HEADER_VERSION=2, PAGESIZE=2048)
- kernel/ramdisk sizes inside the header are non-zero and sane
- boot.img total size is sane for a c2s boot partition payload
- dtbo.img exists and is non-empty

Exits non-zero on any failure so CI stops before packaging/release.
Usage: verify_outputs.py [build/out/c2s]
"""
import struct
import sys
import zipfile
from pathlib import Path

EXPECTED_HEADER_VERSION = 2
EXPECTED_PAGE_SIZE = 2048
MIN_BOOT_BYTES = 10 * 1024 * 1024
MAX_BOOT_BYTES = 100 * 1024 * 1024


def fail(msg: str) -> None:
    print(f"::error::{msg}")
    sys.exit(1)


def main() -> None:
    out = Path(sys.argv[1] if len(sys.argv) > 1 else "build/out/c2s")
    if not out.is_dir():
        fail(f"output dir not found: {out}")

    zips = sorted(out.glob("*.zip"))
    if len(zips) != 1:
        fail(f"expected exactly 1 flashable zip in {out}, found {len(zips)}: {zips}")
    zpath = zips[0]
    print(f"zip: {zpath.name} ({zpath.stat().st_size} bytes)")

    with zipfile.ZipFile(zpath) as z:
        names = z.namelist()
        for required in ("files/boot.img", "files/dtbo.img"):
            if required not in names:
                fail(f"{required} missing from zip; contents: {names}")
        boot = z.read("files/boot.img")
        dtbo = z.read("files/dtbo.img")

    if len(dtbo) == 0:
        fail("dtbo.img is empty")
    print(f"dtbo.img: {len(dtbo)} bytes")

    if not (MIN_BOOT_BYTES <= len(boot) <= MAX_BOOT_BYTES):
        fail(f"boot.img size {len(boot)} outside sane range "
             f"[{MIN_BOOT_BYTES}, {MAX_BOOT_BYTES}]")
    if boot[:8] != b"ANDROID!":
        fail(f"boot.img bad magic: {boot[:8]!r}")

    # Boot header v2 layout (all little-endian u32 after the 8-byte magic):
    # kernel_size@8, kernel_addr@12, ramdisk_size@16, ramdisk_addr@20,
    # second_size@24, second_addr@28, tags_addr@32, page_size@36,
    # header_version@40, os_version@44
    kernel_size, = struct.unpack_from("<I", boot, 8)
    ramdisk_size, = struct.unpack_from("<I", boot, 16)
    page_size, = struct.unpack_from("<I", boot, 36)
    header_version, = struct.unpack_from("<I", boot, 40)

    if header_version != EXPECTED_HEADER_VERSION:
        fail(f"boot header_version {header_version} != {EXPECTED_HEADER_VERSION}")
    if page_size != EXPECTED_PAGE_SIZE:
        fail(f"boot page_size {page_size} != {EXPECTED_PAGE_SIZE}")
    if kernel_size == 0 or ramdisk_size == 0:
        fail(f"zero kernel/ramdisk size: kernel={kernel_size} ramdisk={ramdisk_size}")
    if kernel_size + ramdisk_size > len(boot):
        fail("kernel+ramdisk larger than boot.img itself")

    print(f"boot.img: {len(boot)} bytes, header v{header_version}, "
          f"page {page_size}, kernel {kernel_size}, ramdisk {ramdisk_size}")
    print("verify_outputs: OK")


if __name__ == "__main__":
    main()

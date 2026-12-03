#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Tambalan wajib untuk source kernel Samsung Galaxy A50s (4.14.113).

Tanpa tambalan #1 (init/initramfs.c) root Magisk TIDAK akan pernah aktif,
karena bootloader Samsung mengirim parameter `skip_initramfs` dan kernel
membuang seluruh initramfs.

Semua tambalan idempotent: aman dijalankan berulang kali.

Pemakaian:
    python3 apply_patches.py /root/a50s-kernel
"""

import os
import re
import sys


def fail(msg):
    print("GAGAL : " + msg)
    sys.exit(1)


def load(path):
    if not os.path.isfile(path):
        fail("file tidak ditemukan: " + path)
    with open(path, "r", encoding="utf-8", errors="surrogateescape") as f:
        return f.read()


def save(path, text):
    with open(path, "w", encoding="utf-8", errors="surrogateescape", newline="") as f:
        f.write(text)


def expect(text, needle, path):
    if needle not in text:
        fail("isi file tidak seperti yang diharapkan: " + path)


def main():
    if len(sys.argv) < 2:
        fail("pemakaian: python3 apply_patches.py <folder-kernel>")

    k = os.path.abspath(sys.argv[1])
    if not os.path.isdir(k):
        fail("folder kernel tidak ada: " + k)

    print("== Folder kernel: %s" % k)

    # ------------------------------------------------------------------
    # 1. INTI PERBAIKAN
    #    Samsung melewati initramfs bila cmdline memuat `skip_initramfs`.
    #    Kita hanya melewatinya bila kernel memang tidak punya initramfs.
    # ------------------------------------------------------------------
    p = os.path.join(k, "init", "initramfs.c")
    s = load(p)
    old = "\tif (do_skip_initramfs) {"
    new = "\tif (do_skip_initramfs && !__initramfs_size) {"
    if new in s:
        print("[ok] 1/4 init/initramfs.c         : sudah ditambal")
    else:
        expect(s, old, p)
        expect(s, "unpack_to_rootfs(__initramfs_start, __initramfs_size)", p)
        save(p, s.replace(old, new, 1))
        print("[ok] 1/4 init/initramfs.c         : initramfs tertanam tetap dijalankan")

    # ------------------------------------------------------------------
    # 2. SELinux classmap: glibc modern punya AF_XDP/AF_MCTP (PF_MAX 46).
    #    Hanya guard yang dinaikkan; daftar kelas SELinux TIDAK diubah.
    # ------------------------------------------------------------------
    p = os.path.join(k, "security", "selinux", "include", "classmap.h")
    s = load(p)
    if "#if PF_MAX > 46" in s:
        print("[ok] 2/4 classmap.h               : sudah ditambal")
    else:
        s2, n = re.subn(r"#if PF_MAX > \d+", "#if PF_MAX > 46", s, count=1)
        if n == 0:
            fail("pola '#if PF_MAX > <angka>' tidak ditemukan di " + p)
        save(p, s2)
        print("[ok] 2/4 classmap.h               : batas PF_MAX 44 -> 46")

    # ------------------------------------------------------------------
    # 3. dtc lexer: GCC 10+ memakai -fno-common, definisi ganda yylloc
    #    membuat link gagal. Diubah menjadi extern.
    # ------------------------------------------------------------------
    p = os.path.join(k, "scripts", "dtc", "dtc-lexer.l")
    s = load(p)
    if "extern YYLTYPE yylloc;" in s:
        print("[ok] 3/4 scripts/dtc/dtc-lexer.l   : sudah ditambal")
    else:
        expect(s, "YYLTYPE yylloc;", p)
        save(p, s.replace("YYLTYPE yylloc;", "extern YYLTYPE yylloc;", 1))
        print("[ok] 3/4 scripts/dtc/dtc-lexer.l   : yylloc -> extern")

    # ------------------------------------------------------------------
    # 4. tzdev: .incbin memakai KBUILD_SRC yang kosong pada build in-tree,
    #    sehingga jalur file menjadi "/drivers/...". Diganti path absolut.
    # ------------------------------------------------------------------
    p = os.path.join(k, "drivers", "misc", "tzdev", "tz_deploy_tzar.c")
    s = load(p)
    target = os.path.join(k, "drivers", "misc", "tzdev", "startup.tzar")
    target = target.replace("\\", "/")
    if target in s:
        print("[ok] 4/4 tz_deploy_tzar.c         : sudah ditambal")
    else:
        lines = s.split("\n")
        done = False
        for i, line in enumerate(lines):
            if ".incbin" in line and "startup.tzar" in line:
                indent = line[: len(line) - len(line.lstrip())]
                lines[i] = '%s".incbin \\"%s\\"\\n"' % (indent, target)
                done = True
                break
        if not done:
            fail("baris .incbin startup.tzar tidak ditemukan di " + p)
        save(p, "\n".join(lines))
        print("[ok] 4/4 tz_deploy_tzar.c         : .incbin -> %s" % target)

    print("== Selesai. Semua tambalan terpasang.")


if __name__ == "__main__":
    main()

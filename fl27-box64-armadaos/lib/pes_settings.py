#!/usr/bin/env python3
"""
Read / edit settings.dat of eFootball PES 2021 (and mods based on it, e.g.
Football Life) without Settings.exe. EXPERIMENTAL.

Files: Documents/KONAMI/eFootball PES 2021 SEASON UPDATE/settings.dat (PES 2021)
       Documents/SPGAME/Football Life/settings.dat              (FL27)
Known layout (little-endian, verified on a 612-byte file):
    0x00  "WECF"          file signature
    0x04  u32             (format version? 0x6B)
    0x08  u32             (unknown, 0x272)
    0x0C  u32  width      e.g. 1280
    0x10  u32  height     e.g. 720
    0x14  u32             unknown (2 in the sample - display mode? quality?)
    0x34  ...             keyboard key bindings (scan codes)

Usage:
    pes_settings.py show settings.dat
    pes_settings.py set  settings.dat 1920x1080      (backup: settings.dat.bak)
"""
import shutil
import struct
import sys

SIG = b"WECF"
OFF_W, OFF_H, OFF_X = 0x0C, 0x10, 0x14


def load(path):
    data = bytearray(open(path, "rb").read())
    if data[:4] != SIG:
        sys.exit("Not a PES 2021 settings.dat (missing WECF signature): %s" % path)
    return data


def u32(data, off):
    return struct.unpack_from("<I", data, off)[0]


def show(path):
    d = load(path)
    print("File      : %s (%d bytes)" % (path, len(d)))
    print("Resolution: %d x %d" % (u32(d, OFF_W), u32(d, OFF_H)))


def set_res(path, res):
    try:
        w, h = (int(v) for v in res.lower().split("x"))
    except ValueError:
        sys.exit("Resolution must look like 1920x1080")
    if not (320 <= w <= 7680 and 240 <= h <= 4320):
        sys.exit("Resolution out of range: %s" % res)
    d = load(path)
    old = (u32(d, OFF_W), u32(d, OFF_H))
    shutil.copy2(path, path + ".bak")
    struct.pack_into("<II", d, OFF_W, w, h)
    open(path, "wb").write(d)
    print("Resolution changed: %dx%d -> %dx%d (backup: %s.bak)" % (old + (w, h, path)))


if __name__ == "__main__":
    if len(sys.argv) == 3 and sys.argv[1] == "show":
        show(sys.argv[2])
    elif len(sys.argv) == 4 and sys.argv[1] == "set":
        set_res(sys.argv[2], sys.argv[3])
    else:
        print(__doc__)
        sys.exit(1)

#!/usr/bin/env python3
"""
Add (or replace) a "non-Steam game" shortcut in Steam and install its artwork.

Steam stores non-Steam shortcuts in a binary VDF file:
    <steam>/userdata/<user-id>/config/shortcuts.vdf
and custom artwork in:
    <steam>/userdata/<user-id>/config/grid/<appid>{p,,_hero,_logo}.<ext>

The shortcut's appid is computed the same way Steam ROM Manager does
(crc32(exe + name) | 0x80000000), so running this again updates the same
entry instead of creating duplicates. Steam must be CLOSED while this runs.

Usage:
  steam_shortcut.py --steam-dir DIR --name NAME --exe PATH --start-dir DIR
                    [--icon FILE] [--portrait FILE] [--wide FILE]
                    [--hero FILE] [--logo FILE]
  steam_shortcut.py --steam-dir DIR --name NAME --remove
      removes the shortcut with that name and its images.
  steam_shortcut.py --steam-dir DIR --name NAME --art-only [images as above]
      only replaces the images (and icon) of an EXISTING shortcut with that
      name; its program, options and play time stay as they are.
"""
import argparse
import os
import shutil
import struct
import sys
import zlib

# ---- minimal binary VDF reader / writer ---------------------------------
T_MAP, T_STR, T_INT, T_FLOAT, T_PTR, T_WSTR, T_COLOR, T_INT64, T_END = (
    0, 1, 2, 3, 4, 5, 6, 7, 8)


def _read_cstr(data, pos):
    end = data.index(b"\x00", pos)
    return data[pos:end].decode("utf-8", "replace"), end + 1


def _parse_map(data, pos):
    result = []          # list of (key, type, value) keeps the original order
    while True:
        t = data[pos]
        pos += 1
        if t == T_END:
            return result, pos
        key, pos = _read_cstr(data, pos)
        if t == T_MAP:
            val, pos = _parse_map(data, pos)
        elif t == T_STR:
            val, pos = _read_cstr(data, pos)
        elif t in (T_INT, T_FLOAT, T_PTR, T_COLOR):
            val = data[pos:pos + 4]
            pos += 4
        elif t == T_INT64:
            val = data[pos:pos + 8]
            pos += 8
        else:
            raise ValueError("unsupported VDF type %d" % t)
        result.append((key, t, val))


def _dump_map(items):
    out = bytearray()
    for key, t, val in items:
        out.append(t)
        out += key.encode("utf-8") + b"\x00"
        if t == T_MAP:
            out += _dump_map(val)
        elif t == T_STR:
            out += val.encode("utf-8") + b"\x00"
        elif t == T_INT and isinstance(val, int):
            out += struct.pack("<i", val)
        else:
            out += val          # raw bytes kept from the original file
    out.append(T_END)
    return bytes(out)


def load_shortcuts(path):
    if not os.path.exists(path) or os.path.getsize(path) == 0:
        return []
    data = open(path, "rb").read()
    root, _ = _parse_map(data, 0)
    for key, t, val in root:
        if key.lower() == "shortcuts" and t == T_MAP:
            return val
    return []


def save_shortcuts(path, entries):
    # renumber entries "0", "1", ... as Steam expects
    renumbered = [(str(i), T_MAP, e[2]) for i, e in enumerate(entries)]
    data = _dump_map([("shortcuts", T_MAP, renumbered)])
    tmp = path + ".tmp"
    with open(tmp, "wb") as f:
        f.write(data)
    os.replace(tmp, path)


def field(entry_items, name):
    for key, t, val in entry_items:
        if key.lower() == name.lower():
            return val
    return None


def entry_appid(items, name):
    raw = field(items, "appid")
    if isinstance(raw, int):
        return raw & 0xFFFFFFFF
    if raw:
        return struct.unpack("<I", raw[:4])[0]
    exe_old = field(items, "Exe") or ""
    return (zlib.crc32((exe_old + name).encode("utf-8")) & 0xFFFFFFFF) | 0x80000000


# ---- main -----------------------------------------------------------------
def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--steam-dir", required=True)
    ap.add_argument("--name", required=True)
    ap.add_argument("--exe", default="")
    ap.add_argument("--start-dir", default="")
    ap.add_argument("--art-only", action="store_true")
    ap.add_argument("--remove", action="store_true")
    ap.add_argument("--icon", default="")
    ap.add_argument("--portrait", default="")
    ap.add_argument("--wide", default="")
    ap.add_argument("--hero", default="")
    ap.add_argument("--logo", default="")
    a = ap.parse_args()
    if not (a.art_only or a.remove) and not (a.exe and a.start_dir):
        ap.error("--exe and --start-dir are required (or use --art-only)")

    exe_q = '"%s"' % a.exe
    start_q = '"%s"' % a.start_dir
    appid = (zlib.crc32((exe_q + a.name).encode("utf-8")) & 0xFFFFFFFF) | 0x80000000
    appid_signed = struct.unpack("<i", struct.pack("<I", appid))[0]

    userdata = os.path.join(a.steam_dir, "userdata")
    users = [u for u in os.listdir(userdata)
             if u.isdigit() and u != "0" and os.path.isdir(os.path.join(userdata, u))]
    if not users:
        print("No Steam user found in %s - start Steam and log in once, then retry." % userdata)
        return 1

    new_entry = [
        ("appid", T_INT, appid_signed),
        ("AppName", T_STR, a.name),
        ("Exe", T_STR, exe_q),
        ("StartDir", T_STR, start_q),
        ("icon", T_STR, a.icon),
        ("ShortcutPath", T_STR, ""),
        ("LaunchOptions", T_STR, ""),
        ("IsHidden", T_INT, 0),
        ("AllowDesktopConfig", T_INT, 1),
        ("AllowOverlay", T_INT, 1),
        ("OpenVR", T_INT, 0),
        ("Devkit", T_INT, 0),
        ("DevkitGameID", T_STR, ""),
        ("DevkitOverrideAppID", T_INT, 0),
        ("LastPlayTime", T_INT, 0),
        ("FlatpakAppID", T_STR, ""),
        ("tags", T_MAP, []),
    ]

    art = {"p": a.portrait, "": a.wide, "_hero": a.hero, "_logo": a.logo}

    found_any = False
    for user in users:
        cfg = os.path.join(userdata, user, "config")
        os.makedirs(cfg, exist_ok=True)
        vdf = os.path.join(cfg, "shortcuts.vdf")
        if os.path.exists(vdf):
            shutil.copy2(vdf, vdf + ".fl27-backup")
        entries = load_shortcuts(vdf)
        if a.remove:
            gone = [e for e in entries if (field(e[2], "AppName") or "").lower() == a.name.lower()]
            if not gone:
                continue
            found_any = True
            for e in gone:
                appid = entry_appid(e[2], a.name)
                for f in os.listdir(os.path.join(cfg, "grid")) if os.path.isdir(os.path.join(cfg, "grid")) else []:
                    if f.startswith(str(appid)):
                        os.remove(os.path.join(cfg, "grid", f))
            save_shortcuts(vdf, [e for e in entries if e not in gone])
            print("    [ OK ] Steam user %s: shortcut '%s' removed" % (user, a.name))
            continue
        if a.art_only:
            match = [e for e in entries if field(e[2], "AppName") == a.name]
            if not match:
                continue
            found_any = True
            items = match[0][2]
            appid = entry_appid(items, a.name)
            if a.icon:
                for i, (k, t, v) in enumerate(items):
                    if k.lower() == "icon":
                        items[i] = (k, T_STR, a.icon)
                save_shortcuts(vdf, entries)
            print("    [ OK ] Steam user %s: found shortcut '%s' (appid %d)" % (user, a.name, appid))
            install_art(cfg, appid, art, user)
            continue
        # drop older copies of the same shortcut (same name)
        entries = [e for e in entries if field(e[2], "AppName") != a.name]
        entries.append(("x", T_MAP, new_entry))
        save_shortcuts(vdf, entries)
        print("    [ OK ] Steam user %s: shortcut '%s' saved (appid %d)" % (user, a.name, appid))
        install_art(cfg, appid, art, user)
    if (a.art_only or a.remove) and not found_any:
        print("No shortcut named '%s' found in Steam." % a.name)
        return 1
    return 0


def install_art(cfg, appid, art, user):
        grid = os.path.join(cfg, "grid")
        os.makedirs(grid, exist_ok=True)
        for suffix, src in art.items():
            if not src or not os.path.isfile(src):
                continue
            ext = os.path.splitext(src)[1].lower() or ".png"
            # remove older images of this slot with another extension
            for old_ext in (".png", ".jpg", ".jpeg", ".webp"):
                old = os.path.join(grid, "%d%s%s" % (appid, suffix, old_ext))
                if os.path.exists(old):
                    os.remove(old)
            shutil.copy2(src, os.path.join(grid, "%d%s%s" % (appid, suffix, ext)))
        n = sum(1 for s in art.values() if s and os.path.isfile(s))
        if n:
            print("    [ OK ] Steam user %s: %d artwork image(s) installed" % (user, n))


if __name__ == "__main__":
    sys.exit(main())

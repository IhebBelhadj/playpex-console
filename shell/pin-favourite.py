#!/usr/bin/env python3
"""Put apps first, in order, in Plasma Bigscreen's favourites.

Bigscreen keeps them in ~/.config/bigscreen-favs, one group per tile in order:
[Favs][0], [Favs][1]… with the fields its FavsManager writes (storageId,
entryPath = the Exec line, desktopPath, name, comment, icon, categories,
startupNotify). The apps given come first, in the order given; the other
favourites are kept after them.

    pin-favourite.py <path to bigscreen-favs> <app.desktop>...
"""
import configparser
import os
import re
import sys

FIELDS = ["storageId", "entryPath", "desktopPath", "name", "comment", "icon", "categories", "startupNotify"]
GROUP = re.compile(r"^\[Favs\]\[(\d+)\]$")


def favourite(desktop_path):
    """A favourite's fields from its .desktop file."""
    parser = configparser.ConfigParser(interpolation=None, strict=False)
    parser.optionxform = str
    parser.read(desktop_path, encoding="utf-8")
    entry = parser["Desktop Entry"]
    return {
        "storageId": os.path.basename(desktop_path),
        "entryPath": entry.get("Exec", ""),
        "desktopPath": desktop_path,
        "name": entry.get("Name", ""),
        "comment": entry.get("Comment", ""),
        "icon": entry.get("Icon", ""),
        "categories": ",".join(c for c in entry.get("Categories", "").split(";") if c),
        "startupNotify": entry.get("StartupNotify", "true"),
    }


def read(path):
    """The favourites in order, and any other groups' lines (kept as they are)."""
    favs, other, current = {}, [], None
    if not os.path.exists(path):
        return [], []
    with open(path, encoding="utf-8") as f:
        for raw in f:
            line = raw.rstrip("\n")
            if line.startswith("["):
                m = GROUP.match(line)
                current = favs.setdefault(int(m.group(1)), {}) if m else None
                if current is None and line != "[Favs]":
                    other.append(line)
                    current = other  # lines of a foreign group
                continue
            if current is other:
                other.append(line)
            elif isinstance(current, dict) and "=" in line:
                key, value = line.split("=", 1)
                current[key] = value
    return [favs[i] for i in sorted(favs)], other


def main():
    path, desktops = sys.argv[1], sys.argv[2:]
    pinned = [favourite(d) for d in desktops]
    ids = {p["storageId"] for p in pinned}
    favs, other = read(path)
    favs = pinned + [f for f in favs if f.get("storageId") not in ids]
    out = list(other)
    if other and other[-1] != "":
        out.append("")
    for i, fav in enumerate(favs):
        out.append(f"[Favs][{i}]")
        for key in FIELDS + [k for k in fav if k not in FIELDS]:
            if key in fav:
                out.append(f"{key}={fav[key]}")
        out.append("")
    tmp = path + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        f.write("\n".join(out))
    os.replace(tmp, path)
    print("favourites: " + ", ".join(f.get("name", "?") for f in favs))


if __name__ == "__main__":
    main()

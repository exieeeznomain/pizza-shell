"""Match installed apps locally against complete MacTahoe and WhiteSur archives."""
import hashlib
import io
import zipfile
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tarfile

from dock_catalog import write, PACKS, render

BRANCHES = dict(zip(PACKS, ("main", "master", "master")))
ALIASES = {"ski": "file-manager", "files": "file-manager", "missioncenter": "utilities-system-monitor"}


def build_index(path, art, links):
    index = path.with_suffix(".zip")
    if index.exists() and index.stat().st_mtime_ns >= path.stat().st_mtime_ns:
        return
    records = {}
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w", zipfile.ZIP_DEFLATED, compresslevel=1) as out:
        for name, svg in art.items():
            key = "online-" + hashlib.sha256(svg).hexdigest()
            if key not in records:
                out.writestr(key, svg)
                records[key] = dict(key=key, name=name, aliases=[], style=path.name.split(".")[0])
            else:
                records[key]["aliases"].append(name)
        names = {name: "online-" + hashlib.sha256(svg).hexdigest() for name, svg in art.items()}
        for name, target in links.items():
            if target in names:
                records[names[target]]["aliases"].append(name)
        out.writestr("index.json", json.dumps(list(records.values())))
    write(index, buf.getvalue())


def read_pack(path):
    art, links = {}, {}
    # Read SVG bytes only. Never extract paths, links or scripts from the archive.
    with tarfile.open(path, "r:gz") as archive:
        for item in archive:
            parts = item.name.split("/")
            if len(parts) != 5 or parts[2:4] != ["apps", "scalable"] or not parts[-1].endswith(".svg"):
                continue
            key = parts[-1][:-4].lower()
            if item.issym():
                links[key] = Path(item.linkname).stem.lower()
            elif item.isfile() and item.size < 2_000_000:
                art[key] = archive.extractfile(item).read()
    if not art:
        raise ValueError("Empty pack")
    build_index(path, art, links)
    for name, target in links.items():
        for _ in range(8):
            if target in art:
                art.setdefault(name, art[target])
                break
            if target not in links:
                break
            target = links[target]
    return art


def match(pack, apps, dest):
    matches = {}
    for app in apps:
        for candidate in app["names"]:
            key = Path(candidate).name.lower()
            data = pack.get(key) or pack.get(key.removesuffix(".desktop")) or pack.get(ALIASES.get(key))
            if not data:
                continue
            tag = "online-" + hashlib.sha256(data).hexdigest()
            target = dest / (tag + ".png")
            if not target.exists():
                try:
                    png = render(data)
                except (subprocess.CalledProcessError, subprocess.TimeoutExpired):
                    continue
                write(target, png)
            matches[app["key"]] = tag
            break
    return matches


def main(cache, state, mode):
    apps = json.loads(sys.stdin.readline())
    if not shutil.which("rsvg-convert"):
        raise SystemExit(2)
    for name, branch in BRANCHES.items():
        path = Path(cache) / "dock-icons" / (name + ".tar.gz")
        offline = False
        if mode == "refresh" or not path.exists():
            repo = "McMojave-circle" if name == "McMojave" else name + "-icon-theme"
            url = f"https://codeload.github.com/vinceliuice/{repo}/tar.gz/refs/heads/{branch}"
            try:
                archive = subprocess.check_output(["curl", "-q", "-fsS", "--max-time", "65",
                                                   "--max-filesize", "50000000", url])
                if archive.startswith(b"\x1f\x8b"):
                    write(path, archive)
            except subprocess.CalledProcessError:
                offline = True
        try:
            pack = read_pack(path)
        except (OSError, tarfile.TarError, ValueError):
            print(json.dumps({"name": name, "error": True}), flush=True)
            continue
        matches = match(pack, apps, Path(state) / "dock-icons")
        print(json.dumps({"name": name, "matches": matches, "offline": offline}), flush=True)


if __name__ == "__main__":
    main(*sys.argv[1:])

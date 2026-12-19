"""Search local icon packs and BobJoeRules, rasterizing only the requested page."""
import concurrent.futures
import hashlib
import json
import os
import re
import struct
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path
from urllib.parse import quote

SITE = "https://appicons.bobjoerules.com"


PACKS = ("MacTahoe", "WhiteSur", "McMojave")


def render(data):
    return subprocess.run(["rsvg-convert", "-w", "256", "-h", "256", "-a"],
                          input=data, stdout=subprocess.PIPE, check=True, timeout=6).stdout


def fetch(path, limit):
    return subprocess.check_output(["curl", "-q", "-fsS", "--max-time", "14",
                                    "--max-filesize", str(limit), SITE + quote(path)])


def write(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as f:
        f.write(data)
    os.replace(f.name, path)


def parse(raw):
    entries = {}
    for row in json.loads(raw):
        path = row["png"]
        if not re.fullmatch(r"/icons/png-\d+/[^/\\]+\.png", path):
            continue
        key = "online-" + hashlib.sha256(path.encode()).hexdigest()
        entries[key] = dict(key=key, path=path, name=row["name"], style=row["style"],
                            version=str(row.get("version", "")))
    if not entries:
        raise ValueError("No icons")
    return entries


def main(action, cache_dir, state_dir, *keys):
    cache = Path(cache_dir) / "dock-icons"
    index = cache / "icons.json"
    entries = {}
    offline = False
    if action == "index":
        try:
            raw = fetch("/icons.json", 4_000_000)
            entries = parse(raw)
            write(index, raw)
        except (OSError, subprocess.SubprocessError, ValueError, KeyError, TypeError):
            offline = True
    if not entries and index.exists():
        entries = parse(index.read_bytes())
    for pack in PACKS:
        archive = cache / (pack + ".tar.zip")
        if not archive.exists():
            continue
        with zipfile.ZipFile(archive) as z:
            for row in json.loads(z.read("index.json")):
                primary = entries.setdefault(row["key"], row)
                if primary is not row:
                    primary.setdefault("also", []).append(pack)
                    primary["aliases"] = sorted(set(primary["aliases"] + row["aliases"] + [row["name"]]))
    if action in ("index", "cached"):
        print(json.dumps(dict(items=list(entries.values()), offline=offline)))
        return

    def download(key):
        entry = entries[key]
        path = cache / (key + ".png")
        if not path.exists():
            if "path" in entry:
                data = fetch(entry["path"], 12_000_000)
            else:
                with zipfile.ZipFile(cache / (entry["style"] + ".tar.zip")) as z:
                    data = render(z.read(key))
            if not data.startswith(b"\x89PNG\r\n\x1a\n") or len(data) < 32:
                raise ValueError("Expected PNG")
            if max(struct.unpack(">II", data[16:24])) > 4096:
                raise ValueError("Oversized icon")
            write(path, data)
        return path

    if action == "preview":
        with concurrent.futures.ThreadPoolExecutor(4) as pool:
            jobs = {pool.submit(download, key): key for key in keys[:12]}
            for job in concurrent.futures.as_completed(jobs):
                print(json.dumps(dict(key=jobs[job], ready=not job.exception())), flush=True)
    elif action == "install":
        path = download(keys[0])
        write(Path(state_dir) / "dock-icons" / path.name, path.read_bytes())
    else:
        raise ValueError("Unknown action")


if __name__ == "__main__":
    main(*sys.argv[1:])

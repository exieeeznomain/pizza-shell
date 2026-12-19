"""Change only the shortcut token of one existing Niri binding."""
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path


def edit(path, line_number, expected, combo):
    path = Path(path)
    original = path.read_bytes()
    lines = original.decode().splitlines(keepends=True)
    if not 0 <= line_number < len(lines) or lines[line_number].rstrip("\r\n") != expected:
        return 2
    match = re.match(r'(\s*)([a-zA-Z0-9_+]+)(?=\s|\{)', expected)
    if not match or not re.fullmatch(r'[A-Za-z0-9_]+(?:\+[A-Za-z0-9_]+)*', combo):
        return 3
    lines[line_number] = match[1] + combo + lines[line_number][match.end():]
    root = path.parent.parent
    # Validate the complete config without ever loading invalid bindings into Niri.
    with tempfile.TemporaryDirectory(dir=path.parent) as tmp:
        candidate = Path(tmp) / path.name
        candidate.write_bytes(''.join(lines).encode())
        shutil.copymode(path, candidate)
        config = (root / 'config.kdl').read_text()
        include = '"config/keybinds.kdl"'
        if include not in config:
            return 4
        with tempfile.NamedTemporaryFile(dir=root, suffix='.kdl', mode='w') as test:
            test.write(config.replace(include, '"' + str(candidate.relative_to(root)) + '"'))
            test.flush()
            if subprocess.run(['niri', 'validate', '-c', test.name], timeout=8).returncode:
                return 3
        if path.read_bytes() != original or path.is_symlink():
            return 2
        backup = Path(tmp) / 'backup'
        backup.write_bytes(original)
        shutil.copymode(path, backup)
        os.replace(backup, path.with_suffix('.kdl.bak'))
        os.replace(candidate, path)
    return 0


if __name__ == '__main__':
    sys.exit(edit(sys.argv[1], int(sys.argv[2]), sys.argv[3], sys.argv[4]))

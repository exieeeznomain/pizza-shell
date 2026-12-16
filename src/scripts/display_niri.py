"""Preview Niri output changes and save only confirmed settings."""
import fcntl
import json
import os
from pathlib import Path
import re
import select
import subprocess
import sys
import tempfile

CONFIG = Path(os.getenv("XDG_CONFIG_HOME") or Path.home() / ".config") / "niri/config/output.kdl"
BLOCK = re.compile(r'(?m)^([ \t]*)output\s+"([^"]+)"[ \t]*\{[ \t]*\n([^{}]*?)^\1\}')
ROTATIONS = {"Normal": "normal", "_90": "90", "_180": "180", "_270": "270",
             "Flipped": "flipped", "Flipped90": "flipped-90",
             "Flipped180": "flipped-180", "Flipped270": "flipped-270"}


def niri(*args):
    return subprocess.run(["niri", "msg", *map(str, args)], capture_output=True,
                          text=True, check=True, timeout=3).stdout


def outputs():
    return json.loads(niri("-j", "outputs"))


def primary(text):
    return next((m[2] for m in BLOCK.finditer(text)
                 if re.search(r"(?m)^\s*focus-at-startup\b", m[3])), "")


def mode(m):
    return f'{m["width"]}x{m["height"]}@{m["refresh_rate"]/1000:.3f}'


def patch(text, changes):
    # Edit only requested nodes in the shell's per-connector KDL blocks.
    missing = set(changes)
    def replace(m):
        name = m[2]
        if name not in changes:
            return m[0]
        missing.discard(name)
        body = m[3]
        for key, value in changes[name].items():
            pattern = rf"(?m)^[ \t]*{key}(?=[ \t\n]|$)[^\n]*\n"
            body = re.sub(pattern, "", body)
            if value is not None:
                body += m[1] + "    " + value + "\n"
        return m[0][:m.start(3)-m.start()] + body + m[1] + "}"
    result = BLOCK.sub(replace, text)
    for name in sorted(missing):
        if not re.fullmatch(r"[\w.-]+", name) or f'output "{name}"' in text:
            raise ValueError("Unsupported output block")
        result += f'\noutput "{name}" {{\n'
        result += "".join("    " + v + "\n" for v in changes[name].values() if v)
        result += "}\n"
    return result


def plan(data, text, name, key, value):
    item = data[name]
    logical = item["logical"]
    changes, commands = {}, []
    def set_node(output, node, line, new, old):
        changes.setdefault(output, {})[node] = line
        if new:
            commands.append((["output", output, *new], ["output", output, *old]))
    if key == "enabled":
        if type(value) is not bool or bool(logical) == value:
            raise ValueError("Invalid power state")
        if not value and sum(bool(o["logical"]) for o in data.values()) <= 1:
            raise ValueError("Cannot disable the last display")
        set_node(name, "off", None if value else "off", ["on" if value else "off"],
                 ["off" if value else "on"])
    elif not logical:
        raise ValueError("Inactive display")
    elif key == "primary":
        for m in BLOCK.finditer(text):
            if re.search(r"(?m)^\s*focus-at-startup\b", m[3]):
                set_node(m[2], "focus-at-startup", None, None, None)
        set_node(name, "focus-at-startup", "focus-at-startup", None, None)
    elif key == "mode":
        if value not in map(mode, item["modes"]):
            raise ValueError("Unavailable mode")
        old = mode(item["modes"][item["current_mode"]])
        set_node(name, key, f'mode "{value}"', [key, value], [key, old])
    elif key == "scale" and 0.5 <= float(value) <= 3:
        set_node(name, key, f"scale {float(value)}", [key, value], [key, logical[key]])
    elif key == "transform" and value in ROTATIONS.values():
        old = ROTATIONS[logical[key]]
        set_node(name, key, f'transform "{value}"', [key, value], [key, old])
    elif key == "vrr" and item["vrr_supported"]:
        set_node(name, "variable-refresh-rate", "variable-refresh-rate" if value else None,
                 ["vrr", "on" if value else "off"], ["vrr", "on" if item["vrr_enabled"] else "off"])
    elif key == "position":
        x, y = map(int, value)
        for other in data.values():
            r = other["logical"]
            if r and other != item and x < r["x"]+r["width"] and x+logical["width"] > r["x"] and y < r["y"]+r["height"] and y+logical["height"] > r["y"]:
                raise ValueError("Displays overlap")
        set_node(name, key, f"position x={x} y={y}", [key, "set", "--", x, y],
                 [key, "set", "--", logical["x"], logical["y"]])
    else:
        raise ValueError("Unsupported setting")
    return patch(text, changes), commands


def notify(status, **extra):
    print(json.dumps(dict(status=status, **extra)), flush=True)


def preview(name, key, value):
    with open(Path(os.environ["XDG_RUNTIME_DIR"]) / "pizza-display.lock", "a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        original = CONFIG.read_text()
        data = outputs()
        candidate, commands = plan(data, original, name, key, value)
        with tempfile.NamedTemporaryFile(dir=CONFIG.parent, suffix=".kdl", mode="w", delete=False) as f:
            temp = Path(f.name)
            f.write(candidate)
        undo = []
        try:
            subprocess.run(["niri", "validate", "-c", temp], check=True, capture_output=True, timeout=4)
            for new, old in commands:
                undo.append(old)
                niri(*new)
            if commands:
                notify("preview")
                if not select.select([sys.stdin], [], [], 15)[0] or sys.stdin.readline().strip() != "keep":
                    return
                if set(outputs()) != set(data):
                    raise ValueError("Displays changed")
            if CONFIG.read_text() != original:
                raise ValueError("Configuration changed")
            os.replace(temp, CONFIG)
            undo.clear()
            if key == "primary":
                niri("action", "focus-monitor", name)
            notify("saved")
        finally:
            temp.unlink(missing_ok=True)
            for command in reversed(undo):
                try:
                    niri(*command)
                except subprocess.SubprocessError as err:
                    print(err, file=sys.stderr)


if __name__ == "__main__":
    try:
        if len(sys.argv) == 1:
            data = outputs()
            main = primary(CONFIG.read_text()) if CONFIG.exists() else ""
            for name, item in data.items():
                item["primary"] = name == main
                if item["logical"]:
                    item["rotation"] = ROTATIONS.get(item["logical"]["transform"], "normal")
            print(json.dumps(data))
        else:
            # Keep the rollback independent of the QML process lifetime.
            pid = os.fork()
            if pid:
                sys.exit(os.waitstatus_to_exitcode(os.waitpid(pid, 0)[1]))
            os.setsid()
            preview(sys.argv[1], sys.argv[2], json.loads(sys.argv[3]))
    except (OSError, ValueError, KeyError, subprocess.SubprocessError) as err:
        notify("error", message=str(err))
        sys.exit(1)

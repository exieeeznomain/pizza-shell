#!/usr/bin/env python3
import argparse
import os
import shutil
import subprocess
import sys
import termios
import tty

sys.path.insert(0, os.path.dirname(os.path.realpath(__file__)))
try:
    import logo_pixel
except Exception:
    logo_pixel = None

RESET = "\x1b[0m"
BOLD = "\x1b[1m"
DIM = "\x1b[2m"
BLUE = "\x1b[38;2;10;132;255m"
CYAN = "\x1b[38;2;90;200;250m"
AMBER = "\x1b[38;2;255;159;10m"
RED = "\x1b[38;2;255;69;58m"
GREEN = "\x1b[38;2;48;209;88m"
WHITE = "\x1b[38;2;245;245;247m"
GRAY = "\x1b[38;2;152;152;157m"
CARD_BG = "\x1b[48;2;32;32;36m"

REPO_DIR = os.path.dirname(os.path.dirname(os.path.realpath(__file__)))
REPO_URL = "https://github.com/exieeeznomain/pizza-shell"


def read_key():
    fd = sys.stdin.fileno()
    old = termios.tcgetattr(fd)
    try:
        tty.setraw(fd)
        ch = sys.stdin.read(1)
        if ch == "\x1b":
            ch2 = sys.stdin.read(1)
            if ch2 == "[":
                ch3 = sys.stdin.read(1)
                return {"A": "UP", "B": "DOWN", "C": "RIGHT", "D": "LEFT"}.get(ch3, "ESC")
            return "ESC"
        if ch in ("\r", "\n"):
            return "ENTER"
        if ch == " ":
            return "SPACE"
        if ch == "\x03":
            return "CTRL_C"
        return ch
    finally:
        termios.tcsetattr(fd, termios.TCSADRAIN, old)


def clear():
    sys.stdout.write("\x1b[2J\x1b[H")
    sys.stdout.flush()


def term_width():
    return shutil.get_terminal_size((80, 24)).columns


def center_line(text, visible_len=None):
    w = term_width()
    vlen = visible_len if visible_len is not None else len(text)
    pad = max(0, (w - vlen) // 2)
    return " " * pad + text


def render_logo():
    if logo_pixel is not None:
        png = logo_pixel.load_logo_png()
        if png:
            try:
                rgba = logo_pixel.decode_png_rgba(png)
                if rgba:
                    cols = 24
                    rows = 12
                    sampled = logo_pixel._sample_rgba(rgba[2], rgba[0], rgba[1], cols, rows * 2)
                    pixels = sampled[2] if isinstance(sampled, tuple) else sampled
                    for ry in range(rows):
                        row_str = []
                        for cx in range(cols):
                            tr, tg, tb, ta = pixels[(ry * 2) * cols + cx]
                            br, bg_, bb, ba = pixels[(ry * 2 + 1) * cols + cx]
                            top_on = ta >= 48
                            bot_on = ba >= 48
                            if top_on and bot_on:
                                row_str.append(f"\x1b[38;2;{tr};{tg};{tb};48;2;{br};{bg_};{bb}m▀\x1b[0m")
                            elif top_on:
                                row_str.append(f"\x1b[38;2;{tr};{tg};{tb}m▀\x1b[0m")
                            elif bot_on:
                                row_str.append(f"\x1b[38;2;{br};{bg_};{bb}m▄\x1b[0m")
                            else:
                                row_str.append(" ")
                        print(center_line("".join(row_str), cols))
                    return
            except Exception:
                pass
    print(center_line(f"{AMBER}{BOLD}🍕  P I Z Z A   S H E L L{RESET}", 25))


def draw_progress(pct, label):
    bar_w = 38
    filled = int(round(bar_w * max(0.0, min(1.0, pct / 100.0))))
    bar = f"{BLUE}{'━' * filled}{GRAY}{'─' * (bar_w - filled)}{RESET}"
    sys.stdout.write("\r\x1b[K" + center_line(f"{bar}  {WHITE}{pct:3d}%{RESET}  {GRAY}{label}{RESET}", bar_w + 8 + len(label)))
    sys.stdout.flush()


def draw_menu(mode_idx, cursor_idx, opts, compositors, comp_idx):
    clear()
    print()
    render_logo()
    print()
    title = f"{WHITE}{BOLD}Pizza Shell{RESET}  {AMBER}v0.1 beta{RESET}"
    print(center_line(title, 21))
    print(center_line(f"{GRAY}{REPO_URL}{RESET}", len(REPO_URL)))
    print()

    modes = ["Установить", "Обновить", "Удалить"]
    pills = []
    vis_len = 0
    for i, m in enumerate(modes):
        if i == mode_idx:
            pills.append(f"{BLUE}{BOLD}[ {m} ]{RESET}")
            vis_len += len(m) + 4
        else:
            pills.append(f"{GRAY}  {m}  {RESET}")
            vis_len += len(m) + 4
    print(center_line("  ".join(pills), vis_len + 4))
    print()

    box_w = 56
    top = f"{GRAY}╭{'─' * box_w}╮{RESET}"
    bot = f"{GRAY}╰{'─' * box_w}╯{RESET}"
    print(center_line(top, box_w + 2))

    if mode_idx == 2:
        msg = "Будут удалены бинарники, шрифты и конфиги Pizza Shell"
        print(center_line(f"{GRAY}│{RESET} {RED}{msg:<{box_w - 2}}{RESET} {GRAY}│{RESET}", box_w + 2))
    else:
        for idx, opt in enumerate(opts):
            mark = f"{GREEN}✓{RESET}" if opt["checked"] else " "
            arrow = f"{BLUE}▸{RESET}" if idx == cursor_idx else " "
            txt = opt["label"]
            pad = box_w - 7 - len(txt)
            line = f"{GRAY}│{RESET} {arrow} [{mark}] {WHITE if idx == cursor_idx else GRAY}{txt}{RESET}{' ' * max(0, pad)}{GRAY}│{RESET}"
            print(center_line(line, box_w + 2))

        comp_row_idx = len(opts)
        arrow = f"{BLUE}▸{RESET}" if cursor_idx == comp_row_idx else " "
        comp_lbl = f"Композитор: {CYAN}{compositors[comp_idx]}{RESET}"
        vis = len("Композитор: ") + len(compositors[comp_idx])
        pad = box_w - 4 - vis
        print(center_line(f"{GRAY}│{RESET} {arrow}  {WHITE}Композитор: {CYAN}{compositors[comp_idx]}{RESET}{' ' * max(0, pad)}{GRAY}│{RESET}", box_w + 2))

    print(center_line(bot, box_w + 2))
    print()
    hint = "←/→ режим · ↑/↓ выбор · Пробел галочка · Enter старт · Q выход"
    print(center_line(f"{DIM}{hint}{RESET}", len(hint)))


def run_steps(mode_idx, opts, compositor, preview=False):
    clear()
    print()
    render_logo()
    print()
    print(center_line(f"{WHITE}{BOLD}Выполняется операция...{RESET}", 23))
    print("\n")

    steps = []
    if mode_idx == 2:
        steps = [
            (30, "Удаление бинарников из ~/.local/bin...", ["rm", "-f", os.path.expanduser("~/.local/bin/pizza-shell"), os.path.expanduser("~/.local/bin/serpantinum")]),
            (70, "Удаление шрифтов PizzaShell...", ["rm", "-rf", os.path.expanduser("~/.local/share/fonts/PizzaShell")]),
            (100, "Удаление конфигов композиторов...", ["rm", "-f",
                os.path.expanduser("~/.config/niri/config/pizza-shell.kdl"),
                os.path.expanduser("~/.config/hypr/pizza-shell.conf"),
                os.path.expanduser("~/.config/mango/pizza-shell.conf"),
                os.path.expanduser("~/.config/sway/pizza-shell.conf"),
            ]),
        ]
    elif mode_idx == 1:
        steps = [
            (40, "Обновление репозитория из GitHub...", ["git", "-C", REPO_DIR, "pull", "--ff-only"]),
            (80, "Применение конфигурации...", [os.path.join(REPO_DIR, "install.sh"), "--skip-deps", f"--compositor={compositor}"]),
            (100, "Перезагрузка Pizza Shell...", [os.path.join(REPO_DIR, "bin", "pizza-shell"), "reload"]),
        ]
    else:
        skip = [] if opts[0]["checked"] else ["--skip-deps"]
        steps = [
            (35, "Подготовка зависимостей и шрифтов...", [os.path.join(REPO_DIR, "install.sh"), f"--compositor={compositor}"] + skip),
            (100, "Завершение настройки...", ["true"]),
        ]

    for pct, label, cmd in steps:
        draw_progress(max(5, pct - 15), label)
        if preview:
            import time
            time.sleep(0.45)
        else:
            subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)
        draw_progress(pct, label)

    print("\n\n")
    done_txt = "Удаление завершено!" if mode_idx == 2 else "Установка Pizza Shell завершена!"
    print(center_line(f"{GREEN}{BOLD}✓  {done_txt}{RESET}", len(done_txt) + 3))
    print()
    reb = "Перезагрузить компьютер сейчас? [y/N]: "
    sys.stdout.write(center_line(f"{WHITE}{reb}{RESET}", len(reb)))
    sys.stdout.flush()
    if not preview:
        ans = input().strip().lower()
        if ans in ("y", "yes", "д", "да"):
            subprocess.run(["systemctl", "reboot"], check=False)


def main():
    parser = argparse.ArgumentParser(description="Pizza Shell Installer")
    parser.add_argument("--preview", action="store_true", help="Preview installer TUI without making changes")
    args = parser.parse_args()

    opts = [
        {"key": "deps", "label": "Системные зависимости (quickshell, qt6, rust)", "checked": True},
        {"key": "shell", "label": "Оболочка, шрифты SF Pro и бинарники", "checked": True},
        {"key": "lock", "label": "Экран блокировки (PAM + WlSessionLock)", "checked": True},
        {"key": "comp", "label": "Конфиги и бинды композитора", "checked": True},
    ]
    compositors = ["auto", "niri", "hyprland", "mango", "sway", "all"]
    mode_idx = 0
    cursor_idx = 0
    comp_idx = 0

    while True:
        draw_menu(mode_idx, cursor_idx, opts, compositors, comp_idx)
        k = read_key()
        if k in ("q", "Q", "ESC", "CTRL_C"):
            clear()
            return 0
        elif k == "LEFT":
            mode_idx = (mode_idx - 1) % 3
        elif k == "RIGHT":
            mode_idx = (mode_idx + 1) % 3
        elif k == "UP" and mode_idx != 2:
            cursor_idx = (cursor_idx - 1) % (len(opts) + 1)
        elif k == "DOWN" and mode_idx != 2:
            cursor_idx = (cursor_idx + 1) % (len(opts) + 1)
        elif k == "SPACE" and mode_idx != 2:
            if cursor_idx < len(opts):
                opts[cursor_idx]["checked"] = not opts[cursor_idx]["checked"]
            else:
                comp_idx = (comp_idx + 1) % len(compositors)
        elif k == "ENTER":
            run_steps(mode_idx, opts, compositors[comp_idx], preview=args.preview)
            return 0


if __name__ == "__main__":
    sys.exit(main())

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
BLUE = "\x1b[38;2;255;149;0m"
CYAN = "\x1b[38;2;255;179;64m"
AMBER = "\x1b[38;2;255;149;0m"
RED = "\x1b[38;2;255;149;0m"
GREEN = "\x1b[38;2;255;149;0m"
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


def hide_cursor():
    sys.stdout.write("\x1b[?25l")
    sys.stdout.flush()


def show_cursor():
    sys.stdout.write("\x1b[?25h")
    sys.stdout.flush()


def enter_alt_screen():
    sys.stdout.write("\x1b[?1049h\x1b[?25l\x1b[H")
    sys.stdout.flush()


def leave_alt_screen():
    sys.stdout.write("\x1b[?25h\x1b[?1049l")
    sys.stdout.flush()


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


def render_logo_lines():
    out = []
    if logo_pixel is not None:
        png = logo_pixel.load_logo_png()
        if png:
            try:
                rgba = logo_pixel.decode_png_rgba(png)
                if rgba:
                    cols = 24
                    rows = 12
                    pixels = logo_pixel._sample_rgba(rgba[2], rgba[0], rgba[1], cols, rows * 2)
                    for ry in range(rows):
                        row_str = []
                        for cx in range(cols):
                            tr, tg, tb, ta = pixels[ry * 2][cx]
                            br, bg_, bb, ba = pixels[ry * 2 + 1][cx]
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
                        out.append(center_line("".join(row_str), cols))
                    return out
            except Exception:
                pass
    out.append(center_line(f"{AMBER}{BOLD}🍕  P I Z Z A   S H E L L{RESET}", 25))
    return out


def render_logo():
    for ln in render_logo_lines():
        print(ln)


def draw_progress(pct, label):
    w = term_width()
    bar_w = min(32, max(16, w // 3))
    max_lbl = max(10, w - bar_w - 12)
    lbl = label if len(label) <= max_lbl else (label[:max_lbl - 1] + "…")
    filled = int(round(bar_w * max(0.0, min(1.0, pct / 100.0))))
    bar = f"{BLUE}{'━' * filled}{GRAY}{'─' * (bar_w - filled)}{RESET}"
    line = f"{bar}  {WHITE}{pct:3d}%{RESET}  {GRAY}{lbl}{RESET}"
    sys.stdout.write("\r\x1b[K" + center_line(line, bar_w + 7 + len(lbl)))
    sys.stdout.flush()


def draw_menu(mode_idx, cursor_idx, opts, compositors, comp_idx, cached_logo=None):
    lines = [""]
    lines.extend(cached_logo if cached_logo is not None else render_logo_lines())
    lines.append("")
    title = f"{WHITE}{BOLD}Pizza Shell{RESET}  {AMBER}v0.1 beta{RESET}"
    lines.append(center_line(title, 21))
    lines.append(center_line(f"{GRAY}{REPO_URL}{RESET}", len(REPO_URL)))
    lines.append("")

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
    lines.append(center_line("  ".join(pills), vis_len + 4))
    lines.append("")

    box_w = 56
    top = f"{GRAY}╭{'─' * box_w}╮{RESET}"
    bot = f"{GRAY}╰{'─' * box_w}╯{RESET}"
    lines.append(center_line(top, box_w + 2))

    if mode_idx == 2:
        msg = "Будут удалены бинарники, шрифты и конфиги Pizza Shell"
        lines.append(center_line(f"{GRAY}│{RESET} {RED}{msg:<{box_w - 2}}{RESET} {GRAY}│{RESET}", box_w + 2))
    else:
        for idx, opt in enumerate(opts):
            mark = f"{GREEN}✓{RESET}" if opt["checked"] else " "
            arrow = f"{BLUE}▸{RESET}" if idx == cursor_idx else " "
            txt = opt["label"]
            pad = box_w - 7 - len(txt)
            line = f"{GRAY}│{RESET} {arrow} [{mark}] {WHITE if idx == cursor_idx else GRAY}{txt}{RESET}{' ' * max(0, pad)}{GRAY}│{RESET}"
            lines.append(center_line(line, box_w + 2))

        comp_row_idx = len(opts)
        arrow = f"{BLUE}▸{RESET}" if cursor_idx == comp_row_idx else " "
        vis = len("Композитор: ") + len(compositors[comp_idx])
        pad = box_w - 4 - vis
        lines.append(center_line(f"{GRAY}│{RESET} {arrow}  {WHITE}Композитор: {CYAN}{compositors[comp_idx]}{RESET}{' ' * max(0, pad)}{GRAY}│{RESET}", box_w + 2))

    lines.append(center_line(bot, box_w + 2))
    lines.append("")
    hint = "←/→ режим · ↑/↓ выбор · Пробел галочка · Enter старт · Q выход"
    lines.append(center_line(f"{DIM}{hint}{RESET}", len(hint)))

    frame = "\x1b[H" + "\n".join(ln + "\x1b[K" for ln in lines) + "\x1b[J"
    sys.stdout.write(frame)
    sys.stdout.flush()


def run_steps(mode_idx, opts, compositor, preview=False):
    if not preview and mode_idx == 0 and (opts[0]["checked"] or opts[2]["checked"]):
        clear()
        print()
        render_logo()
        print()
        msg = "Для установки пакетов и настройки PAM требуются права sudo:"
        print(center_line(f"{WHITE}{msg}{RESET}", len(msg)))
        print()
        show_cursor()
        subprocess.run(["sudo", "-v"], check=False)
        hide_cursor()

    clear()
    print()
    render_logo()
    print()
    print(center_line(f"{WHITE}{BOLD}Выполняется операция...{RESET}", 23))
    print("\n")

    install_sh = os.path.join(REPO_DIR, "install.sh")
    steps = []
    if mode_idx == 2:
        steps = [
            (30, "Удаление бинарников из ~/.local/bin...", ["rm", "-f",
                os.path.expanduser("~/.local/bin/pizza-shell"),
                os.path.expanduser("~/.local/bin/pizza-cli"),
                os.path.expanduser("~/.local/bin/pizza-shelld"),
                os.path.expanduser("~/.local/bin/pizza-core"),
                os.path.expanduser("~/.local/bin/pizza-wallpapers"),
            ]),
            (70, "Удаление шрифтов Pizza Shell...", ["rm", "-rf",
                os.path.expanduser("~/.local/share/fonts/pizza-shell"),
                os.path.expanduser("~/.local/share/fonts/PizzaShell"),
            ]),
            (100, "Удаление конфигов композиторов...", ["rm", "-f",
                os.path.expanduser("~/.config/niri/config/pizza-shell.kdl"),
                os.path.expanduser("~/.config/hypr/pizza-shell.conf"),
                os.path.expanduser("~/.config/mango/pizza-shell.conf"),
                os.path.expanduser("~/.config/sway/pizza-shell.conf"),
            ]),
        ]
    elif mode_idx == 1:
        steps = [
            (15, "Обновление репозитория из GitHub...", ["git", "-C", REPO_DIR, "pull", "--ff-only"]),
            (40, "Сборка pizza-wallpapers...", [install_sh, "--only=wallpapers"]),
            (65, "Сборка pizza-core и шейдера...", [install_sh, "--only=core"]),
            (80, "Обновление бинарников и PAM...", [install_sh, "--only=system"]),
            (92, f"Обновление конфига ({compositor})...", [install_sh, "--only=compositor", f"--compositor={compositor}"]),
            (100, "Перезагрузка Pizza Shell...", [os.path.join(REPO_DIR, "bin", "pizza-shell"), "reload"]),
        ]
    else:
        if opts[0]["checked"]:
            steps.append((18, "Установка системных зависимостей...", [install_sh, "--only=deps", f"--compositor={compositor}"]))
        steps.extend([
            (36, "Установка шрифтов SF Pro Display...", [install_sh, "--only=fonts"]),
            (56, "Сборка pizza-wallpapers...", [install_sh, "--only=wallpapers"]),
            (76, "Сборка pizza-core и шейдера Liquid Glass...", [install_sh, "--only=core"]),
            (90, "Настройка PAM и установка бинарников...", [install_sh, "--only=system"]),
        ])
        if opts[2]["checked"]:
            steps.append((100, f"Настройка композитора ({compositor})...", [install_sh, "--only=compositor", f"--compositor={compositor}"]))
        else:
            steps.append((100, "Завершение установки...", ["true"]))

    failed_step = None
    prev_pct = 0
    for pct, label, cmd in steps:
        draw_progress(max(prev_pct, pct - 8), label)
        if preview:
            import time
            time.sleep(0.35)
        else:
            res = subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, text=True, check=False)
            if res.returncode != 0 and failed_step is None:
                failed_step = (label, (res.stderr or "").strip().splitlines()[-1:] or [""])
        draw_progress(pct, label)
        prev_pct = pct

    print("\n\n")
    if failed_step:
        err_msg = f"Ошибка на этапе: {failed_step[0]}"
        print(center_line(f"{ORANGE}{BOLD}!  {err_msg}{RESET}", len(err_msg) + 3))
        if failed_step[1] and failed_step[1][0]:
            detail = failed_step[1][0][:76]
            print(center_line(f"{GRAY}{detail}{RESET}", len(detail)))
    else:
        done_txt = "Удаление завершено!" if mode_idx == 2 else "Установка Pizza Shell завершена!"
        print(center_line(f"{GREEN}{BOLD}✓  {done_txt}{RESET}", len(done_txt) + 3))
    print()
    reb = "Перезагрузить компьютер сейчас? [y/N]: "
    show_cursor()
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

    cached_logo = render_logo_lines()
    enter_alt_screen()
    try:
        while True:
            draw_menu(mode_idx, cursor_idx, opts, compositors, comp_idx, cached_logo)
            k = read_key()
            if k in ("q", "Q", "ESC", "CTRL_C"):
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
    finally:
        leave_alt_screen()


if __name__ == "__main__":
    sys.exit(main())

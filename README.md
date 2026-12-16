<div align="center">
  <img src="src/assets/pizza-logo.png" width="128" alt="Pizza Shell Logo" />
  <h1>Pizza Shell</h1>
  <p><strong>Стильная десктоп-оболочка для Wayland в эстетике macOS Liquid Glass</strong></p>

  <p>
    <img src="https://img.shields.io/badge/Open%20Source-Yes-ff7a00?style=for-the-badge" alt="Open Source" />
    <img src="https://img.shields.io/badge/License-AGPL--3.0-blue?style=for-the-badge" alt="License AGPL-3.0" />
    <img src="https://img.shields.io/badge/Version-0.1--beta-orange?style=for-the-badge" alt="Version 0.1-beta" />
    <img src="https://img.shields.io/badge/Wayland-Quickshell-6e56cf?style=for-the-badge" alt="Wayland Quickshell" />
    <img src="https://img.shields.io/badge/Core-Rust%20%2B%20QML-de5b2b?style=for-the-badge" alt="Rust + QML" />
  </p>

  <p>
    <img src="https://img.shields.io/badge/Arch%20Linux-1793D1?style=flat-square&logo=arch-linux&logoColor=white" alt="Arch Linux" />
    <img src="https://img.shields.io/badge/Fedora-51A2DA?style=flat-square&logo=fedora&logoColor=white" alt="Fedora" />
    <img src="https://img.shields.io/badge/Debian%20%2F%20Ubuntu-A81D33?style=flat-square&logo=debian&logoColor=white" alt="Debian/Ubuntu" />
  </p>
</div>

---

## Что такое Pizza Shell

**Pizza Shell** — это современная оболочка рабочего стола для Linux (Wayland), построенная на **Quickshell (Qt6/QML)** с собственными системными утилитами на **Rust** (`pizza-core`, `pizza-wallpapers`) и шейдерами **Liquid Glass**.

Интерфейс выполнен в чистой эстетике **macOS**:
- **Menu Bar & Control Center** — верхняя панель меню в стиле macOS, статус-бар, управление Wi-Fi, Bluetooth, яркостью, звуком и эквалайзером.
- **Плавающий Dock** — панель приложений с плавными анимациями и быстрым переключением.
- **Spotlight Launcher** — быстрый поиск приложений, файлов, команд и системных действий (`Mod+Space`).
- **Экран блокировки в стиле macOS** — часы с эффектом Liquid Glass, статус батареи/сети, ввод пароля через PAM.
- **Настройки (Floating Settings)** — плавающее окно настроек со шрифтом SF Pro Display, однотонными иконками, редактором биндов и настройками дисплеев.
- **Обои и виджеты** — встроенная галерея `pizza-wallpapers` с подборкой обоев macOS (по умолчанию **26 Tahoe Dark 6K**) и редактор виджетов рабочего стола.

---

## Быстрая установка

Установщик сам проверит базовые инструменты (`git`, `python3`), скачает репозиторий, покажет этапы установки и аккуратно подключит конфиг без конфликтов со старыми настройками (создав `.pizza-bak` для существующих файлов):

```bash
curl -fsSL https://raw.githubusercontent.com/exieeeznomain/pizza-shell/master/install/get.sh | bash
```

---

## Установка на Arch Linux (и производные)

Если хотите поставить вручную через `pacman` и `yay`/`paru`:

```bash
# 1. Зависимости
sudo pacman -Sy --needed git base-devel rust cargo jq curl unzip \
  qt6-base qt6-declarative qt6-shadertools qt6-5compat \
  brightnessctl pamixer playerctl networkmanager bluez bluez-utils \
  grim slurp wl-clipboard cliphist wf-recorder matugen swww libnotify python

# Quickshell (из AUR)
yay -S --needed quickshell-git

# 2. Клонирование и запуск установщика
git clone https://github.com/exieeeznomain/pizza-shell.git
cd pizza-shell
./install.sh
```

> Также установщик автоматически поддерживает **Fedora (`dnf`)** и **Debian / Ubuntu (`apt`)**.  
> На **NixOS** зависимости и `quickshell` нужно объявить в конфигурации Nix, после чего можно запускать `bin/pizza-shelld start`.

---

## Поддерживаемые композиторы (Wayland)

| Композитор | Автонастройка в `install.sh` | Воркспейсы и окна | Настройка мониторов |
| :--- | :---: | :---: | :---: |
| **Niri** | ✅ | ✅ | ✅ (полная раскладка, режим, Гц, масштаб) |
| **Hyprland** | ✅ | ✅ | Базовая |
| **MangoWC** | ✅ | ✅ | Базовая |
| **Sway** | ✅ | ✅ | Базовая |

> На других Wayland-композиторах с поддержкой `wlr-layer-shell` оболочка также запускается, но интеграция воркспейсов и мониторов там ограничена. X11 не поддерживается.

---

## Основные команды CLI

После установки (в новом терминале или после `source ~/.bashrc`):

```bash
pizza-shell start       # Запустить оболочку
pizza-shell stop        # Остановить оболочку
pizza-shell restart     # Перезапустить оболочку
pizza-shell reload      # Перезагрузить конфигурацию QML
pizza-shell status      # Проверить статус фоновой службы
pizza-shell settings    # Открыть окно настроек
pizza-shell wallpapers  # Открыть выбор обоев
pizza-shell lock        # Заблокировать экран
```

---

## Лицензия

Проект распространяется под открытой лицензией **[AGPL-3.0](LICENSE.md)**.

#!/usr/bin/env bash
set -e
serpantinumd stop 2>/dev/null || true
pkill -x quickshell 2>/dev/null || true
sleep 0.5
exec quickshell --log-rules "quickshell.dbus.properties.warning=false;quickshell.service.sni.watcher.warning=false" -p /home/exieeez/Project/pizza-shell/src/quickshell/Shell.qml

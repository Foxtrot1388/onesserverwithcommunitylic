#!/usr/bin/env bash
# Активация комьюнити-лицензии: запускает тонкий клиент 1С на виртуальном
# дисплее с доступом через браузер (noVNC). Запускать внутри контейнера:
#   docker exec -d onec-server /usr/local/bin/get-license.sh
# Затем открыть http://localhost:6080/vnc.html и пройти активацию.
set -e

V8_HOME="${V8_HOME:-/opt/1cv8/x86_64/8.3.26.1656}"
IB_DIR=/tmp/EmptyIB

# Пустая файловая база для запуска клиента
if [ ! -d "$IB_DIR" ]; then
    "$V8_HOME/ibcmd" infobase create --db-path="$IB_DIR"
fi

pkill -x Xvfb 2>/dev/null || true
pkill -x x11vnc 2>/dev/null || true
pkill -f "websockify.*6080" 2>/dev/null || true
sleep 1

Xvfb :99 -screen 0 1280x900x24 &
x11vnc -display :99 -forever -shared -nopw -rfbport 5900 -quiet &
websockify --web /usr/share/novnc 6080 localhost:5900 &

echo "Откройте http://localhost:6080/vnc.html -> Connect"
echo "В диалоге 1С выберите 'Активировать комьюнити-лицензию' и введите логин/пароль developer.1c.ru"

# Клиент без лицензии сам покажет диалог активации
DISPLAY=:99 "$V8_HOME/1cv8c" ENTERPRISE /F"$IB_DIR"

# По завершении клиента гасим виртуальный дисплей
pkill -x x11vnc 2>/dev/null || true
pkill -x Xvfb 2>/dev/null || true
pkill -f "websockify.*6080" 2>/dev/null || true
ls -la /var/1C/licenses/ 2>/dev/null || true

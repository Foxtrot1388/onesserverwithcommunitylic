#!/usr/bin/env bash
# Активация комьюнити-лицензии: запускает тонкий клиент 1С на виртуальном
# дисплее с доступом через браузер (noVNC). Запускать внутри контейнера:
#   docker exec -d onec-server /usr/local/bin/get-license.sh
# Затем открыть http://localhost:16080/vnc.html и пройти активацию.
set -e

V8_HOME="${V8_HOME:-/opt/1cv8/x86_64/8.3.26.1656}"
IB_DIR=/tmp/EmptyIB

# Пустая файловая база для запуска клиента
if [ ! -d "$IB_DIR" ]; then
    "$V8_HOME/ibcmd" infobase create --db-path="$IB_DIR"
fi

# Дисплей и noVNC поднимает entrypoint при старте контейнера;
# здесь только проверяем, что они живы, и не перезапускаем,
# чтобы не словить гонку проброса портов host networking.
if ! pgrep -x Xvfb >/dev/null; then
  Xvfb :99 -screen 0 1280x900x24 &
fi
if ! pgrep -x x11vnc >/dev/null; then
  for i in $(seq 1 15); do
    x11vnc -display :99 -forever -shared -nopw -rfbport 15900 -quiet &
    VNC_PID=$!
    sleep 1
    kill -0 $VNC_PID 2>/dev/null && break
    echo "x11vnc not ready, retry $i..."
  done
fi
if ! pgrep -f "websockify.*16080" >/dev/null; then
  websockify --web /usr/share/novnc 16080 localhost:15900 &
fi

echo "Откройте http://localhost:16080/vnc.html -> Connect"
echo "В диалоге 1С выберите 'Активировать комьюнити-лицензию' и введите логин/пароль developer.1c.ru"

# Клиент без лицензии сам покажет диалог активации
DISPLAY=:99 "$V8_HOME/1cv8c" ENTERPRISE /F"$IB_DIR"

# Дисплей и noVNC остаются запущенными (их поднимает entrypoint) —
# можно просто закрыть вкладку браузера.
ls -la /var/1C/licenses/ 2>/dev/null || true

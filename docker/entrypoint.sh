#!/usr/bin/env bash
set -e

DATA_DIR="${SRV_DATA_DIR:-/var/lib/1cv8}"
PORT="${SRV_PORT:-1540}"
REG_PORT="${SRV_REG_PORT:-1541}"
PORT_RANGE="${SRV_PORT_RANGE:-1560:1591}"
DEBUG="${SRV_DEBUG:-}"          # например "-debug all" для отладки
AGENT_USER="${SRV_AGENT_USER:-}"

mkdir -p "$DATA_DIR"

ARGS=(
    -agent
    -d "$DATA_DIR"
    -port "$PORT"
    -regport "$REG_PORT"
    -range "$PORT_RANGE"
)
[ -n "$AGENT_USER" ] && ARGS+=(-agentUser "$AGENT_USER")
[ -n "$DEBUG" ] && ARGS+=($DEBUG)

echo "Starting 1C server agent: ragent ${ARGS[*]}"
ragent "${ARGS[@]}" &
AGENT_PID=$!

# ragent работает в foreground — ждём и проверяем, что он не упал сразу
sleep 2
if ! kill -0 "$AGENT_PID" 2>/dev/null; then
    echo "ERROR: ragent failed to start" >&2
    exit 1
fi

# Виртуальный дисплей + noVNC для активации лицензии (get-license.sh).
# Стартуем сразу при подъёме контейнера: порт 6080, открытый позже
# через exec, не пробрасывается в Windows (host networking).
Xvfb :99 -screen 0 1280x900x24 &

# x11vnc падает, если Xvfb ещё не поднял дисплей — ждём его в цикле
for i in $(seq 1 15); do
    x11vnc -display :99 -forever -shared -nopw -rfbport 15900 -quiet &
    VNC_PID=$!
    sleep 1
    kill -0 "$VNC_PID" 2>/dev/null && break
done

websockify --web /usr/share/novnc 16080 localhost:15900 &

trap 'kill -TERM "$AGENT_PID" 2>/dev/null; pkill -TERM -x ras 2>/dev/null; pkill -TERM -x x11vnc 2>/dev/null; pkill -TERM -x Xvfb 2>/dev/null; pkill -TERM -f "websockify.*16080" 2>/dev/null; exit 0' TERM INT

# RAS — сервер администрирования (через него работает rac и консоль).
# На старте кластер может быть ещё не готов, поэтому следим и перезапускаем.
(
    while kill -0 "$AGENT_PID" 2>/dev/null; do
        if ! pgrep -x ras >/dev/null; then
            ras cluster "localhost:${PORT}" --port=1545 --daemon 2>/dev/null || true
        fi
        sleep 5
    done
) &

wait "$AGENT_PID"

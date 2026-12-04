FROM debian:12-slim

ENV DEBIAN_FRONTEND=noninteractive

# Минимальные зависимости сервера 1С + виртуальный дисплей для активации лицензии
RUN apt-get update && apt-get install -y --no-install-recommends \
        libkrb5-3 \
        libgssapi-krb5-2 \
        libfontconfig1 \
        libfreetype6 \
        libssl3 \
        ca-certificates \
        locales \
        procps \
        libgtk-3-0 \
        libwebkit2gtk-4.0-37 \
        xvfb \
        x11vnc \
        novnc \
        websockify \
        fonts-dejavu-core \
    && sed -i 's/^# *\(ru_RU.UTF-8\)/\1/' /etc/locale.gen \
    && locale-gen \
    && rm -rf /var/lib/apt/lists/*

ENV LANG=ru_RU.UTF-8

# Дистрибутив 1С (контекст сборки — корень проекта)
COPY ["setup/8.3.26.1656/setup-full-8.3.26.1656-x86_64.run", "/tmp/setup-1c.run"]

# Тихая установка: только сервер и консоль администрирования
# Установщик кладёт файлы в <prefix>/opt/1cv8/x86_64/<версия>,
# поэтому prefix не задаём — используем каталог по умолчанию.
RUN chmod +x /tmp/setup-1c.run \
    && /tmp/setup-1c.run \
        --mode unattended \
        --unattendedmodeui none \
        --enable-components server,server_admin,ru \
    && rm -f /tmp/setup-1c.run

# В этой сборке все бинарники (ragent, rmngr, rphost, rac) лежат
# плоско в каталоге версии, без sbin/bin
ENV V8_HOME=/opt/1cv8/x86_64/8.3.26.1656
ENV PATH="${V8_HOME}:${PATH}"

COPY docker/entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# Скрипт активации комьюнити-лицензии (через браузер, noVNC)
COPY docker/get-license.sh /usr/local/bin/get-license.sh
RUN chmod +x /usr/local/bin/get-license.sh

# 1540 - ragent, 1541 - rmngr (regport), 1545 - ras, 1560-1591 - rphost/rmngr
EXPOSE 1540 1541 1545 1560-1591

VOLUME ["/var/lib/1cv8"]

ENTRYPOINT ["/entrypoint.sh"]

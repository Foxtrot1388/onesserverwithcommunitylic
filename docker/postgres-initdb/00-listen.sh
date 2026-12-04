#!/bin/bash
# PostgreSQL для 1С: слушать все интерфейсы (подключения из контейнера onec-server)
echo "listen_addresses = '*'" >> "$PGDATA/postgresql.conf"

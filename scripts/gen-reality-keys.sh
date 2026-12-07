#!/usr/bin/env bash
# Генерация пары ключей REALITY для узла (xray x25519) и короткого id.
# Приватный ключ — на сервер, публичный — клиенту.
set -euo pipefail

if ! command -v xray >/dev/null 2>&1; then
  echo "xray не найден. Установите xray-core: https://github.com/XTLS/Xray-core" >&2
  exit 1
fi

echo "== Пара ключей REALITY =="
xray x25519

echo
echo "== Короткий идентификатор (shortId) =="
openssl rand -hex 8

echo
echo "== UUID клиента =="
if command -v uuidgen >/dev/null 2>&1; then uuidgen | tr 'A-Z' 'a-z'
else cat /proc/sys/kernel/random/uuid; fi

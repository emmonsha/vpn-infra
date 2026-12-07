#!/usr/bin/env bash
# Проверка конфига xray на валидность (без запуска сервиса).
set -euo pipefail

CONFIG="${1:-config.json}"

if [[ ! -f "$CONFIG" ]]; then
  echo "Нет файла: $CONFIG (сначала запустите scripts/render-config.sh)" >&2
  exit 1
fi

if ! command -v xray >/dev/null 2>&1; then
  echo "xray не найден — проверяю только JSON-синтаксис" >&2
  python3 -m json.tool "$CONFIG" >/dev/null && echo "OK: JSON валиден"
  exit 0
fi

xray run -test -config "$CONFIG" && echo "OK: конфиг валиден"

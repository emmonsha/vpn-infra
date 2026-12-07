#!/usr/bin/env bash
# Рендер config.json из config.template.json, подставляя значения из .env.
set -euo pipefail

cd "$(dirname "$0")/.."

if [[ ! -f .env ]]; then
  echo "Нет .env — скопируйте .env.example в .env и заполните." >&2
  exit 1
fi

# shellcheck disable=SC1091
set -a; source .env; set +a

: "${RU_UUID:?RU_UUID не задан}"
: "${RU_REALITY_PRIVATE_KEY:?RU_REALITY_PRIVATE_KEY не задан}"
: "${RU_REALITY_SHORT_ID:?RU_REALITY_SHORT_ID не задан}"
: "${FOREIGN_HOST:?FOREIGN_HOST не задан}"
: "${FOREIGN_UUID:?FOREIGN_UUID не задан}"
: "${FOREIGN_REALITY_PRIVATE_KEY:?FOREIGN_REALITY_PRIVATE_KEY не задан}"
: "${FOREIGN_REALITY_SHORT_ID:?FOREIGN_REALITY_SHORT_ID не задан}"
: "${REALITY_SNI:?REALITY_SNI не задан}"

OUT="${1:-config.json}"

sed -e "s|__VLESS_PORT__|${VLESS_PORT:-443}|g" \
    -e "s|__DECOY_PORT__|${DECOY_PORT:-8080}|g" \
    -e "s|__RU_UUID__|${RU_UUID}|g" \
    -e "s|__RU_REALITY_PRIVATE_KEY__|${RU_REALITY_PRIVATE_KEY}|g" \
    -e "s|__RU_REALITY_SHORT_ID__|${RU_REALITY_SHORT_ID}|g" \
    -e "s|__FOREIGN_HOST__|${FOREIGN_HOST}|g" \
    -e "s|__FOREIGN_PORT__|${FOREIGN_PORT:-443}|g" \
    -e "s|__FOREIGN_UUID__|${FOREIGN_UUID}|g" \
    -e "s|__FOREIGN_REALITY_PRIVATE_KEY__|${FOREIGN_REALITY_PRIVATE_KEY}|g" \
    -e "s|__FOREIGN_REALITY_SHORT_ID__|${FOREIGN_REALITY_SHORT_ID}|g" \
    -e "s|__REALITY_SNI__|${REALITY_SNI}|g" \
    config.template.json > "$OUT"

chmod 600 "$OUT"
echo "Готово: $OUT (права 600)"

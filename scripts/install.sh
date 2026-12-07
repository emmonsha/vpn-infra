#!/usr/bin/env bash
# Установка на сервер по SSH: конфиг, systemd-юнит, nginx-fallback, ufw.
# Параметры подключения — через .env (SSH_HOST, SSH_USER).
set -euo pipefail

cd "$(dirname "$0")/.."

if [[ ! -f .env ]]; then
  echo "Нет .env — скопируйте .env.example в .env и заполните." >&2
  exit 1
fi
# shellcheck disable=SC1091
set -a; source .env; set +a

SSH_HOST="${SSH_HOST:?SSH_HOST не задан (задайте в .env — имя хоста или алиас из ~/.ssh/config)}"
SSH_USER="${SSH_USER:-$(whoami)}"
VLESS_PORT="${VLESS_PORT:-443}"
DECOY_PORT="${DECOY_PORT:-8080}"

[[ -f config.json ]] || { echo "Нет config.json — запустите scripts/render-config.sh" >&2; exit 1; }

SSH="ssh -o BatchMode=yes ${SSH_USER}@${SSH_HOST}"
SCP="scp -q -o BatchMode=yes"
TMP_DIR="/tmp/xray-deploy"

echo "==> Проверка конфига локально"
./scripts/validate-config.sh config.json

echo "==> Подготовка удалённого tmp"
${SSH} "sudo rm -rf ${TMP_DIR} && sudo mkdir -p ${TMP_DIR} && sudo chown ${SSH_USER}:${SSH_USER} ${TMP_DIR}"

echo "==> Копирование файлов"
${SCP} config.json              "${SSH_USER}@${SSH_HOST}:${TMP_DIR}/config.json"
${SCP} systemd/xray.service    "${SSH_USER}@${SSH_HOST}:${TMP_DIR}/xray.service"
${SCP} nginx/decoy.conf        "${SSH_USER}@${SSH_HOST}:${TMP_DIR}/vless_fallback"
${SCP} nginx/index.html        "${SSH_USER}@${SSH_HOST}:${TMP_DIR}/index.html"

echo "==> Установка на удалённом узле"
${SSH} "VLESS_PORT=${VLESS_PORT} DECOY_PORT=${DECOY_PORT} bash -s" <<'REMOTE'
set -euo pipefail
TMP_DIR="/tmp/xray-deploy"

sudo mkdir -p /etc/xray /var/www/decoy /var/log/xray /etc/nginx/sites-available

sudo install -m 0644 "${TMP_DIR}/config.json"   /etc/xray/config.json
sudo install -m 0644 "${TMP_DIR}/xray.service" /etc/systemd/system/xray.service
sudo install -m 0644 "${TMP_DIR}/index.html"   /var/www/decoy/index.html
sudo install -m 0644 "${TMP_DIR}/vless_fallback" /etc/nginx/sites-available/vless_fallback
sudo ln -sf /etc/nginx/sites-available/vless_fallback /etc/nginx/sites-enabled/vless_fallback || true

# Отключаем старые порты панели 3x-ui, если остались
sudo ufw deny 2053/tcp  || true
sudo ufw deny 48914/tcp || true
sudo ufw deny 1982/tcp  || true

sudo systemctl daemon-reload
sudo systemctl enable xray
sudo nginx -t
sudo systemctl restart nginx || sudo systemctl start nginx
sudo systemctl restart xray
sudo ufw allow "${VLESS_PORT}/tcp" || true
sudo ufw allow "${DECOY_PORT}/tcp" || true

sleep 2
sudo systemctl is-active xray
ss -ltnp | grep -E ":${VLESS_PORT}|:${DECOY_PORT}" || true
REMOTE

echo "==> Готово"

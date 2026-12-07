# VPN-инфраструктура: VLESS + REALITY (каскад на двух серверах)

Личная VPN-инфраструктура на двух VPS: точка входа в РФ и зарубежный узел-каскад.
Протокол — **VLESS + REALITY** (xray-core). Трафик к российским ресурсам идёт напрямую,
остальной — через зарубежный узел. Маскировка под обычный сайт (decoy) через fallback.

**EN:** Self-hosted VPN infra on two VPS — VLESS+REALITY (xray-core) with a cascade to an
overseas node, geo-based routing, systemd hardening and an nginx decoy site.

Стек: `xray-core` · `VLESS` · `REALITY` · `nginx` · `systemd` · `ufw` · `Bash`

---

## Схема

```
                                     ┌───────── RU-сервер (вход, :443) ─────────┐
Клиент ──VLESS/REALITY :443─────────►│ xray inbound (vless, xtls-rprx-vision)   │
                                     │                                          │
                                     │ routing:                                 │
                                     │  • geoip:ru, geoip:private  ─► direct     │
                                     │  • geosite:cn, category-ads ─► block      │
                                     │  • всё остальное ───────────► каскад ─────┼──► Зарубежный узел ──► Интернет
                                     │                                          │      (VLESS/REALITY)
                                     └───────────────┬──────────────────────────┘
                                                     │ fallback (не-VLESS запросы)
                                                     ▼
                                            nginx :8080 — decoy-сайт
```

- **REALITY** — не требует своего домена/сертификата: TLS-рукопожатие «заимствуется» у
  реального чужого сайта (`SNI`), поэтому канал неотличим от обычного HTTPS.
- **Fallback** — если на :443 приходит не VLESS-запрос, он уходит на локальный nginx с
  безобидной страницей-заглушкой.

## Что сделано мной

- Развернул и настроил **xray-core** на двух серверах: вход в РФ + зарубежный узел.
- Собрал **каскад**: RU-узел проксирует зарубежный трафик на второй сервер по VLESS/REALITY.
- Настроил **маршрутизацию по гео**: `geoip:ru`/`geoip:private` — напрямую,
  `geosite:cn` и реклама (`category-ads-all`) — блок, остальное — через каскад.
- Реализовал **маскировку**: nginx-fallback с decoy-страницей, чтобы :443 выглядел как обычный сайт.
- Написал **systemd-юнит** с хардненингом (`NoNewPrivileges`, `AmbientCapabilities=CAP_NET_BIND_SERVICE`,
  `Restart=always`, `LimitNOFILE`).
- Сделал **скрипты установки** (native-деплой по SSH), генерации REALITY-ключей и валидации конфига.
- Мигрировал с панели **3x-ui** на чистый конфиг (закрыл старые порты через ufw).
- Закрыл трафик **ufw**: открыты только 443/tcp (VLESS) и 8080/tcp (decoy).

## Требования

| Компонент | Версия |
|---|---|
| Linux (VPS) | Debian/Ubuntu или Fedora/RHEL-совместимый |
| xray-core | 1.8+ (`/usr/local/bin/xray`) |
| nginx | 1.20+ |
| systemd | любой |
| ufw | любой |
| bash | 4+ |

## Быстрый старт

```bash
# 1. Скопировать шаблон окружения и заполнить
cp .env.example .env
$EDITOR .env

# 2. Сгенерировать REALITY-ключи (приватный для сервера, публичный — клиенту)
./scripts/gen-reality-keys.sh

# 3. Отрендерить config.json из шаблона (секреты берутся из .env)
./scripts/render-config.sh

# 4. Локально проверить конфиг
./scripts/validate-config.sh

# 5. Установить на сервер (копирует конфиг, unit, nginx-fallback)
./scripts/install.sh
```

> ⚠️ `config.json` и `.env` в репозиторий **не попадают** (см. `.gitignore`). В шаблоне —
> только плейсхолдеры `__UPPER__`. Реальных ключей, UUID и адресов серверов здесь нет.

## Проверка

```bash
# конфиг валиден?
xray run -test -config /etc/xray/config.json

# сервис поднят и слушает?
systemctl is-active xray
ss -ltnp | grep -E ':443|:8080'

# fallback отвечает?
curl -I http://127.0.0.1:8080/
```

## Безопасность

- Приватный ключ REALITY и UUID хранятся вне репозитория (`.env` → рендер в `config.json` на сервере).
- Сервис не работает под root: `AmbientCapabilities=CAP_NET_BIND_SERVICE` даёт право только на порт 443.
- `NoNewPrivileges=true`, `Restart=always`.
- Открыты только нужные порты; старые порты панели 3x-ui закрыты.

## Ограничения

- Секреты не версионируются — при переносе на другой сервер ключи генерируются заново.
- Резервного узла нет: падение зарубежного сервера рвёт каскад (прямой трафик продолжает работать).
- Мониторинг ручной (проверка `systemctl`/портов); автоматических алертов нет.

## Лицензия

MIT.

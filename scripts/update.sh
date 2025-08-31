#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
cd "$ROOT_DIR"

echo "[+] Updating repository"
git pull --ff-only || true

echo "[+] Rebuilding and restarting containers"
docker compose -f docker-compose.yml -f docker-compose.traefik.yml up -d --build

echo "[+] Running pending migrations"
docker compose exec -T app php artisan migrate --force

echo "[+] Done"


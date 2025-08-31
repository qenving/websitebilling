#!/usr/bin/env bash
set -euo pipefail

# Usage: APP_DOMAIN=app.example.com API_DOMAIN=api.example.com TRAEFIK_EMAIL=you@example.com ./scripts/deploy_traefik.sh

ROOT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
cd "$ROOT_DIR"

APP_DOMAIN=${APP_DOMAIN:-}
API_DOMAIN=${API_DOMAIN:-}
TRAEFIK_EMAIL=${TRAEFIK_EMAIL:-}

if [[ -z "$APP_DOMAIN" || -z "$API_DOMAIN" || -z "$TRAEFIK_EMAIL" ]]; then
  echo "ERROR: Set APP_DOMAIN, API_DOMAIN, TRAEFIK_EMAIL environment variables."
  echo "Example: APP_DOMAIN=app.example.com API_DOMAIN=api.example.com TRAEFIK_EMAIL=me@example.com $0"
  exit 1
fi

echo "[+] Writing .env for compose"
cat > .env <<EOF
APP_DOMAIN=$APP_DOMAIN
API_DOMAIN=$API_DOMAIN
TRAEFIK_EMAIL=$TRAEFIK_EMAIL
EOF

echo "[+] Preparing backend .env"
if [[ ! -f backend/.env ]]; then
  cp backend/.env.example backend/.env
fi
sed -i "s#^APP_ENV=.*#APP_ENV=production#" backend/.env
sed -i "s#^APP_DEBUG=.*#APP_DEBUG=false#" backend/.env || echo "APP_DEBUG=false" >> backend/.env
if grep -q "^APP_URL=" backend/.env; then
  sed -i "s#^APP_URL=.*#APP_URL=https://$API_DOMAIN#" backend/.env
else
  echo "APP_URL=https://$API_DOMAIN" >> backend/.env
fi
if grep -q "^FRONTEND_URL=" backend/.env; then
  sed -i "s#^FRONTEND_URL=.*#FRONTEND_URL=https://$APP_DOMAIN#" backend/.env
else
  echo "FRONTEND_URL=https://$APP_DOMAIN" >> backend/.env
fi

echo "[+] Building and starting stack (with Traefik)"
docker compose -f docker-compose.yml -f docker-compose.traefik.yml up -d --build

echo "[+] Installing PHP deps and initializing Laravel"
docker compose exec -T app composer install --no-dev --optimize-autoloader
docker compose exec -T app php artisan key:generate --force
docker compose exec -T app php artisan migrate --force
docker compose exec -T app php artisan storage:link || true
docker compose exec -T app php artisan config:cache
docker compose exec -T app php artisan route:cache

echo "[+] Verifying services"
docker compose ps

cat <<INFO

Deployment complete
- API: https://$API_DOMAIN
- Frontend: https://$APP_DOMAIN

DNS Reminder
- Ensure both domains point (A/AAAA) to this server before running the script to allow Traefik to fetch TLS certificates.

INFO


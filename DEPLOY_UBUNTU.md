Panduan Setup & Deploy di Ubuntu (22.04/24.04)

Ringkas
- Opsi A (disarankan): Docker Compose untuk backend (Laravel) + frontend (Next.js).
- Opsi B: Instalasi native (Nginx + PHP 8.2/8.3 + MySQL + Redis) dan Next.js via Node 20.
- Gunakan domain terpisah atau satu domain dengan reverse proxy Nginx.

Prasyarat
- Akses root/sudo ke server Ubuntu 22.04 LTS/24.04 LTS.
- Domain aktif (contoh: app.example.com dan api.example.com) dan DNS mengarah ke server.

Automasi (one-liner) dengan Traefik + TLS otomatis
- chmod +x scripts/*.sh
- ./scripts/setup_docker.sh
- APP_DOMAIN=app.example.com API_DOMAIN=api.example.com TRAEFIK_EMAIL=you@example.com ./scripts/deploy_traefik.sh
- Update: ./scripts/update.sh

============================================================
OPSI A — DEPLOY DENGAN DOCKER (DISARANKAN)
============================================================

1) Instal Docker + Compose
   sudo apt-get update -y && sudo apt-get upgrade -y
   sudo apt-get install -y ca-certificates curl gnupg lsb-release
   sudo install -m 0755 -d /etc/apt/keyrings
   curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
   echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo $UBUNTU_CODENAME) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
   sudo apt-get update -y
   sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
   sudo usermod -aG docker $USER  # logout/login agar grup berlaku

2) Ambil kode & siapkan environment
   git clone <repo-anda> billing-platform
   cd billing-platform
   cp backend/.env.example backend/.env
   # Set variabel penting di backend/.env:
   # APP_ENV=production
   # APP_DEBUG=false
   # APP_URL=https://api.example.com (atau domain API Anda)
   # DB_CONNECTION=mysql, DB_HOST=mysql, DB_DATABASE=billing, DB_USERNAME=billing, DB_PASSWORD=billing
   # FRONTEND_URL=https://app.example.com
   cp frontend/.env.local.example frontend/.env.local
   # Sesuaikan NEXT_PUBLIC_API_BASE_URL (contoh: https://api.example.com/api)

3) Jalankan stack
   docker compose up -d --build

4) Inisialisasi backend (di dalam container PHP)
   docker compose exec app php artisan key:generate
   docker compose exec app php artisan migrate --force
   docker compose exec app php artisan storage:link
   docker compose exec app php artisan config:cache
   docker compose exec app php artisan route:cache

5) Uji layanan (sementara via port)
   Backend (Nginx dalam container): http://SERVER_IP:8080
   Frontend (Next.js): http://SERVER_IP:3000
   Mailhog (dev): http://SERVER_IP:8025

6) Reverse proxy Nginx di host (untuk domain + HTTPS)
   sudo apt-get install -y nginx certbot python3-certbot-nginx
   # Virtual host untuk API → proxy ke 127.0.0.1:8080
   sudo tee /etc/nginx/sites-available/api.conf >/dev/null <<'NGINX'
   server {
     listen 80;
     server_name api.example.com;
     location / {
       proxy_set_header Host $host;
       proxy_set_header X-Real-IP $remote_addr;
       proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
       proxy_pass http://127.0.0.1:8080;
     }
   }
   NGINX
   # Virtual host untuk APP → proxy ke 127.0.0.1:3000
   sudo tee /etc/nginx/sites-available/app.conf >/dev/null <<'NGINX'
   server {
     listen 80;
     server_name app.example.com;
     location / {
       proxy_set_header Host $host;
       proxy_set_header X-Real-IP $remote_addr;
       proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
       proxy_pass http://127.0.0.1:3000;
     }
   }
   NGINX
   sudo ln -s /etc/nginx/sites-available/api.conf /etc/nginx/sites-enabled/
   sudo ln -s /etc/nginx/sites-available/app.conf /etc/nginx/sites-enabled/
   sudo nginx -t && sudo systemctl reload nginx

   # Pasang SSL (Let's Encrypt):
   sudo certbot --nginx -d api.example.com -d app.example.com

7) Produksi Next.js (opsional, lebih baik dari mode dev)
   # Sesuaikan Dockerfile frontend ke produksi (build + next start) atau jalankan tanpa Docker:
   cd frontend && npm ci && npm run build && npm run start -- -p 3000
   # Lalu proxy Nginx tetap ke 127.0.0.1:3000

8) Otomatis restart saat boot
   # Tambahkan restart policy di docker-compose.yml (opsional):
   #   restart: unless-stopped
   # untuk services: app, web, mysql, redis, frontend

9) Backup database (contoh harian, simpan di host)
   sudo mkdir -p /opt/backups
   sudo tee /usr/local/bin/backup_billing.sh >/dev/null <<'SH'
   #!/usr/bin/env bash
   set -e
   TS=$(date +%F_%H%M%S)
   docker compose exec -T mysql mysqldump -ubilling -pbilling billing | gzip > /opt/backups/billing_${TS}.sql.gz
   find /opt/backups -type f -name 'billing_*.sql.gz' -mtime +14 -delete
   SH
   sudo chmod +x /usr/local/bin/backup_billing.sh
   (crontab -l 2>/dev/null; echo "0 2 * * * /usr/local/bin/backup_billing.sh") | crontab -

Update/Rolling deploy
- git pull
- docker compose pull --ignore-pull-failures
- docker compose up -d --build
- docker compose exec app php artisan migrate --force
- docker compose logs -f --tail=100 web app frontend

Catatan: Alternatif yang lebih otomatis adalah memakai Traefik (lihat Automasi di atas) melalui file docker-compose.traefik.yml untuk routing domain + SSL otomatis.

============================================================
OPSI B — INSTALASI NATIVE (TANPA DOCKER)
============================================================

1) Paket sistem inti
   sudo apt-get update -y && sudo apt-get upgrade -y
   sudo apt-get install -y nginx redis-server git curl unzip

2) PHP 8.2/8.3 + ekstensi
   # Untuk 22.04 biasanya perlu PPA
   sudo apt-get install -y software-properties-common
   sudo add-apt-repository -y ppa:ondrej/php
   sudo apt-get update -y
   sudo apt-get install -y php8.2-fpm php8.2-cli php8.2-mbstring php8.2-xml php8.2-curl php8.2-zip php8.2-gd php8.2-intl php8.2-bcmath php8.2-mysql

3) MySQL 8 (atau MariaDB 10.6+)
   sudo apt-get install -y mysql-server
   sudo mysql -e "CREATE DATABASE billing CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
   sudo mysql -e "CREATE USER 'billing'@'localhost' IDENTIFIED BY 'ganti_password_strong';"
   sudo mysql -e "GRANT ALL PRIVILEGES ON billing.* TO 'billing'@'localhost'; FLUSH PRIVILEGES;"

4) Composer
   php -r "copy('https://getcomposer.org/installer', 'composer-setup.php');"
   php composer-setup.php --install-dir=/usr/local/bin --filename=composer
   php -r "unlink('composer-setup.php');"

5) Backend Laravel (produksi)
   git clone <repo-anda> /var/www/billing-platform
   cd /var/www/billing-platform/backend
   cp .env.example .env
   # Edit .env: APP_ENV=production, APP_DEBUG=false, APP_URL=https://api.example.com
   # DB_CONNECTION=mysql, DB_HOST=127.0.0.1, DB_DATABASE=billing, DB_USERNAME=billing, DB_PASSWORD=ganti_password_strong
   composer install --no-dev --optimize-autoloader
   php artisan key:generate
   php artisan storage:link
   php artisan migrate --force
   php artisan config:cache && php artisan route:cache

6) Nginx untuk Laravel
   sudo tee /etc/nginx/sites-available/api.conf >/dev/null <<'NGINX'
   server {
     listen 80;
     server_name api.example.com;
     root /var/www/billing-platform/backend/public;
     index index.php index.html;
     location / {
       try_files $uri $uri/ /index.php?$query_string;
     }
     location ~ \.php$ {
       include snippets/fastcgi-php.conf;
       fastcgi_pass unix:/run/php/php8.2-fpm.sock;
     }
     location ~ /\.(?!well-known).* { deny all; }
   }
   NGINX
   sudo ln -s /etc/nginx/sites-available/api.conf /etc/nginx/sites-enabled/
   sudo nginx -t && sudo systemctl reload nginx
   sudo certbot --nginx -d api.example.com

7) Frontend Next.js (produksi)
   cd /var/www/billing-platform/frontend
   cp .env.local.example .env.local
   # Set NEXT_PUBLIC_API_BASE_URL=https://api.example.com/api
   curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
   sudo apt-get install -y nodejs
   npm ci
   npm run build
   npm install -g pm2  # atau gunakan systemd
   pm2 start npm --name billing-frontend -- run start -- -p 3000
   pm2 save && pm2 startup systemd

   # Nginx reverse proxy ke Next.js
   sudo tee /etc/nginx/sites-available/app.conf >/dev/null <<'NGINX'
   server {
     listen 80;
     server_name app.example.com;
     location / {
       proxy_set_header Host $host;
       proxy_set_header X-Real-IP $remote_addr;
       proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
       proxy_pass http://127.0.0.1:3000;
     }
   }
   NGINX
   sudo ln -s /etc/nginx/sites-available/app.conf /etc/nginx/sites-enabled/
   sudo nginx -t && sudo systemctl reload nginx
   sudo certbot --nginx -d app.example.com

8) Pekerja antrian (opsional, Laravel)
   sudo tee /etc/systemd/system/billing-queue.service >/dev/null <<'UNIT'
   [Unit]
   Description=Laravel Queue Worker
   After=network.target

   [Service]
   WorkingDirectory=/var/www/billing-platform/backend
   ExecStart=/usr/bin/php artisan queue:work --tries=3 --sleep=2
   Restart=always
   User=www-data
   Environment=APP_ENV=production

   [Install]
   WantedBy=multi-user.target
   UNIT
   sudo systemctl daemon-reload
   sudo systemctl enable --now billing-queue

9) Keamanan & hardening
   - Set APP_DEBUG=false, pastikan izin folder `backend/storage` dan `backend/bootstrap/cache` milik user web (www-data).
   - Ganti Mailhog (dev) ke SMTP produksi di `backend/.env` (MAIL_*).
   - Set CORS: `backend/config/cors.php` dan FRONTEND_URL sesuai domain.
   - Aktifkan firewall: sudo ufw allow OpenSSH && sudo ufw allow 'Nginx Full' && sudo ufw enable

Troubleshooting
- Cek log Laravel: backend/storage/logs/laravel.log:1
- Cek log Nginx (host): /var/log/nginx/error.log:1
- Docker: docker compose logs -f --tail=200 app web frontend mysql
- Hak akses: chown -R www-data:www-data /var/www/billing-platform/backend/storage /var/www/billing-platform/backend/bootstrap/cache

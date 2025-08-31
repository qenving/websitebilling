Development Setup (Docker)

Prerequisites
- Docker Desktop 4.x+
- Git

Quick start
1) Start the stack
   - docker compose up -d --build

2) Install PHP dependencies inside the container
   - docker compose exec app bash -lc "composer install --no-scripts"

3) Configure environment
   - cp backend/.env.example backend/.env
   - Set DB_* to MySQL service (host: mysql, user: billing, pass: billing) or keep SQLite

4) Generate key and run migrations
   - docker compose exec app php artisan key:generate
   - docker compose exec app php artisan migrate

5) Open the app
   - http://localhost:8080 (Nginx)
   - Installer skeleton: http://localhost:8080/install

Services
- App (PHP 8.3 FPM): service name app
- Nginx: http://localhost:8080
- MySQL 8: localhost:3306 (user: billing, pass: billing, db: billing)
- Redis: localhost:6379
- Mailhog UI: http://localhost:8025

Notes
- Local host PHP is 7.4; always run composer/artisan inside the app container.
- This repo includes only skeletons for modules based on the readme. Extend per roadmap.


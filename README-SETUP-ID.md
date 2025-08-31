Ringkasan Proyek (Mengacu ke file `readme`)

Tujuan
- Menyediakan kerangka (skeleton) platform billing generasi berikutnya, modular, API-first, siap dikembangkan sesuai spesifikasi komprehensif pada file `readme`.

Yang sudah dibuat
- Backend Laravel 12 (PHP 8.3 via Docker) di folder `backend/`.
- Arsitektur modular awal:
  - Modul `Installer`: halaman wizard instalasi (skeleton) di `/install`.
  - Modul `Core`: model + migrasi dasar untuk `clients`, `invoices`, `invoice_items`, `payments`.
  - Kontrak gateway pembayaran + stub Midtrans & Xendit (belum terhubung API).
- API dasar: `GET /api/v1/health`, `GET /api/v1/version`.
- Docker Compose: PHP-FPM 8.3, Nginx, MySQL 8, Redis, Mailhog.
- Konfigurasi `billing.php` (PPN 11% sebagai default dapat diubah lewat env).

Cara Menjalankan (Docker)
1) Jalankan stack
   - `docker compose up -d --build`
2) Install dependensi (di container)
   - `docker compose exec app bash -lc "composer install --no-scripts"`
3) Salin env dan konfigurasi
   - `cp backend/.env.example backend/.env`
   - Set `DB_*` ke service MySQL (host: `mysql`, user/pass/db: `billing`) atau pakai SQLite default.
4) Generate key dan migrasi
   - `docker compose exec app php artisan key:generate`
   - `docker compose exec app php artisan migrate`
5) Akses aplikasi
   - Nginx: http://localhost:8080
   - Installer (skeleton): http://localhost:8080/install
   - API health: http://localhost:8080/api/v1/health

Catatan Penting
- PHP lokal Anda 7.4; jalankan Composer/Artisan dari dalam container agar kompatibel PHP 8.3.
- Ini adalah fondasi. Implementasi fitur lengkap (gateway, domain/SSL, multi-tenant, automation, dsb.) mengikuti roadmap `readme` dan akan ditambahkan bertahap.
- Keamanan produksi: tambahkan HTTPS, hardening, secrets management, WAF, rate limiting, dsb. sesuai bab keamanan pada `readme`.

Langkah Berikutnya yang Disarankan
- Tambah autentikasi API (Laravel Sanctum) + RBAC (roles/permissions) untuk admin/klien.
- Lengkapi integrasi Gateway (Midtrans, Xendit, Tripay, PayPal, Stripe) + webhook terverifikasi.
- Wizard instalasi penuh: validasi environment, uji koneksi DB, enkripsi kredensial.
- Modul Domain/SSL (registrar, WHOIS, DNS, auto-provisioning) dan integrasi panel (VirtFusion/Virtualizor/Convoy).
- Pelaporan/analitik, multi-mata uang/pajak, localization, dan CI/CD + pengujian otomatis sesuai `readme`.


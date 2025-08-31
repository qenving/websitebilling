Frontend (Next.js)

Stack
- Next.js (App Router) + TypeScript
- Tailwind CSS
- Simple API client (fetch wrapper) at `frontend/src/lib/api.ts`

Run (dev)
1) Env var (optional): copy `.env.local.example` to `.env.local` and edit `NEXT_PUBLIC_API_BASE_URL` if needed.
2) Start via Docker: `docker compose up -d frontend`
   - App: http://localhost:3000
   - Calls backend API at `http://localhost:8080/api`

Pages
- `/` home (links to login / dashboard)
- `/login` (placeholder; wire to Sanctum/JWT later)
- `/dashboard` (shows API health)
- `/admin` (skeleton)
- `/settings` (skeleton)

Next Steps
- Auth: integrate Laravel Sanctum (CSRF cookie + session) or JWT.
- State/query: add TanStack Query for data fetching + cache.
- UI kit: add component library (shadcn/ui) + theme switcher.
- i18n: add next-intl or i18next for multi-bahasa.
- RBAC-aware navigation + layouts for Admin vs Client area.


# IncidentHub — Restaurant Incident Reporting Tool

**California Burrito / QSR Operational Incident Reporting**  
Built for the Software Developer Intern technical assessment.

**100% FREE** — No credit card required (Supabase free tier + Netlify free hosting).

---

## Live Demo

> **Deployed URL:** _Add your Netlify URL here after deployment_  
> Example: `https://incidenthub-yourname.netlify.app`


---

## Overview

IncidentHub is a cross-platform Flutter web application that lets restaurant staff report operational incidents and enables managers and admins to review, triage, and analyze those incidents. The project focuses on a simple, clear workflow: create an incident, view it on a dashboard, filter/search, and review analytics. It was built to meet the assessment criteria while remaining easy to deploy and demo.

Key goals:
- Minimal friction for reporting incidents (quick form + optional photo upload)
- Secure storage in PostgreSQL (Supabase)
- Role-based views and Row Level Security (RLS) to demonstrate real-world access control
- Mobile-responsive UI with an emphasis on usability for frontline staff

---

## Tech Stack (in depth)

Frontend
- Flutter (Dart) — single codebase targeting Web, Android, iOS, and Windows. Uses Flutter web for hosting a static SPA.
- State management: `flutter_riverpod` for predictable state and dependency injection.
- Routing: `go_router` for declarative routing and deep linking.
- Charts: `fl_chart` for analytics visualizations.
- UI/UX helpers: `google_fonts`, `flutter_animate`, `cached_network_image`.

Backend / Database
- Supabase (PostgreSQL) — provides the hosted database, authentication, and storage.
- Database schema: normalized tables for `incidents`, `stores`, `profiles`, `notifications`.
- Row Level Security (RLS) policies enforce multi-tenant and role-based access.

Auth & Storage
- Auth: Supabase Auth (Email/Password, Anonymous). The app attempts anonymous sign-in, then falls back to a seeded demo account.
- Storage: Supabase Storage bucket `incident-images` for uploaded photos.

Dev & CI
- Local development with `flutter` CLI; build script `scripts/deploy.ps1` automates pub get + `flutter build web`.
- CI: recommended GitHub Actions workflow builds Flutter and deploys to Netlify (example provided in this README).

Hosting
- Netlify (static hosting) — recommended for simplicity and free tier usage. The app publishes `build/web`.

---

## How the application works (architecture)

1. Client initializes and configures Supabase using compile-time `dart-define` values for `SUPABASE_URL` and `SUPABASE_ANON_KEY`.
2. On app startup `SessionService.ensureSession()` attempts to create a session:
   - Try anonymous sign-in (if enabled in Supabase)
   - If anonymous sign-in fails, try a demo account (`demo@incidenthub.local`)
   - The session is kept for the lifetime of the client; auth state changes are streamed to the app via `AuthService`.
3. Users navigate via `go_router` to key screens:
   - `/report` — submit an incident (title, description, category, store, severity, datetime, photos)
   - `/dashboard` — list incidents with filters and search
   - `/incidents/:id` — incident detail and status updates
   - `/analytics` — charts and summary metrics
4. Submissions call Supabase PostgREST endpoints using the authenticated client. Uploads are stored in Supabase Storage and referenced from the incident record.
5. RLS policies and server-side checks ensure users only see data permitted by their role and assigned stores.

---

## Data model (summary)

- `stores` — id, name, address, time zone, contact
- `profiles` — id, email, display_name, role (staff/manager/admin), store_ids (array)
- `incidents` — id, title, description, category, severity, status, store_id, reporter_id, created_at, updated_at, attachments
- `notifications` — id, user_id, message, read, created_at

The `incidents` table contains standard validation and constraints; RLS policies restrict reads/writes according to `profiles.role` and store assignments.

---

## Authentication & session flow (detailed)

- Boot: `Supabase.initialize()` with `SUPABASE_URL` and `SUPABASE_ANON_KEY`.
- `SessionService.ensureSession()` logic:
  1. If `currentSession != null` return
  2. Try `signInAnonymously()` (requires Anonymous provider enabled in Supabase)
  3. If anonymous sign-in is unavailable (API returns anonymous_provider_disabled), sign in with fallback demo account (`demo@incidenthub.local` / `demo123456`) — the app will create the demo account automatically on first-run if missing.
- Auth state changes are observed by `AuthService.authStateChanges` and mapped to the application `currentAppUser` through `profiles` table lookups.

Security note: The anon key is public by design (client-side). Do not embed the Supabase service_role key in client code. Perform privileged server-side actions only with secure server code.

---

## UI / UX

- Mobile-first responsive layout with a bottom navigation on small screens and side rail on larger screens.
- Clear form layout for reporting incidents — required fields are validated client-side before submitting.
- Dashboard provides filtering by category, severity, status, store plus full-text search.
- Analytics screen provides summary charts to demonstrate value-add (incident counts, severity distribution, trends).

Accessibility & usability choices:
- High contrast color for primary actions, simple iconography, and short form flows to minimize user friction.
- Form validation messages and success confirmations help users know their submission state.

---

## Running locally (developer instructions)

1. Ensure Flutter is installed and on PATH.
2. From the project root:

```powershell
cd "c:\California buritto project"
.\scripts\run.ps1 -SupabaseUrl "https://YOUR_PROJECT.supabase.co" -SupabaseAnonKey "YOUR_ANON_KEY"
```

Or run manually with dart defines:

```powershell
C:\flutter\bin\flutter.bat run -d chrome --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
```

When running locally the app will attempt anonymous sign-in and then fallback to the demo account if anonymous is unavailable.

---

## Deployment (step-by-step recap)

See the previous "Deploy to Netlify" section above for a full step-by-step. High-level steps:

1. Build `build/web` locally using `scripts/deploy.ps1` (or CI).
2. Quick deploy: drag `build/web` into https://app.netlify.com/drop and copy the site URL.
3. Prefer CI: add the GitHub Actions workflow (example in this README) and add required secrets: `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `NETLIFY_AUTH_TOKEN`, `NETLIFY_SITE_ID`.
4. Verify the published site, test guest login and report flow, then share the URL.

---

## Demo instructions (what to tell HR)

Copy and paste this to share with evaluators:

```
Site URL: https://your-site.netlify.app
Demo credentials: demo@incidenthub.local / demo123456
Quick demo steps:
  1. Open the URL in a browser
  2. On the Login page click "Continue as guest" (or sign in with demo credentials)
  3. Go to "Report" to submit a new incident (fill title, category, store, severity)
  4. Go to "Dashboard" to confirm the new incident appears and use filters to search
```

---

## Testing & verification

- Manual: submit incidents, verify dashboard updates and Supabase table rows.
- Unit / widget tests: this repo includes a basic `test/widget_test.dart` — run `flutter test`.
- End-to-end: build and deploy to Netlify, then perform the demo steps above.

---

## Known limitations & assumptions

- The frontend uses the Supabase anon key (public). Sensitive operations requiring elevated privileges are not performed client-side.
- Email verification is disabled for demo convenience — for production enable email confirmations and CAPTCHAs for anonymous sign-ins.
- The Netlify build environment does not ship with Flutter by default; CI builds (GitHub Actions) are recommended if you want automated builds on push.

---

## Next / optional improvements (non-breaking suggestions)

- Add a clear "Demo mode" banner on the dashboard (already implemented).
- Add short screencast or screenshots in the README to make evaluation faster.
- Add automated integration tests (Playwright or Cypress) to validate flows.
- Add an email notification worker or serverless function for real-time alerts (would require service_role usage server-side).

---

## Submission checklist

- [ ] Supabase project created and schema applied
- [ ] App runs locally without errors
- [ ] Public GitHub repo with meaningful commits
- [ ] Deployed live URL on Netlify and verified
- [ ] README updated with GitHub + deployment links and demo steps

---

If you want, I can commit the GitHub Actions workflow to this repo and create the `deploy.yml` file for automated deploys — you'll only need to add the GitHub secrets. Tell me whether to add the workflow now.
## GitHub Repository

> _Add your public GitHub repo URL here_

---

## Assignment Requirements Coverage

| Requirement | Status | Implementation |
|-------------|--------|----------------|
| Incident submission form (all required fields) | ✅ | `/report` — title, description, category, store, severity, date/time |
| Incident dashboard with status + filters | ✅ | `/dashboard` — search, category, severity, status, store filters |
| Database (PostgreSQL) with schema + CRUD + validation | ✅ | Supabase PostgreSQL + Row Level Security |
| Git & GitHub with meaningful commits | ✅ | Public repo required (see setup below) |
| README with setup, stack, deployment, assumptions | ✅ | This file |
| Deployment (mandatory live URL) | ⏳ | Build with `scripts/deploy.ps1` → deploy to Netlify |
| AI feature (bonus) | ✅ | Google Gemini — auto-categorization, severity, summary |

### Bonus Features Implemented

| Bonus | Status |
|-------|--------|
| Authentication / login | ✅ Email + password (Supabase Auth) |
| File / image upload | ✅ Supabase Storage (`incident-images` bucket) |
| Incident status updates | ✅ Managers/admins update on detail page |
| In-app notifications | ✅ Alerts for new incidents + status changes |
| Analytics dashboard | ✅ Charts by category, severity, status |
| Multi-store support | ✅ 3 seeded California Burrito locations |
| Role-based access (staff / manager / admin) | ✅ PostgreSQL RLS policies |
| Mobile-responsive UI | ✅ Bottom nav (mobile) + side rail (desktop) |

---

## Tech Stack

| Layer | Technology |
|-------|------------|
| Frontend | Flutter (Dart) — Web, Android, iOS, Windows |
| Database | PostgreSQL via **Supabase** |
| Auth | Supabase Auth (email/password) |
| File Storage | Supabase Storage |
| State Management | Riverpod |
| Routing | go_router |
| Charts | fl_chart |
| AI (bonus) | Google Gemini API |
| Hosting | Netlify (recommended) |

---

## Setup Guide (Step by Step)

### STEP 1 — Install dependencies

```powershell
cd "c:\California buritto project"
C:\flutter\bin\flutter.bat pub get
```

### STEP 2 — Create free Supabase project

1. Go to [https://supabase.com](https://supabase.com) → sign up (no credit card)
2. **New project** → name: `restaurant-incident-tool`
3. Save your database password → choose nearest region → **Create**

### STEP 3 — Create database tables (IMPORTANT)

**If you get `policy "stores_read" already exists` error** — do NOT re-run `schema.sql`.  
Instead run only this file (safe to run multiple times):

1. Supabase Dashboard → **SQL Editor** → **New query**
2. Copy all of `supabase/demo_fix.sql` → Paste → **Run**
3. Verify: **Table Editor** → `stores` has 3 rows, `incidents` table exists

> First time setup? You can run `schema.sql` once, then `demo_fix.sql` if submit still fails.

### STEP 4 — Enable Auth (quick demo mode)

1. **Authentication** → **Providers** → **Email** → Enable → **Turn OFF** "Confirm email"
2. **Authentication** → **Providers** → **Anonymous** → **Enable** (app auto-starts a session)
3. Optional: app also tries demo account `demo@incidenthub.local` / `demo123456` as fallback

### STEP 5 — Create storage bucket (for photos)

1. **Storage** → **New bucket** → Name: `incident-images` → **Public** → Save
2. **SQL Editor** → run `supabase/storage_setup.sql`

### STEP 6 — Get API keys

1. **Project Settings** → **API**
2. Copy **Project URL** and **anon public** key

### STEP 7 — Run locally

```powershell
.\scripts\run.ps1 `
  -SupabaseUrl "https://YOUR_PROJECT.supabase.co" `
  -SupabaseAnonKey "your_anon_key_here"
```

Or manually:

```powershell
C:\flutter\bin\flutter.bat run -d chrome `
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=your_anon_key_here
```

### STEP 8 — Test the full flow

1. Open app → **Register** → Role: **Admin** → submit
2. Go to **Report** → fill form → submit test incident
3. Check **Dashboard** → incident appears
4. Check **Analytics** → charts update
5. Verify in Supabase **Table Editor** → `incidents` row exists

---

## Deploy to Netlify (Mandatory)

This project is a Flutter web app that builds to the `build/web` folder. Below are several safe ways to publish a live, public site on Netlify — choose the one that fits you.

Prerequisites (local machine)
- Install Flutter and add it to your PATH (Windows: install and note `C:\flutter\bin`).
- Confirm `flutter --version` works.
- Install Node.js + npm if you want to use the Netlify CLI (`npm` is used to install the CLI).

1) Build the web app locally (produce `build/web`)

Run the included script (recommended — it installs deps and builds):

```powershell
.\scripts\deploy.ps1 \
  -SupabaseUrl "https://YOUR_PROJECT.supabase.co" \
  -SupabaseAnonKey "YOUR_ANON_KEY"
```

Or run manually:

```powershell
C:\flutter\bin\flutter.bat pub get
C:\flutter\bin\flutter.bat build web --release --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
```

After a successful build the static output will be at `build/web`.

2) Fastest: Drag & drop deploy (good for quick demo)

- Go to https://app.netlify.com/drop
- Drag the `build/web` folder from your file explorer and drop it onto the page
- Netlify will upload and publish the site immediately — copy the generated URL and share with HR

Notes: This creates a single snapshot deploy. To update, re-build and re-drop the folder or use Netlify CLI / GitHub CI for automated updates.

3) Local deploy via Netlify CLI (one-step from your machine)

Install Netlify CLI (one-time):

```bash
npm install -g netlify-cli
# or
yarn global add netlify-cli
```

Login and deploy:

```bash
netlify login
netlify deploy --dir=build/web --prod --site=YOUR_NETLIFY_SITE_ID
```

To get `YOUR_NETLIFY_SITE_ID`: open your site on Netlify → Site settings → Site details → Site ID.

4) Recommended: GitHub + Netlify using GitHub Actions (CI) — auto-build and deploy

Why use this: Netlify's build images may not include Flutter. The CI approach builds Flutter on GitHub Actions then deploys the built artifacts to Netlify automatically whenever you push to `main`.

Steps (high level):

- Create a public GitHub repo and push your project (see commands below).
- Create the GitHub repository secrets: `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `NETLIFY_AUTH_TOKEN`, `NETLIFY_SITE_ID`.
- Add the GitHub Actions workflow file (example below) to `.github/workflows/deploy.yml`.
- On push to `main`, GitHub Actions will build `build/web` and deploy it to your Netlify site.

Push repo example:

```bash
git init
git add .
git commit -m "Prepare for deployment"
git branch -M main
git remote add origin https://github.com/YOURNAME/YOURREPO.git
git push -u origin main
```

Create GitHub secrets (Repository → Settings → Secrets):
- `SUPABASE_URL` — your Supabase project URL (e.g. https://abc.supabase.co)
- `SUPABASE_ANON_KEY` — the anon/public key
- `NETLIFY_AUTH_TOKEN` — create a personal access token in Netlify (User settings → Applications → Personal access tokens)
- `NETLIFY_SITE_ID` — from Netlify Site settings → Site details → Site ID

Example GitHub Actions workflow (`.github/workflows/deploy.yml`):

```yaml
name: Build and Deploy Flutter Web to Netlify
on:
  push:
    branches: [ main ]

jobs:
  build-and-deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Setup Flutter
        uses: subosito/flutter-action@v2
        with:
          flutter-version: 'stable'

      - name: Install dependencies
        run: flutter pub get

      - name: Build Flutter web
        run: flutter build web --release --dart-define=SUPABASE_URL=${{ secrets.SUPABASE_URL }} --dart-define=SUPABASE_ANON_KEY=${{ secrets.SUPABASE_ANON_KEY }}

      - name: Deploy to Netlify
        uses: nwtgck/actions-netlify@v2
        with:
          publish-dir: build/web
          NETLIFY_AUTH_TOKEN: ${{ secrets.NETLIFY_AUTH_TOKEN }}
          NETLIFY_SITE_ID: ${{ secrets.NETLIFY_SITE_ID }}
```

Notes on the workflow:
- `subosito/flutter-action` sets up Flutter on the runner. No extra Docker images required.
- `nwtgck/actions-netlify` uploads the `build/web` folder to your Netlify site using the token & site id.

5) Netlify site environment variables (if you connect Netlify to GitHub to let Netlify build itself)

- If you prefer Netlify to run the build itself, use the repo-provided script and set the build command to:
  ```bash
  bash scripts/netlify_build.sh
  ```
- This script installs Flutter in the Netlify build environment before building the web app.
- Also set these env vars in **Site → Site settings → Build & deploy → Environment**:
  - `SUPABASE_URL`
  - `SUPABASE_ANON_KEY`
  - `GEMINI_API_KEY` (optional)

> Note: Netlify’s default build image does not include Flutter, which is why the earlier build failed with `flutter: command not found`.

6) Verify the deployment and demo flow

- Open the published Netlify URL in a browser
- On the Login screen click **Continue as guest** (or sign in with `demo@incidenthub.local` / `demo123456`)
- Go to `/report` and submit a test incident, then verify it appears on `/dashboard`
- Confirm the incident shows up in Supabase Table Editor → `incidents`

7) Quick troubleshooting

- If the site shows an auth or CORS error: confirm `SUPABASE_URL` and `SUPABASE_ANON_KEY` were used at build time (CI) or set as Netlify env vars.
- If guest fails: ensure Anonymous sign-ins are enabled in the Supabase project you used at build.
- If Netlify build fails (missing Flutter): use the GitHub Actions workflow above to build and deploy instead.

8) What to share with HR (copy/paste)

- Site URL: https://your-site.netlify.app
- Demo credentials: demo@incidenthub.local / demo123456
- Quick demo steps: Open URL → Click “Continue as guest” → Go to Report → Submit incident → View Dashboard

If you want, I can add the GitHub Actions workflow file to this repo and create a ready-to-use `deploy.yml` so pushing to `main` will auto-deploy to your Netlify site. Just tell me your Netlify `SITE_ID` (or I can leave a placeholder) and whether you want me to commit the workflow now.

---

## Optional AI Feature

Get a free key: [https://aistudio.google.com/apikey](https://aistudio.google.com/apikey)

```powershell
.\scripts\run.ps1 `
  -SupabaseUrl "https://YOUR_PROJECT.supabase.co" `
  -SupabaseAnonKey "your_key" `
  -GeminiApiKey "your_gemini_key"
```

On the Report page, click **AI Analyze & Suggest** before submitting.

---

## Database Schema

| Table | Purpose |
|-------|---------|
| `stores` | Restaurant store locations |
| `profiles` | User accounts with role + store assignments |
| `incidents` | All incident reports |
| `notifications` | In-app alerts |

Includes: proper schema design, CRUD operations, validation, and **Row Level Security**.

---

## Assumptions

1. Supabase free tier is sufficient for assessment and demo usage
2. Email confirmation is disabled for easier registration during evaluation
3. In-app notifications are used instead of email (no SMTP/paid email service)
4. AI feature is optional and requires a free Gemini API key at build time
5. Users must sign in before reporting incidents (required for database security)
6. Staff users must have stores assigned during registration; admins see all stores
7. New stores can only be added by admins via **Manage Stores**

---

## External Libraries

`supabase_flutter`, `flutter_riverpod`, `go_router`, `google_fonts`, `intl`, `file_picker`, `fl_chart`, `google_generative_ai`, `cached_network_image`, `flutter_animate`, `timeago`, `uuid`

---

## Submission Checklist

- [ ] Supabase project created and schema applied
- [ ] App runs locally without errors
- [ ] Public GitHub repo with meaningful commits
- [ ] Deployed live URL on Netlify
- [ ] README updated with GitHub + deployment links
- [ ] Test account credentials shared with evaluator (optional)

---

## License

MIT — built for educational/assessment purposes.

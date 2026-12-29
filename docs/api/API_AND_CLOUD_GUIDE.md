# SprintX Core API & Cloud Infrastructure Guide

**Service:** `sprintx-api` (`v0.1.0`)  
**Location:** `services/api/`  
**API Base URL (Local):** `http://127.0.0.1:8000/api/v1` (Android Emulator: `http://10.0.2.2:8000/api/v1`)  
**Status:** Active local modular monolith (`0001` → `0011` migrations verified) | Cloud production topology designed (`not yet provisioned`)

---

## 1. Did We Build an API? (అవును — సొంత Core API Build చేశాం)

Yes. SprintX uses a **custom-built FastAPI Modular Monolith** (`services/api/`) instead of calling third-party services or databases directly from the Flutter app.

- **Framework:** FastAPI (Python `>=3.12`) + Uvicorn ASGI server
- **Database Layer:** SQLAlchemy 2.0 (`asyncio`) + Alembic schema migrations (`0001` through `0011_tracking_sync`)
- **Real-Time Sync:** Native WebSocket hub (`/api/v1/admin/ws/live`) pushing instant updates between **Admin Portal (`apps/admin`)** and **Flutter Mobile App (`apps/mobile`)**
- **Validation & Security:** Pydantic v2 schemas, `RequestIDMiddleware`, CORS allowlist, `Idempotency-Key` support, and strict `AdminUserDep` RBAC enforcement in non-local environments

### Why We Built Our Own API (ఎందుకు సొంత API అవసరం?)

| Need | What Happens Without an API | How `sprintx-api` Solves It |
|---|---|---|
| **Single Source of Truth** | Mobile and Admin show different bookings, tickets, or mentor rates. | One DB + REST + WebSocket hub keeps Mobile, Web, and Admin synchronized in real time. |
| **Security & Secrets** | Razorpay secrets, SMTP passwords, and admin rights would leak inside the APK. | All secrets stay strictly on the server via `.env` / Secret Manager. |
| **Strict Role Separation** | Anyone could hit admin endpoints to verify mentors or issue refunds. | `apps/mobile` calls zero `/admin/*` endpoints; production locks admin APIs behind `AdminUserDep` RBAC. |
| **Payment Safety Rules** | Duplicate charges or accidental AutoPay on one-time tickets. | Backend enforces idempotency + rejects `is_autopay: true` for `EVENT` and `MENTOR` (`400 Bad Request`). |
| **Cloud Portability** | Hardcoded vendor SDK calls lock you to one provider. | Adapters read `.env` flags so switching SQLite → RDS/Cloud SQL or local disk → S3/GCS needs **zero code rewrites**. |

---

## 2. System Architecture Overview

```mermaid
flowchart LR
    Mobile["Flutter App (apps/mobile)"] -->|"HTTPS REST + WSS"| API["SprintX Core API (services/api)"]
    Admin["Admin Portal (apps/admin)"] -->|"HTTPS REST + WSS (/admin/*)"| API

    API --> DB[("DB: SQLite (dev) / PostgreSQL (prod)")]
    API --> WS["LiveHub WebSocket Broadcast"]
    WS --> Mobile
    WS --> Admin

    API --> Auth["Firebase Admin Auth (Optional in local)"]
    API --> Pay["Razorpay Payments & Webhooks (Preview/Live)"]
    API --> Mail["Email Service (console_outbox / SMTP / SES)"]
    API --> Store["KYC Storage (local folder / S3 / GCS)"]
    API --> OAuth["Google Meet/Calendar & Notion OAuth"]
```

---

## 3. All API Modules Built & Why Each Exists

All routes are aggregated under `/api/v1` in [router.py](file:///Users/deepuminnu/Projects/project_flutterapp_sparintxapp/services/api/app/api/v1/router.py):

| # | Router File | Key Endpoints | Purpose in SprintX App |
|---|---|---|---|
| 1 | `health.py` | `GET /health`, `GET /health/ready` | Server liveness & DB readiness probes (used by Load Balancers / Kubernetes / ECS). |
| 2 | `auth.py` | `POST /auth/...` | Verifies Firebase ID tokens and exchanges them for SprintX user sessions. |
| 3 | `users.py` | `GET /me`, `POST /onboarding/complete`, `PATCH /me/profile`, `DELETE /me` | Role-based onboarding (`Founder`/`Mentor`/`Investor`/`Student`), profile edits, soft-delete. |
| 4 | `social.py` | `/posts`, `/reactions`, `/comments`, `/startups`, `/sprints`, `/explore`, `/search`, `/connections/*` | Core founder feed, networking connections, sprints, startups, search & discovery. |
| 5 | `comm.py` | `/conversations`, `/messages`, `/notifications`, `/devices/token` | Direct messaging, read receipts, real-time notifications, FCM push token registration. |
| 6 | `ecosystem.py` | `/communities`, `/jobs`, `/mentorship/requests`, `/hubs` | Startup communities, job board, innovation hubs & accelerators (T-Hub, WE-Hub, etc.). |
| 7 | `events.py` | `GET/POST /events`, `/payments/razorpay/verify`, `/webhooks/razorpay`, `/tickets/check-in` | Event discovery, core event booking orders, Razorpay signature verification, gate check-in. |
| 8 | `tracking_sync.py` | `/events/tickets*`, `/mentors/bookings/sync*`, `/mentors/{key}/slots-config`, `/admin/tickets/{code}/check-in`, `/admin/tracking` | **Phase 9 live sync:** opaque QR event tickets, mentor booking records, weekly availability slots config, and unified Admin KPI dashboard feed. |
| 9 | `mentor_applications.py` | `/mentors/applications*`, `/mentors/profile/setup`, `/admin/applications*`, `/admin/email-logs` | **Phase 8 Mentor KYC:** application submission, Govt ID/education verification, dual email outbox (applicant + admin), and post-approval profile publishing. |
| 10 | `mentors.py` | `/mentors*`, `/mentors/{id}/slots`, `/mentors/bookings/me`, `PATCH /admin/mentors/{id}/verify` | Verified mentor marketplace, dynamic hourly/daily INR rates, slot listing, RBAC-protected admin verify. |
| 11 | `memberships.py` | `/memberships/plans`, `/me/membership*`, `/admin/memberships/*` | Free / Pro / Scale INR subscription tiers, promo preview pricing, checkout, cancel, and admin plan management. |
| 12 | `payments.py` | `POST/GET /orders`, `GET/POST /mandates*`, `POST /webhooks/{provider}` | **Unified Payment Engine:** enforces AutoPay **only** for `MEMBERSHIP`, One-Time **only** for `EVENT` & `MENTOR`, plus webhook ledger updates. |
| 13 | `integrations.py` | `GET /integrations`, `POST /{provider}/connect`, `POST /{provider}/sync`, `DELETE /{provider}` | Connects Google Calendar, Google Meet, and Notion accounts (interactive preview when OAuth keys are blank). |
| 14 | `admin.py` | `/admin/overview`, `/admin/settings`, `/admin/mentors/{id}/manage`, `/admin/broadcast`, `/admin/local-sync`, `WS /admin/ws/live` | Admin dashboard controls, live platform rules, broadcasts, and WebSocket real-time hub. |
| 15 | `admin_ops.py` | Moderation, offers/discounts, policies, audit endpoints | User moderation (90-day archive snapshots), coupon codes, legal policies (`Privacy`, `Terms`, `Safety`). |

### Database Migration History (`services/api/alembic/versions/`)

- `0001_phase2_auth_onboarding` — Users, roles, profiles, onboarding state
- `0002_phase3_social_core` — Posts, comments, reactions, connections, startups, sprints
- `0003_phase4_comm_notifications` — Conversations, messages, notifications, device tokens
- `0004_phase5_ecosystem` — Communities, jobs, mentorship requests, hubs
- `0005_phase6_events_payments` — Events, bookings, tickets, payment webhooks
- `0006_phase6b_mentors_integrations` — Mentor marketplace profiles, slots, bookings, connected apps
- `0007_phase6c_admin_ops` — Platform settings, offers, policies, moderation snapshots
- `0008_phase7_membership_plans` — Free/Pro/Scale membership plans & subscriptions
- `0009_phase7b_autopay_ledger` — AutoPay mandates, unified payment orders & invoices
- `0010_mentor_applications_kyc` — Mentor KYC applications, document refs & dual email logs
- `0011_tracking_sync` — `event_ticket_passes`, `mentor_booking_sync`, `mentor_slot_configs`

---

## 4. Services & Libraries Used by the API

### A. Core Backend Stack (`services/api/pyproject.toml`)
- **FastAPI `>=0.115`** — REST & WebSocket framework + automatic OpenAPI docs (`/docs`)
- **Uvicorn `[standard]`** — Async ASGI web server
- **SQLAlchemy `[asyncio] >=2.0.36`** — Async ORM for both SQLite (local) and PostgreSQL (prod)
- **Alembic `>=1.14`** — Repeatable, versioned DB schema migrations
- **`asyncpg` & `psycopg[binary]`** — High-performance async/sync PostgreSQL drivers
- **`aiosqlite`** *(dev only)* — Zero-config local SQLite async driver
- **Pydantic v2 & `pydantic-settings`** — Request/response validation and typed `.env` config loading
- **Firebase Admin SDK `>=6.6`** — Server-side verification of Firebase ID tokens (Google / Email / Phone OTP login)
- **Pytest, `pytest-asyncio`, `httpx`, `ruff`** *(dev)* — Automated API testing (23 passing tests) & linting

### B. Internal Domain Services (`services/api/app/services/`)
- `identity.py` — Users, onboarding & roles
- `social.py` — Feed, follow/connect graph, sprints, search
- `comm.py` — Chat messages, receipts & notifications
- `ecosystem.py` — Hubs, communities & jobs
- `events.py` — Event inventory, holds & ticket validation
- `mentors.py` — Slot logic, bookings, 15%/10% commission & 24h refund policy
- `email_service.py` — Transactional emails (`console_outbox` preview or live `smtp`)
- `kyc_storage.py` — Private document storage for Mentor Govt ID & education proofs
- `live_hub.py` — In-memory WebSocket broadcast fan-out (`event.ticket.updated`, `mentor.booking.updated`, `mentor.updated`, etc.)

### C. External Services (Local Preview vs Production)

| Capability | Local Dev (Free / ₹0) | Production (Paid / Managed) | `.env` Keys |
|---|---|---|---|
| **Database** | SQLite file (`sprintx_local.db`) | AWS RDS PostgreSQL or GCP Cloud SQL | `DATABASE_URL`, `DATABASE_SYNC_URL` |
| **Authentication** | Local preview mode (optional Firebase) | Firebase Auth + Admin SDK verification | `FIREBASE_PROJECT_ID`, `FIREBASE_CREDENTIALS_PATH` |
| **Payments** | Sandbox / Preview instant outcome | **Razorpay Live** (UPI, Cards, Wallets, AutoPay Mandates) | `RAZORPAY_KEY_ID`, `RAZORPAY_KEY_SECRET`, `RAZORPAY_WEBHOOK_SECRET` |
| **Transactional Email** | `console_outbox` (logged in DB & Admin Outbox) | AWS SES / SendGrid / Resend / SMTP | `EMAIL_PROVIDER=smtp`, `SMTP_HOST`, `SMTP_PORT`, `SMTP_USER`, `SMTP_PASS` |
| **Private KYC Storage** | `services/api/storage/private_kyc/` | Encrypted AWS S3 or GCP Cloud Storage bucket | `KYC_STORAGE_DIR` → swap to S3/GCS bucket adapter |
| **Google Meet / Calendar** | Interactive preview links | Google Cloud OAuth 2.0 credentials | `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET`, `GOOGLE_REDIRECT_URI` |
| **Notion Notes** | Interactive preview URLs | Notion Public Integration OAuth | `NOTION_CLIENT_ID`, `NOTION_CLIENT_SECRET`, `NOTION_REDIRECT_URI` |
| **Real-Time Multi-Node WS** | In-memory `live_hub.py` (1 server process) | **Redis Pub/Sub** (ElastiCache / Memorystore) | Added when scaling past 1 API container |

---

## 5. Do We Need Cloud Infrastructure to Run the API? (ఎప్పుడు & ఎందుకు కావాలి?)

### Short Answer
- **For Development / Demo on your laptop:** **NO cloud required** (`₹0/month`). Your laptop runs Uvicorn + SQLite + Admin static server + Android Emulator cleanly.
- **For Real Users on Play Store / App Store / Web:** **YES — Cloud Infrastructure is mandatory.**

### Why Cloud Infrastructure Is Required in Production
1. **Always-On Public HTTPS Endpoint:** Real phones cannot reach `http://127.0.0.1:8000` on your laptop; they need a public domain with TLS (`https://api.sprintxapp.com`).
2. **Reliable Managed Database:** SQLite locks on concurrent writes and disappears if a laptop/container restarts. PostgreSQL (RDS / Cloud SQL) gives automated daily backups, point-in-time recovery, and safe concurrent bookings.
3. **Zero-Downtime Scaling & WebSockets:** When traffic spikes during a Demo Day or ticket drop, containers auto-scale behind a Load Balancer with Redis Pub/Sub syncing WebSocket events across instances.
4. **Private Encrypted Storage & Backups:** Govt ID proofs uploaded by mentors **must** live in encrypted, non-public cloud object storage (S3 / GCS) — never inside a local folder.
5. **Security & Compliance:** Secrets Manager/KMS, WAF firewall, private VPC subnets, strict CORS domains, and CloudWatch/Cloud Logging audit trails protect user data & payment webhooks.

---

## 6. How to Integrate Cloud Infrastructure Step-by-Step

Our API is designed to run identically on **AWS** or **Google Cloud (GCP)** by changing environment variables in [services/api/.env.example](file:///Users/deepuminnu/Projects/project_flutterapp_sparintxapp/services/api/.env.example).

### Cloud Provider Mapping (AWS vs GCP)

| Layer | AWS (`ap-south-1` Mumbai — Primary Plan) | GCP (`asia-south1` Mumbai — Alternative) |
|---|---|---|
| **API Container Hosting** | ECS Fargate + ALB | Cloud Run |
| **PostgreSQL Database** | RDS PostgreSQL | Cloud SQL for PostgreSQL |
| **Cache / WS Fan-out** | ElastiCache Redis | Memorystore for Redis |
| **Private Files (KYC / Banners)** | S3 Private Bucket + CloudFront | Cloud Storage Private Bucket |
| **Transactional Email** | Amazon SES (SMTP) | SendGrid / Resend / SMTP relay |
| **Secrets Management** | AWS Secrets Manager + KMS | GCP Secret Manager |
| **DNS / SSL / Firewall** | Route 53 + ACM + AWS WAF | Cloud DNS + Managed SSL + Cloud Armor |
| **Logs & Monitoring** | CloudWatch Logs & Alarms | Cloud Logging & Error Reporting |

See the full approved AWS architecture diagram in [AWS_DEPLOYMENT.md](file:///Users/deepuminnu/Projects/project_flutterapp_sparintxapp/docs/deployment/AWS_DEPLOYMENT.md).

### Step-by-Step Production Deployment Flow

1. **Provision Database (`PostgreSQL`):**
   - Create RDS PostgreSQL (or Cloud SQL) inside a private subnet with daily backups enabled.
   - Set `DATABASE_URL` (`postgresql+asyncpg://...`) and `DATABASE_SYNC_URL` (`postgresql+psycopg://...`).
2. **Run Schema Migrations (Zero Data Loss):**
   ```bash
   cd services/api
   uv run alembic upgrade head
   ```
   - This applies all migrations `0001` → `0011_tracking_sync` cleanly on PostgreSQL.
3. **Configure Secrets (Never Commit `.env`):**
   - Copy keys from [services/api/.env.example](file:///Users/deepuminnu/Projects/project_flutterapp_sparintxapp/services/api/.env.example) into AWS Secrets Manager or GCP Secret Manager.
   - Set **`ENVIRONMENT=production`** (automatically enforces `AdminUserDep` RBAC on all `/admin/*` endpoints and disables local bypass checks).
   - Set exact **`CORS_ORIGINS`** to your real web & admin domains (remove `localhost`).
4. **Enable Live External Providers (When Ready):**
   - **Auth:** Attach Firebase Admin service account (`FIREBASE_PROJECT_ID`, `FIREBASE_CREDENTIALS_PATH`).
   - **Payments:** Add Razorpay live keys + webhook secret (`https://api.sprintxapp.com/api/v1/webhooks/razorpay`).
   - **Email:** Set `EMAIL_PROVIDER=smtp` and plug in AWS SES / Resend credentials.
   - **Storage:** Swap `kyc_storage.py` to write to an encrypted private S3/GCS bucket with IAM least-privilege access.
   - **OAuth:** Add production callback URLs for Google Calendar/Meet and Notion.
5. **Containerize & Deploy `services/api`:**
   - Run `uvicorn app.main:app --host 0.0.0.0 --port 8000` inside a Docker container on **ECS Fargate** (AWS) or **Cloud Run** (GCP).
   - Point Load Balancer health check to **`GET /api/v1/health/ready`**.
6. **Point Clients to Production Domain:**
   - Build Flutter app with `--dart-define=API_BASE_URL=https://api.sprintxapp.com/api/v1` (and `wss://api.sprintxapp.com/api/v1/admin/ws/live`).
   - Deploy `apps/admin` separately on an admin-only HTTPS origin (e.g., `admin.sprintxapp.com`).
7. **Post-Deploy Verification Checklist:**
   - [ ] `GET /api/v1/health` and `GET /api/v1/health/ready` return `200 OK`
   - [ ] Non-admin token calling `PATCH /api/v1/admin/mentors/{id}/verify` returns **`403 Forbidden`**
   - [ ] `POST /api/v1/orders` with `is_autopay: true` for `EVENT` or `MENTOR` returns **`400 Bad Request`**
   - [ ] Mentor KYC submission triggers dual emails (applicant + admin) and shows in Admin `Approvals`
   - [ ] Event checkout creates an opaque QR ticket (`SPX-TKT-*`) visible in Admin `Bookings → Event Tickets & QR`
   - [ ] WebSocket reconnects reliably & Admin check-in/refund updates mobile UI immediately

---

## 7. Related Documentation

- [AWS Deployment Topology](../deployment/AWS_DEPLOYMENT.md)
- [Environment Template (`services/api/.env.example`)](../../services/api/.env.example)
- [API Endpoints Reference](API_ENDPOINTS.md)
- [API Security](API_SECURITY.md)
- [Database Design](../database/DATABASE_DESIGN.md)

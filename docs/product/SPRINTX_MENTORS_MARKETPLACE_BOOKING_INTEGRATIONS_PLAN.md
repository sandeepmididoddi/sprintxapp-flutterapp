# SprintX – Mentors Marketplace, Booking & Integrations Plan

**Project:** SprintX  
**Module:** Mentors Marketplace & Appointment Booking  
**Platform:** Flutter + FastAPI + PostgreSQL/SQLite + AWS + Google APIs + Notion + Razorpay  
**Document Status:** Proposed – Pilot & Auto-Scale Ready (Pending Approval)  
**Version:** 1.1  
**Date:** December 25, 2026

> **Currency Note (INR):** All prices are in **Indian Rupees (₹ / INR)**. In the backend/database and Razorpay API, INR is stored as integer **paise** (`₹1 = 100 paise`, so `₹1,000 = 100000 paise`, `₹3,000 = 300000 paise`) purely to avoid floating-point rounding bugs. The Flutter UI **always** displays `₹1,000/hr`, `₹3,000/day`, etc.

---

## 1. Pilot Project Strategy (Zero / Minimum Fixed Cost) → Auto-Scale

### 1.1 Pilot Phase Targets (Day 1 – 100 Active Users / Low Daily Bookings)
- **Goal:** Keep fixed monthly cost **near ₹0** without exceeding any free-tier limits.
- **Google Meet (₹0):** Every mentor connects their **own Google account** — **no Workspace licenses purchased by SprintX**.
  - Free personal Google account: **1-on-1 calls up to 24 hours** (unlimited mentorship duration for solo sessions!) and group (3+) up to 60 min.
  - Only **2+ hour group** or **full-day group workshops** require the mentor to have an eligible Google One / Google AI 2 TB+ or Workspace plan.
- **Google Calendar API (₹0):** Standard free quota easily covers thousands of bookings/day (well above pilot volume).
- **Notion API (₹0):** Free tier (~3 req/sec average) easily handles pilot session-notes creation with async queue/retry.
- **Backend & Database Hosting (₹0 – Low Cost in Pilot):**
  - **Local / Dev:** SQLite (`sprintx_local.db`) + FastAPI local server (`₹0`).
  - **Pilot Cloud (AWS Free Tier / Render / Railway / EC2 `t2.micro` or `t3.micro` + Supabase/Neon free Postgres or RDS Free Tier):** stays `₹0` within free-tier allowances, or `₹1,200–₹3,300/month` once you exceed AWS free tier.
- **Scheduled Reminders (₹0 in Pilot):** Use in-process lightweight scheduler or AWS EventBridge Scheduler (14M free invocations/month!) + Firebase Cloud Messaging (`₹0` unlimited push notifications).
- **Payments:** Razorpay charges only per successful transaction (~2% + GST) — **₹0 fixed monthly cost**.

### 1.2 Soft Safety Limits for Pilot (Protecting Free-Tier Quotas)
- Soft cap: e.g., **1–3 bookings per user/day** (configurable via `.env`, zero code change needed to lift later).
- Rate-limit `/api/v1/mentors/bookings` & `/api/v1/integrations/*/sync` per user.
- Background retry queue with exponential backoff for Google Calendar & Notion so burst traffic never hits Notion 429 rate limits.
- **Decoupled Payment Confirmation:** Verified Razorpay payment **always** confirms the booking (`CONFIRMED`) even if Google Calendar / Meet / Notion APIs are temporarily slow or rate-limited (`calendar_status = PENDING`, `meet_status = PENDING`, `notion_status = PENDING`).

### 1.3 Auto-Scale Design (When Users & Bookings Grow)
Designed so moving from Pilot → Scale requires **config/infra changes only (zero Flutter or API contract rewrites)**:
1. **Database:** SQLite (Dev) → Free-tier Postgres (Pilot) → **AWS RDS PostgreSQL / Aurora Serverless v2** (auto-scales compute & storage).
2. **Backend API:** Single FastAPI instance → **AWS ECS Fargate / App Runner** (auto-scale on CPU/RPS) or API Gateway + Lambda behind load balancer.
3. **Async Jobs & Reminders:** FastAPI background tasks (Pilot) → **AWS SQS + EventBridge Scheduler** (durable retries, zero dropped Meet links or Notion pages).
4. **OAuth Token Encryption:** `.env` / Fernet key (Pilot) → **AWS KMS + Secrets Manager** (seamless swap via `TokenVault` interface).
5. **Caching & Rate Limiting:** In-memory (Pilot) → **Redis / ElastiCache** for hot mentor lists & slot availability lookups.
6. **Observability:** Structured JSON logs + CloudWatch alarms for payment webhooks, failed Meet links, and quota usage (>70% alert).

---

## 2. Google Meet Duration Rules & Subscription Requirements

| Google Account Plan | One-on-One | Group (3+) | Maximum Participants |
| --- | --- | --- | --- |
| Free personal account | 24 hours | 60 minutes | 100 |
| Eligible Google AI / Google One 2 TB+ | 24 hours | 24 hours | 100 |
| Workspace Individual | 24 hours | 24 hours | 150 |
| Business Starter | 24 hours | 24 hours | 100 |
| Business Standard | 24 hours | 24 hours | 150 |
| Business Plus | 24 hours | 24 hours | 500 |
| Enterprise Standard | 24 hours | 24 hours | 500 |
| Enterprise Plus | 24 hours | 24 hours | 1,000* |
| Education Fundamentals | 24 hours | 24 hours | 100 |
| Education Plus | 24 hours | 24 hours | 1,000* |

### SprintX Meeting Duration Strategy
| Session Type | Duration | Recommended Host Requirement |
| --- | --- | --- |
| Quick mentorship | 1 hour | Free Google account (1-on-1 or group) |
| Deep-dive session | 2 hours | Free Google account for 1-on-1; paid plan for group (3+) |
| Intensive workshop | 5 hours | Eligible paid plan for group |
| Full-day advisory | Up to 24 hours | Free for 1-on-1; eligible paid plan for group |

---

## 3. Estimated Monthly Infrastructure Costs

| Service | Pilot (Free Tier) | Growth (100+ active users, 3k–9k bookings/mo) | Purpose |
| --- | --- | --- | --- |
| Google Calendar API | ₹0 | ₹0 | Availability & event creation |
| Google Meet via Calendar API | ₹0 | ₹0 | Meet conference link generation |
| Notion API | ₹0 | ₹0 | Session notes & DB sync |
| Google Cloud Project (OAuth) | ₹0 | ₹0 | OAuth credentials & API activation |
| Firebase Cloud Messaging | ₹0 | ₹0 | Push notifications & reminders |
| AWS Backend + Database | ₹0 (Free tier / local) | ₹1,200–₹3,300 | API, Postgres, storage, security |
| Payment Gateway (Razorpay) | 0 fixed (~2%/txn) | ~2%–2.9%/txn | Payment processing |
| **Estimated Fixed Monthly Total** | **₹0** | **₹1,200–₹3,300** | Excluding transaction fees & taxes |

---

## 4. Key Architecture & Database Updates (Added from Research)

In addition to the core tables (`mentor_profiles`, `mentor_availability_slots`, `mentor_bookings`, `user_app_integrations`), `mentor_bookings` includes **independent integration statuses** so payment confirmation never rolls back on third-party hiccups:
- `payment_status`: `PENDING_PAYMENT` | `CONFIRMED` | `FAILED` | `REFUNDED`
- `calendar_status`: `NOT_REQUIRED` | `PENDING` | `SYNCED` | `FAILED`
- `meet_status`: `NOT_REQUIRED` | `PENDING` | `READY` | `FAILED`
- `notion_status`: `NOT_REQUIRED` | `PENDING` | `SYNCED` | `FAILED`
- `retry_count` (Integer) + `last_integration_error` (Text, nullable)

### Monetization Options
- **Model A (Recommended for MVP):** Free mentor registration + **10%–15% commission** per successful booking (or `0%` during Pilot launch).
- **Model B (Future Scale):** Optional SaaS plans (`Basic ₹999`, `Pro ₹1,499`, `Premium ₹1,999`/mo) with lower commission.

### Cancellation & Refund Policy (Pending Approval)
- `> 24 hours` before session: Full refund + slot auto-release.
- `< 24 hours` before session: Partial / no refund.
- Mentor cancellation: Full refund.
- Technical failure attributable to SprintX: Case-based full refund.

---

## 5. Implementation Phases
1. **Phase 1 – Database & Backend Foundation:** Migration `0006_phase6b_mentors_integrations.py`, models, independent integration statuses, rate limits (`PILOT_MAX_BOOKINGS_PER_USER_DAY`), routes.
2. **Phase 2 – Mentor Marketplace UI:** Replace `Startups` → `Mentors` in `HomeFeedScreen`, build `MentorsScreen` & `MentorProfileCard` (Pure Liquid Glassmorphism).
3. **Phase 3 – Booking & Payments:** `BookAppointmentScreen`, Hourly/Full-Day toggle, atomic slot hold, Razorpay order + HMAC verify, cancellation.
4. **Phase 4 – Google & Notion Integrations:** OAuth 2.0 + Calendar `conferenceDataVersion=1` (`hangoutsMeet`), Notion session-prep page, retry queue, local preview fallback.
5. **Phase 5 – Schedule & Notifications:** `MyScheduleScreen` monthly calendar, Upcoming cards, 1-hour reminders (FCM + EventBridge-ready hook).
6. **Phase 6 – Connected Apps & QA:** `IntegrationsScreen` bento UI, `ruff check`, `pytest`, `flutter analyze`, `flutter test`, `flutter build web --pwa-strategy=none`.

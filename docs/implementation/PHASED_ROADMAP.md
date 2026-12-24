# Phased Development Roadmap

**Status:** `APPROVED` roadmap | Active milestone: **Phase 1 — Foundation**

## Purpose and Scope

Defines SprintX's gated delivery phases, dependencies, deliverables, and approval gates. Phases must not be silently combined or skipped.

## Overall Development Phases

```mermaid
flowchart LR
    P0["Phase 0: Audit & Spec"] --> P1["Phase 1: Foundation"]
    P1 --> P2["Phase 2: Auth & Onboarding"]
    P2 --> P3["Phase 3: Core Social Platform"]
    P3 --> P4["Phase 4: Realtime & Notifications"]
    P4 --> P5["Phase 5: Ecosystem Modules"]
    P5 --> P6["Phase 6: Events, Payments & QR"]
    P6 --> P7["Phase 7: AI & MCP (Gemini)"]
    P7 --> P8["Phase 8: Production Readiness"]
```

## Phase Breakdown

| Phase | Deliverables | Approval Gate Before Starting Next Phase | Status |
|---|---|---|---|
| **Phase 0** — Audit & Spec | Repo audit, documentation set (38/41 docs), toolchain setup | Explicit approval to start Phase 1 | `IMPLEMENTED` |
| **Phase 1** — Foundation | Monorepo layout, `services/api`, `services/realtime`, `services/worker`, `services/ai` placeholder, `apps/mobile`, `apps/web` (`user` + `admin` + shared pkgs), Docker Compose, Terraform stubs, local-safe CI | Phase 1 tests/checks green + approval for Phase 2 screens & Firebase config | `IMPLEMENTED` |
| **Phase 2** — Auth & Onboarding | Firebase Admin SDK wired (`sprintx-dev`), `0001_phase2_auth_onboarding` migration, internal UUID mapping, RBAC guard, onboarding/profile/account-deletion APIs, live Firebase Auth + Google Sign-In wired into Flutter Auth & Onboarding screens | Web `FIREBASE_WEB_APP_ID` (for Web auth), Android debug SHA-1 (for Android Google Sign-In), Postgres migration dry-run | `IMPLEMENTED` |
| **Phase 3** — Core Social | `0002_phase3_social_core` migration, profiles/startups/sprints/feed/reactions/comments/follows/connections/search/media-contract APIs, Flutter 5-tab Figma shell (`Home`, `Explore`, `Publish`, `Community` stub, `Profile` + Sprint pitch sheet) | Live PostgreSQL + S3 bucket presign wiring + connecting mobile UI to live API | `IMPLEMENTED` (UI uses local sample state until Postgres/S3 live) |
| **Phase 4** — Communication | `0003_phase4_comm_notifications` migration, durable chat + idempotency + receipts + outbox + notifications + FCM device-token APIs, `services/realtime` WebSocket heartbeat/room broadcast, Flutter Notifications (`All`/`Mentions`/`Replies` + swipe archive) & Chat UI | Production Redis pub/sub fan-out, WS token verification & FCM/SES worker relay | `IMPLEMENTED` (UI sample state + in-process WS hub for local dev) |
| **Phase 5** — Ecosystem | `0004_phase5_ecosystem` migration, Communities (`Request Join` + owner approve), Jobs (idempotent apply), Mentorship requests (mentor respond), Hubs APIs & Flutter Ecosystem tab | Connect Flutter UI to live Postgres APIs | `IMPLEMENTED` (UI sample state) |
| **Phase 6** — Events & Payments | `0005_phase6_events_payments` migration, integer-paise bookings (`Idempotency-Key`), Razorpay HMAC verify & webhook deduplication, opaque QR token issuance, atomic one-time check-in, refunds & Flutter Events/Checkout/QR UI | Live Razorpay SDK keys + MapLibre tile provider selection | `IMPLEMENTED` (UI preview; Razorpay secrets pending) |
| **Phase 7** — AI & MCP | Parked template under `services/ai/` and commented mobile hook (`FourIPathScreen`) for future rollout | Explicit approval + `GEMINI_API_KEY` secret in AWS Secrets Manager | `PLANNED` (parked template) |
| **Phase 8** — Production Readiness | CI extended to all 4 Python services + web + Flutter, release checklist & security guardrails documented | Load test, live RDS Postgres dry-run, Terraform prod review, and release sign-off in [RELEASE_CHECKLIST.md](RELEASE_CHECKLIST.md) | `IN PROGRESS` (local checks ready; AWS provisioning pending) |

## Open Questions

- Which exact subset of Phases 2–6 constitutes the first public MVP release.

## Related Documents

- [MVP Acceptance Criteria](MVP_ACCEPTANCE_CRITERIA.md)
- [Testing Strategy](TESTING_STRATEGY.md)
- [Release Checklist](RELEASE_CHECKLIST.md)

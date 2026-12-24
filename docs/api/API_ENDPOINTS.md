# API Endpoints Catalogue

**Status:** Only Phase 1 health endpoints are `IMPLEMENTED`. All other entries are `PLANNED` conceptual routes — do **not** assume unimplemented routes exist.

## Purpose and Scope

Tracks SprintX REST API endpoints and WebSocket endpoints by module, authentication requirement, and implementation status.

## Implemented Endpoints (Phase 1 & Phase 2)

| Service | Method & Path | Auth | Response Summary | Status |
|---|---|---|---|---|
| `services/api` | `GET /api/v1/health` | Public | `{ status, service, environment, version }` | `IMPLEMENTED` |
| `services/api` | `GET /api/v1/health/ready` | Public | Readiness check payload (optional DB check) | `IMPLEMENTED` |
| `services/api` | `POST /api/v1/auth/session` | Bearer (Firebase ID token) | Verifies token via Firebase Admin SDK (`sprintx-dev`), maps/creates internal SprintX UUID + `member` role | `IMPLEMENTED` |
| `services/api` | `GET /api/v1/me` | Bearer | Current SprintX user, email, roles, profile | `IMPLEMENTED` |
| `services/api` | `POST /api/v1/onboarding/complete` | Bearer | Saves onboarding & Figma persona fields, sets `onboarding_completed` | `IMPLEMENTED` |
| `services/api` | `PATCH /api/v1/me/profile` | Bearer | Updates profile fields (bio, headline, education, experience, etc.) | `IMPLEMENTED` |
| `services/api` | `DELETE /api/v1/me` | Bearer | Soft-deletes current account (`status=DELETED`, audit logged) | `IMPLEMENTED` |
| `services/api` | `GET /api/v1/admin/users` | Bearer (`admin` / `moderator`) | Paginated user summaries demonstrating server-side RBAC | `IMPLEMENTED` |
| `services/api` | `GET /api/v1/users/{user_id}` | Bearer | Public profile with follower/connection/article stats | `IMPLEMENTED` |
| `services/api` | `POST/DELETE /api/v1/users/{user_id}/follow` | Bearer | Follow / unfollow (self-follow rejected with 422) | `IMPLEMENTED` |
| `services/api` | `POST /api/v1/connections/request`, `POST /api/v1/connections/{id}/respond` | Bearer | Connection request & recipient-only accept/decline | `IMPLEMENTED` |
| `services/api` | `GET /api/v1/explore`, `GET /api/v1/search?q=` | Bearer | Recommended users, connections, startups & search | `IMPLEMENTED` |
| `services/api` | `GET/POST /api/v1/posts`, `GET/DELETE /api/v1/posts/{id}` | Bearer | Feed (category/tab/search), author-only delete | `IMPLEMENTED` |
| `services/api` | `POST /api/v1/posts/{id}/reactions`, `GET/POST /api/v1/posts/{id}/comments` | Bearer | Toggle `LIKE`/`BOOKMARK` and post comments | `IMPLEMENTED` |
| `services/api` | `GET/POST /api/v1/startups`, `GET/POST /api/v1/sprints`, `PATCH /api/v1/sprints/{id}` | Bearer | Startups & Sprint milestones (owner-only updates) | `IMPLEMENTED` |
| `services/api` | `POST /api/v1/media/upload-url` | Bearer | MIME/size validation & metadata record (S3 presign pending bucket) | `IMPLEMENTED` (stub) |
| `services/api` | `GET/POST /api/v1/conversations`, `GET/POST /api/v1/conversations/{id}/messages` | Bearer (member-only) | Durable chat history & idempotent send (`client_message_id` + outbox) | `IMPLEMENTED` |
| `services/api` | `POST /api/v1/messages/{id}/receipt` | Bearer (member-only) | Upsert `DELIVERED`/`READ` receipt | `IMPLEMENTED` |
| `services/api` | `GET /api/v1/notifications?tab=`, `POST /api/v1/notifications/{id}/{read,archive}` | Bearer (owner-only) | `all`/`mentions`/`replies` inbox, read & archive | `IMPLEMENTED` |
| `services/api` | `POST /api/v1/devices/token` | Bearer | Register FCM device token (`android`/`ios`/`web`) | `IMPLEMENTED` |
| `services/api` | `GET/POST /api/v1/communities`, `/join`, `/members/{uid}/approve` | Bearer (owner approve) | Communities & join-request approval | `IMPLEMENTED` |
| `services/api` | `GET/POST /api/v1/jobs`, `POST /api/v1/jobs/{id}/apply` | Bearer | Jobs & idempotent applications | `IMPLEMENTED` |
| `services/api` | `GET/POST /api/v1/mentorship/requests`, `/{id}/respond` | Bearer (mentor respond) | Mentorship request lifecycle | `IMPLEMENTED` |
| `services/api` | `GET/POST /api/v1/hubs` | Bearer | Universities, accelerators & innovation hubs | `IMPLEMENTED` |
| `services/api` | `GET/POST /api/v1/events`, `POST /api/v1/events/{id}/bookings` | Bearer (`Idempotency-Key`) | Event discovery & integer-paise bookings | `IMPLEMENTED` |
| `services/api` | `POST /api/v1/payments/razorpay/verify`, `POST /api/v1/webhooks/razorpay` | Bearer / HMAC Webhook | Signature check & event-ID deduplication | `IMPLEMENTED` |
| `services/api` | `POST /api/v1/tickets/check-in`, `POST /api/v1/bookings/{id}/refund` | Organizer / Owner | Atomic one-time QR check-in & refund transition | `IMPLEMENTED` |
| `services/realtime` | `GET /health`, `WS /ws/chat/{conversation_id}` | Public (token/membership hardening in prod) | Health, ping/pong heartbeat & room broadcast | `IMPLEMENTED` |

## Planned Endpoint Groups (Future Phases — Exact Schemas TBD per Phase)

| Module | Representative Capabilities | Auth | Phase | Status |
|---|---|---|---|---|
| `admin` | Moderation queue, user role management, audit logs, broadcasts | Admin / Moderator RBAC | Phase 2–6 | `PLANNED` |

## Razorpay Payment & QR Ticket Sequence (Reference)

```mermaid
sequenceDiagram
    actor User
    participant Client
    participant API as services/api
    participant RP as Razorpay
    participant DB as PostgreSQL
    actor Organizer

    User->>Client: Choose ticket tier
    Client->>API: Create reservation + order (Idempotency-Key)
    API->>DB: Reserve seats (PENDING)
    API->>RP: Create order (paise)
    API-->>Client: Order reference
    Client->>RP: Checkout payment
    Client->>API: Verify payment signature
    RP->>API: Webhook callback
    API->>API: Verify HMAC & dedupe event ID
    API->>DB: Confirm booking + issue opaque QR ticket
    Organizer->>API: Scan QR token (atomic check-in)
    API->>DB: Update ISSUED -> CHECKED_IN
    API-->>Organizer: Check-in result
```

## Open Questions

- Exact URL paths, request DTOs, and response envelopes will be finalized at the start of each phase before implementation.

## Related Documents

- [API Standards](API_STANDARDS.md)
- [API Security](API_SECURITY.md)
- [User Journeys](../product/USER_JOURNEYS.md)

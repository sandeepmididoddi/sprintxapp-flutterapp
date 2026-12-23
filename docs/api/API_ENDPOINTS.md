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
| `services/realtime` | `GET /health` | Public | `{ status, service, environment }` | `IMPLEMENTED` |

## Planned Endpoint Groups (Future Phases — Exact Schemas TBD per Phase)

| Module | Representative Capabilities | Auth | Phase | Status |
|---|---|---|---|---|
| `startups` | CRUD, team members, product launches | Bearer / Role | Phase 3 | `PLANNED` |
| `feed` | Posts, likes, comments, shares, moderation reports | Bearer | Phase 3 | `PLANNED` |
| `media` | Presigned S3 upload/confirm/download URL | Bearer | Phase 3 | `PLANNED` |
| `chat` | Conversation list, history pagination, WebSocket connect | Bearer + Membership | Phase 4 | `PLANNED` |
| `notifications` | Inbox list, mark read, device token registration | Bearer | Phase 4 | `PLANNED` |
| `ecosystem` | Communities, projects, jobs, mentorship, investors, hubs | Bearer / Role | Phase 5 | `PLANNED` |
| `events` / `payments` / `tickets` | Event discovery, booking reservation, Razorpay order/verify/webhook, QR check-in | Bearer / HMAC Webhook / Organizer | Phase 6 | `PLANNED` |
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

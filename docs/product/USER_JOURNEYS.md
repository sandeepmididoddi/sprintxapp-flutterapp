# User Journeys

**Status:** `APPROVED` flow blueprints | Implementation: `PLANNED` (Phases 2–6)

## Purpose and Scope

Documents the core end-to-end SprintX user journeys to align UX screens, backend workflows, edge cases, and acceptance criteria.

## Core Journeys

### 1. Registration & Onboarding (Phase 2)
1. User selects a Firebase-backed sign-in provider.
2. Client obtains Firebase ID token and calls backend bootstrap endpoint.
3. Backend verifies ID token, creates or resolves internal SprintX user UUID, and returns account state.
4. New user completes profile onboarding (role/interests, display name, bio, location).
5. Backend validates, persists profile, and redirects to the home experience.

### 2. Networking & Publishing (Phase 3)
1. Authenticated user creates a post (optional media uploaded via S3 presigned URL).
2. Post passes validation and persists in PostgreSQL.
3. Other users discover the post in feed/search, like/comment/share, follow authors, or send connection requests.
4. Interactions emit outbox notification events after transaction commit.

### 3. Discovery (Phases 3 & 5)
1. User searches people, startups, communities, jobs, mentors, or events via `/api/v1/` search endpoints (PostgreSQL FTS + `pg_trgm`).
2. Filters narrow results by category, role, or location (MapLibre view where relevant in Phase 6).

### 4. Realtime Messaging (Phase 4)
1. Authenticated user opens a conversation; client connects to `services/realtime` WebSocket with verified auth token.
2. Backend checks conversation membership and persists message in PostgreSQL before acknowledging.
3. Redis pub/sub fans out message to active sockets; offline recipients receive push notifications via worker/FCM.
4. Delivery/read receipts sync across reconnects.

### 5. Event Booking, Razorpay Payment & QR Ticket Issuance (Phase 6)

```mermaid
sequenceDiagram
    actor User
    participant Client as Mobile / Web Client
    participant API as services/api (FastAPI)
    participant DB as RDS PostgreSQL
    participant RP as Razorpay
    actor Org as Event Organizer

    User->>Client: Select event & ticket tier
    Client->>API: POST booking / order request (Idempotency-Key)
    API->>DB: Verify availability & create PENDING reservation
    API->>RP: Create Razorpay Order (amount in paise)
    RP-->>API: razorpay_order_id
    API->>DB: Store order reference
    API-->>Client: Order details (no secret keys)
    Client->>RP: Open Razorpay Checkout
    RP-->>Client: Payment callback (payment_id, signature)
    Client->>API: Verify payment signature
    RP->>API: Webhook (payment.captured / failed)
    API->>API: Verify HMAC signature & deduplicate event ID
    API->>DB: Idempotently confirm booking & issue opaque QR ticket
    API-->>Client: Confirmed booking + ticket
    Org->>Client: Scan attendee QR code
    Client->>API: POST check-in (opaque token)
    API->>DB: Atomic one-time status transition (ISSUED -> CHECKED_IN)
    API-->>Org: Valid / Already used / Invalid
```

**Safety rules:**
- QR codes contain **only** an opaque ticket identifier or securely signed token — never PII or payment data.
- Tickets are **never** issued solely from a client callback without backend signature verification or verified webhook confirmation.
- Refunds, cancellations, expired reservations, and duplicate webhooks are reconciled idempotently.

## Open Questions

- Refund window rules and cancellation fees per event organizer policy.
- Reservation hold TTL (e.g., minutes before unpaid seats return to inventory).
- Whether guest checkout (no account) is permitted for free or paid events.

## Related Documents

- [Screen Inventory](SCREEN_INVENTORY.md)
- [API Endpoints](../api/API_ENDPOINTS.md)
- [Realtime Architecture](../architecture/REALTIME_ARCHITECTURE.md)

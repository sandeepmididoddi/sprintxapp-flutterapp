# Entity-Relationship Diagram (Planned Domain Model)

**Status:** `PLANNED` conceptual model — **no domain migrations applied in Phase 1 Foundation**.

## Purpose and Scope

Visualizes the planned high-level PostgreSQL entity relationships and cardinality across SprintX's phased domains. Exact column definitions will be finalized and approved per phase before creating Alembic migrations.

```mermaid
erDiagram
    USERS ||--o{ USER_AUTH_IDENTITIES : maps
    USERS ||--|| USER_PROFILES : has
    USERS ||--o{ USER_ROLES : assigned
    ROLES ||--o{ USER_ROLES : grants

    USERS ||--o{ STARTUP_MEMBERS : joins
    STARTUPS ||--o{ STARTUP_MEMBERS : includes
    USERS ||--o{ POSTS : authors
    STARTUPS ||--o{ POSTS : publishes
    POSTS ||--o{ COMMENTS : receives
    POSTS ||--o{ REACTIONS : receives
    POSTS ||--o{ POST_MEDIA : attaches
    MEDIA_ASSETS ||--o{ POST_MEDIA : referenced_by

    USERS ||--o{ CONVERSATION_MEMBERS : participates
    CONVERSATIONS ||--o{ CONVERSATION_MEMBERS : has
    CONVERSATIONS ||--o{ MESSAGES : contains
    USERS ||--o{ MESSAGES : sends

    EVENTS ||--o{ TICKET_TIERS : offers
    USERS ||--o{ BOOKINGS : places
    TICKET_TIERS ||--o{ BOOKINGS : reserves
    BOOKINGS ||--o{ PAYMENT_ORDERS : billed_by
    BOOKINGS ||--o{ TICKETS : issues

    USERS ||--o{ NOTIFICATIONS : receives
    USERS ||--o{ DEVICE_TOKENS : registers
    USERS ||--o{ AUDIT_LOGS : actor
```

## Notes on Cardinality & Ownership

- `USERS.id` (UUID) is the internal SprintX identity referenced by all domain tables; `USER_AUTH_IDENTITIES` maps `(provider, provider_uid)` (e.g., Firebase UID) to `USERS.id`.
- `WEBHOOK_EVENTS` (standalone idempotency log keyed by provider + event ID) and `OUTBOX_EVENTS` (transactional relay queue) support safe retries without polluting domain entities.
- `TICKETS` stores an opaque identifier/token hash rather than raw PII or payment details.

## Open Questions

- Multi-tenant ownership rules for university hubs and accelerator cohorts (Phase 5).
- Whether startup posts belong solely to `POSTS` with nullable `startup_id` or a dedicated entity.

## Related Documents

- [Database Design](DATABASE_DESIGN.md)
- [Data Dictionary](DATA_DICTIONARY.md)

# Database Design

**Status:** `APPROVED` conventions | Foundation Alembic setup `IMPLEMENTED` (no domain tables created yet)

## Purpose and Scope

Defines SprintX's PostgreSQL standards, planned domain groupings, indexing/search strategy, migration rules, and retention guidelines.

## Database Conventions (`APPROVED`)

- **Engine:** AWS RDS PostgreSQL (`ap-south-1`).
- **Extensions:** `pg_trgm` and built-in full-text search initially; `pgvector` reserved for Phase 7 AI embeddings.
- **Primary Keys:** UUID (`uuid4` / `gen_random_uuid()`) across domain tables.
- **Timestamps:** `TIMESTAMPTZ` stored strictly in **UTC** (`created_at`, `updated_at`, optional `deleted_at`).
- **Money (INR):** Integer **paise** (`BIGINT` or `INTEGER`, e.g., ₹499.00 = `49900`). Never use `FLOAT`/`REAL`.
- **Naming:** `snake_case`, plural table names, explicit foreign key/index/constraint names.
- **Migrations:** Alembic only (`services/api/alembic/`). Never edit production schemas manually.

## Planned Domain Groupings (Not Yet Migrated)

| Phase | Domain Group | Planned Core Tables (Indicative) |
|---|---|---|
| Phase 2 | Identity & RBAC | `users`, `user_auth_identities`, `roles`, `user_roles`, `user_profiles`, `audit_logs` |
| Phase 3 | Social & Media | `startups`, `startup_members`, `media_assets`, `posts`, `post_media`, `comments`, `reactions`, `follows`, `connections` |
| Phase 4 | Chat & Notifications | `conversations`, `conversation_members`, `messages`, `message_receipts`, `notifications`, `device_tokens`, `outbox_events` |
| Phase 5 | Ecosystem | `communities`, `community_members`, `projects`, `jobs`, `job_applications`, `mentorship_requests`, `hubs` |
| Phase 6 | Events & Payments | `events`, `ticket_tiers`, `bookings`, `payment_orders`, `webhook_events`, `tickets`, `refunds` |
| Phase 7 | AI | `embeddings` (`pgvector`) |

> **Important:** Per Section 12, future module tables are **not** created during Phase 1 Foundation. Each phase introduces reviewed Alembic migrations.

## Integrity, Indexing & Retention

- Unique constraints on external idempotency keys (`razorpay_event_id`, `client_message_id`, booking idempotency keys).
- Atomic conditional `UPDATE` for ticket check-in (`WHERE status = 'ISSUED'`) and inventory decrements.
- Soft-delete or anonymization flows for account deletion requests, preserving required financial/audit records.
- Partial/composite indexes designed alongside real query plans; avoid speculative over-indexing.

## Open Questions

- Partitioning strategy for `messages`, `notifications`, and `audit_logs` once volume justifies it.
- Exact statutory retention window for payment/invoice/audit records in India.

## Related Documents

- [ER Diagram](ER_DIAGRAM.md)
- [Data Dictionary](DATA_DICTIONARY.md)
- [Backup & Disaster Recovery](../deployment/BACKUP_AND_DISASTER_RECOVERY.md)

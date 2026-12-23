# Data Dictionary

**Status:** `PLANNED` — Phase 1 Foundation creates Alembic infrastructure only and does not invent or deploy business tables yet.

## Purpose and Scope

Tracks every PostgreSQL table's purpose, columns, types, constraints, sensitivity, ownership, and retention policy as tables are approved and migrated.

## Foundation Status

| Table | Phase | Status | Notes |
|---|---|---|---|
| `alembic_version` | Phase 1 | `PLANNED` (on first migration) | Standard Alembic schema revision tracker |

## Planned Key Conventions (Applied When Tables Are Approved)

| Standard Field | Type | Constraint | Sensitivity | Description |
|---|---|---|---|---|
| `id` | `UUID` | `PRIMARY KEY` | Internal | SprintX-owned immutable identifier |
| `created_at` | `TIMESTAMPTZ` | `NOT NULL DEFAULT now()` | Internal | UTC creation timestamp |
| `updated_at` | `TIMESTAMPTZ` | `NOT NULL DEFAULT now()` | Internal | UTC last-modified timestamp |
| `deleted_at` | `TIMESTAMPTZ` | `NULL` | Internal | Soft-delete marker where applicable |
| `*_amount_paise` | `BIGINT` | `CHECK (>= 0)` | Financial | INR monetary amount in integer paise |
| `provider_uid` | `TEXT` | `UNIQUE(provider, provider_uid)` | Sensitive / PII | External auth identity (e.g., Firebase UID) |
| `email` | `CITEXT` / `TEXT` | Unique per policy | PII | Contact email (never placed in QR codes) |
| `ticket_token_hash` | `TEXT` | `UNIQUE` | Security | Hash of opaque QR ticket token |
| `idempotency_key` | `TEXT` | `UNIQUE` (scoped) | Internal | Prevents duplicate writes/bookings/webhooks |

## Sensitivity Classes

- **Public:** Intentionally visible public profile/startup/event fields.
- **Internal:** Non-PII operational metadata, IDs, status enums.
- **PII:** Email, phone, legal name, private messages, device tokens, location history.
- **Financial:** Razorpay order/payment IDs, amounts, refunds, invoices (never raw card/UPI creds — handled by Razorpay).
- **Security:** Token hashes, audit trails, webhook deduplication records.

## Maintenance Rule

Whenever a Phase 2+ Alembic migration adds or changes a table, this document **must** be updated in the same PR with exact column names, types, constraints, indexes, sensitivity, and deletion behavior.

## Open Questions

- Exact field lists for `users`, `user_profiles`, and `audit_logs` to be confirmed before Phase 2 migration PR.

## Related Documents

- [Database Design](DATABASE_DESIGN.md)
- [ER Diagram](ER_DIAGRAM.md)
- [Data Privacy](../security/DATA_PRIVACY.md)

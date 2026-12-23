# Data Dictionary

**Status:** `PLANNED` — Phase 1 Foundation creates Alembic infrastructure only and does not invent or deploy business tables yet.

## Purpose and Scope

Tracks every PostgreSQL table's purpose, columns, types, constraints, sensitivity, ownership, and retention policy as tables are approved and migrated.

## Phase 2 Schema (`0001_phase2_auth_onboarding`) — `IMPLEMENTED`

| Table | Primary Key | Key Columns & Constraints | Sensitivity | Status |
|---|---|---|---|---|
| `users` | `id` (`UUID`) | `status` (`ACTIVE`/`SUSPENDED`/`DELETED`), `onboarding_completed`, `created_at`, `updated_at`, `deleted_at` | Internal | `IMPLEMENTED` |
| `user_auth_identities` | `id` (`UUID`) | `user_id` FK→`users.id` (CASCADE), `provider`, `provider_uid`, `email`, `email_verified`, `UNIQUE(provider, provider_uid)` | PII / Security | `IMPLEMENTED` |
| `user_profiles` | `user_id` (`UUID` FK→`users.id`) | `first_name`, `last_name`, `display_name`, `username` (`UNIQUE`), `date_of_birth`, `phone_number`, `gender`, `education`, `experience`, `headline`, `bio`, `location`, `primary_persona`, `interests` (`JSON`) | PII / Public selective | `IMPLEMENTED` |
| `roles` | `id` (`UUID`) | `name` (`UNIQUE`), `description` | Internal | `IMPLEMENTED` |
| `user_roles` | `id` (`UUID`) | `user_id` FK→`users.id`, `role_id` FK→`roles.id`, `granted_by`, `UNIQUE(user_id, role_id)` | Security | `IMPLEMENTED` |
| `audit_logs` | `id` (`UUID`) | `actor_user_id` FK→`users.id` (`SET NULL`), `action`, `target_type`, `target_id`, `metadata_json`, `request_id`, `created_at` | Security | `IMPLEMENTED` |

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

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

## Phase 3 Schema (`0002_phase3_social_core`) — `IMPLEMENTED`

| Table | Primary Key | Key Columns & Constraints | Sensitivity | Status |
|---|---|---|---|---|
| `startups` | `id` (`UUID`) | `owner_user_id` FK→`users.id`, `name`, `slug` (`UNIQUE`), `category`, `stage` (`IDEATION`/`MVP`/`SEED_FUND`/`READY`) | Public selective | `IMPLEMENTED` |
| `startup_members` | `id` (`UUID`) | `startup_id`, `user_id`, `role`, `UNIQUE(startup_id, user_id)` | Internal | `IMPLEMENTED` |
| `media_assets` | `id` (`UUID`) | `owner_user_id`, `purpose`, `mime_type`, `size_bytes`, `object_key` (`UNIQUE`), `status` | Internal | `IMPLEMENTED` |
| `posts` | `id` (`UUID`) | `author_user_id`, `startup_id`, `title`, `body`, `category`, `location`, `created_at` | Public selective | `IMPLEMENTED` |
| `post_media` | `id` (`UUID`) | `post_id`, `media_id`, `sort_order`, `UNIQUE(post_id, media_id)` | Internal | `IMPLEMENTED` |
| `comments` | `id` (`UUID`) | `post_id`, `author_user_id`, `body`, `created_at` | Public selective | `IMPLEMENTED` |
| `reactions` | `id` (`UUID`) | `post_id`, `user_id`, `kind` (`LIKE`/`BOOKMARK`), `UNIQUE(post_id, user_id, kind)` | Internal | `IMPLEMENTED` |
| `follows` | `id` (`UUID`) | `follower_user_id`, `target_user_id`, `UNIQUE`, `CHECK(follower != target)` | Internal | `IMPLEMENTED` |
| `connections` | `id` (`UUID`) | `requester_user_id`, `addressee_user_id`, `status`, `UNIQUE`, `CHECK(requester != addressee)` | Internal | `IMPLEMENTED` |
| `sprints` | `id` (`UUID`) | `owner_user_id`, `startup_id`, `title`, `stage`, `problem`, `solution`, `prototype`, `market_research`, `pilot_programs`, `funding`, `pitchdeck_locked` | Public selective / locked deck | `IMPLEMENTED` |

## Phase 4 Schema (`0003_phase4_comm_notifications`) — `IMPLEMENTED`

| Table | Primary Key | Key Columns & Constraints | Sensitivity | Status |
|---|---|---|---|---|
| `conversations` | `id` (`UUID`) | `is_group`, `title`, `created_at`, `updated_at` | Private | `IMPLEMENTED` |
| `conversation_members` | `id` (`UUID`) | `conversation_id`, `user_id`, `UNIQUE(conversation_id, user_id)` | Private | `IMPLEMENTED` |
| `messages` | `id` (`UUID`) | `conversation_id`, `sender_user_id`, `client_message_id`, `body`, `UNIQUE(sender_user_id, client_message_id)` | Private | `IMPLEMENTED` |
| `message_receipts` | `id` (`UUID`) | `message_id`, `user_id`, `status` (`DELIVERED`/`READ`), `UNIQUE(message_id, user_id)` | Private | `IMPLEMENTED` |
| `notifications` | `id` (`UUID`) | `recipient_user_id`, `actor_user_id`, `category`, `title`, `body`, `action_type`, `is_read`, `archived` | Private | `IMPLEMENTED` |
| `device_tokens` | `id` (`UUID`) | `user_id`, `platform`, `token` (`UNIQUE`) | Security / PII | `IMPLEMENTED` |
| `outbox_events` | `id` (`UUID`) | `event_type`, `payload_json`, `status`, `attempts`, `created_at`, `published_at` | Internal | `IMPLEMENTED` |

## Phase 5 Schema (`0004_phase5_ecosystem`) — `IMPLEMENTED`

| Table | Primary Key | Key Columns & Constraints | Sensitivity | Status |
|---|---|---|---|---|
| `communities` | `id` (`UUID`) | `owner_user_id`, `name`, `slug` (`UNIQUE`), `category`, `members_count` | Public selective | `IMPLEMENTED` |
| `community_members` | `id` (`UUID`) | `community_id`, `user_id`, `role`, `status`, `UNIQUE(community_id, user_id)` | Internal | `IMPLEMENTED` |
| `jobs` | `id` (`UUID`) | `poster_user_id`, `startup_id`, `title`, `company_name`, `location`, `job_type`, `is_active` | Public selective | `IMPLEMENTED` |
| `job_applications` | `id` (`UUID`) | `job_id`, `applicant_user_id`, `note`, `status`, `UNIQUE(job_id, applicant_user_id)` | PII | `IMPLEMENTED` |
| `mentorship_requests` | `id` (`UUID`) | `mentee_user_id`, `mentor_user_id`, `topic`, `status`, `CHECK(mentee != mentor)` | Private | `IMPLEMENTED` |
| `hubs` | `id` (`UUID`) | `name`, `hub_type`, `location`, `description`, `website_url` | Public | `IMPLEMENTED` |

## Phase 6 Schema (`0005_phase6_events_payments`) — `IMPLEMENTED`

| Table | Primary Key | Key Columns & Constraints | Sensitivity | Status |
|---|---|---|---|---|
| `events` | `id` (`UUID`) | `organizer_user_id`, `title`, `venue`, `city`, `starts_at`, `ends_at` | Public | `IMPLEMENTED` |
| `ticket_tiers` | `id` (`UUID`) | `event_id`, `name`, `price_paise` (`BIGINT >= 0`), `capacity`, `sold_count` | Public / Financial | `IMPLEMENTED` |
| `bookings` | `id` (`UUID`) | `event_id`, `tier_id`, `user_id`, `idempotency_key`, `amount_paise`, `status` | Financial | `IMPLEMENTED` |
| `payment_orders` | `id` (`UUID`) | `booking_id` (`UNIQUE`), `provider`, `provider_order_id`, `provider_payment_id`, `amount_paise`, `status` | Financial | `IMPLEMENTED` |
| `webhook_events` | `id` (`UUID`) | `provider`, `event_id`, `event_type`, `UNIQUE(provider, event_id)` | Security | `IMPLEMENTED` |
| `tickets` | `id` (`UUID`) | `booking_id`, `event_id`, `owner_user_id`, `opaque_token_hash` (`UNIQUE`), `status`, `checked_in_at` | Security | `IMPLEMENTED` |
| `refunds` | `id` (`UUID`) | `booking_id`, `amount_paise`, `reason`, `created_at` | Financial | `IMPLEMENTED` |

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

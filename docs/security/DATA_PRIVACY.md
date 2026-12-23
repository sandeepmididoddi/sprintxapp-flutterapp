# Data Privacy & Residency

**Status:** `APPROVED` principles | Provider contracts & data flows require legal/operational verification prior to launch.

## Purpose and Scope

Documents SprintX's data classification, India-first hosting stance, external processor transfers, retention/deletion expectations, and privacy controls.

## Data Residency Principle

Primary AWS infrastructure is planned for **`ap-south-1` (Mumbai, India)**. However, **do not claim that all SprintX data stays exclusively in India**, because external processors may process or store data outside India depending on configuration and provider terms:

| Processor / Service | Purpose | Location Verification Needed |
|---|---|---|
| AWS (`ap-south-1`) | Primary DB, Redis, S3, ECS, SQS, SES, logs | Primary region: Mumbai (verify CloudFront edge & SES specifics) |
| Firebase Auth & FCM | Authentication & push delivery | Verify Google/Firebase processing locations & DPA |
| Razorpay | INR payment processing & checkout | Verify merchant settlement & data residency terms |
| MapLibre Tile Provider | Map tiles & geocoding (TBD) | Verify provider terms & IP logging |
| Google Gemini (Phase 7) | AI discovery & assistance | Minimize PII; verify regional endpoint & training opt-out |

## Data Categories

- **Public:** Public profiles, startup showcases, public events.
- **Personal / PII:** Email, phone, display/legal name, bio, location, avatar, device tokens.
- **Private Communications:** Direct messages, group chats, notifications.
- **Financial Records:** Razorpay order/payment IDs, amounts in paise, refund status (no card/UPI credentials stored by SprintX).
- **Operational / Audit:** Request IDs, security/audit logs, moderation reports.

## Privacy Controls

- **Consent & Controls:** Clear privacy notice, notification preferences, visibility settings, and explicit opt-in where required.
- **Data Minimization:** Collect only needed fields; strip unnecessary PII before sending context to AI/analytics providers.
- **Access & Deletion:** Support user data export and account deletion flows (balancing statutory financial/audit record retention).
- **Secrets & Encryption:** Encryption in transit (TLS) and at rest (KMS), strict least-privilege access.

## Open Questions

- Legal review against India's DPDP Act and any international regions targeted at launch.
- Exact retention windows for deleted accounts, messages, logs, and financial records.
- Final DPA/residency verification for Firebase, Razorpay, MapLibre provider, and Gemini.

## Related Documents

- [Security Architecture](SECURITY_ARCHITECTURE.md)
- [Data Dictionary](../database/DATA_DICTIONARY.md)
- [MCP & AI Architecture](../architecture/MCP_AI_ARCHITECTURE.md)

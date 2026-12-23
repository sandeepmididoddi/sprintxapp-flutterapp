# API Security

**Status:** `APPROVED` security requirements | Enforcement implemented progressively starting Phase 2

## Purpose and Scope

Defines SprintX API authentication, authorization, input validation, rate limiting, CORS, and webhook security controls.

## Controls

1. **Firebase Token Verification (Phase 2):**
   - Expect `Authorization: Bearer <firebase_id_token>` on protected REST routes and verified token during WebSocket handshake.
   - Verify signature, expiry, issuer, and audience using Firebase Admin SDK.
   - Map `firebase_uid` to internal SprintX `user.id` and check account status (active / suspended / deleted).
2. **Server-Side Authorization:**
   - Every endpoint enforces both role permissions and resource ownership (e.g., only the owning organizer can scan QR tickets for an event).
   - Never rely on client-provided `user_id`, `role`, or `amount_paise` for trust decisions.
3. **Input Validation & Safety:**
   - Strict Pydantic v2 schemas (`extra="forbid"` where appropriate), bounded string lengths, enum allowlists, and pagination limits.
   - Parameterized SQLAlchemy queries only.
4. **CORS & Headers:**
   - Explicit origin allowlist configured via environment variable (`CORS_ORIGINS`); no wildcard `*` with credentials.
   - Security headers set at ALB/CloudFront/API edge (HSTS, `X-Content-Type-Options`, frame restrictions).
5. **Rate Limiting & Abuse Protection:**
   - Edge rate limiting via AWS WAF plus application-level throttles (Redis-backed when needed) on auth, OTP/email, search, messaging, uploads, and webhooks.
6. **Webhook Verification (Razorpay — Phase 6):**
   - Verify HMAC SHA-256 signature against the raw request body using the secret from Secrets Manager.
   - Reject invalid signatures with `400`/`401` and deduplicate processed webhook event IDs atomically.
7. **Secrets & Logging:**
   - Zero secrets in URLs, query parameters, logs, or responses. Redact `Authorization`, cookies, and tokens from structured logs.

## Open Questions

- Exact rate-limit thresholds per endpoint class (anonymous vs authenticated vs webhook).
- Replay-protection window for signed webhook/QR payloads.

## Related Documents

- [Security Architecture](../security/SECURITY_ARCHITECTURE.md)
- [Authentication & Authorization](../security/AUTHENTICATION_AUTHORIZATION.md)
- [API Standards](API_STANDARDS.md)

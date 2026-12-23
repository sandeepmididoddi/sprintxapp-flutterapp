# API Standards

**Status:** `APPROVED` conventions | Applied in `services/api` foundation

## Purpose and Scope

Standardizes REST API design under `/api/v1/` across SprintX backend services.

## Versioning & Base Path

- All REST endpoints live under `/api/v1/`.
- Breaking changes require a new major path version (`/api/v2/`) and deprecation timeline.
- OpenAPI specification is generated automatically by FastAPI (`/openapi.json`, disabled or protected in production as configured).

## Request & Response Conventions

- JSON payloads use `snake_case` consistently.
- Timestamps use ISO 8601 UTC strings (`2026-12-24T00:00:00Z`).
- IDs are UUID strings.
- INR monetary values are integers in **paise** (`amount_paise`).
- Include `X-Request-ID` header on every response for correlation.

## Consistent Error Format

```json
{
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Human-readable summary without internal details",
    "details": [],
    "request_id": "uuid"
  }
}
```

Never expose stack traces, SQL errors, secrets, or internal hostnames in client responses.

## Pagination, Filtering & Idempotency

- **Pagination:** Prefer cursor-based pagination for feeds/messages/notifications (`limit`, `cursor`, `next_cursor`) and bounded page size (`max <= 100`). Offset pagination only for small admin tables where acceptable.
- **Filtering/Sorting:** Explicitly allowlist filter and sort fields; never interpolate raw query strings into SQL.
- **Idempotency:** Critical mutating endpoints (bookings, payment orders, check-ins, webhooks) require an `Idempotency-Key` header or provider event ID deduplication.

## HTTP Status Codes

`200` OK, `201` Created, `204` No Content, `400` Bad Request, `401` Unauthorized, `403` Forbidden, `404` Not Found, `409` Conflict, `422` Validation Error, `429` Too Many Requests, `500` Internal Error, `503` Service Unavailable.

## Open Questions

- Exact pagination cursor encoding format (opaque base64 JSON vs signed token).
- Whether OpenAPI docs stay public in `staging` and restricted in `production`.

## Related Documents

- [API Endpoints](API_ENDPOINTS.md)
- [API Security](API_SECURITY.md)
- [Python & FastAPI Guidelines](../engineering/PYTHON_FASTAPI_GUIDELINES.md)

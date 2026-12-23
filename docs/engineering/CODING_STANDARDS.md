# Coding Standards

**Status:** `APPROVED` baseline

## Purpose and Scope

Cross-language quality, formatting, error-handling, logging, and security standards across SprintX.

## Universal Standards

- **Formatting:** Respect `.editorconfig` (UTF-8, LF, trailing newline, 2 spaces generally, 4 spaces Python).
- **Small Focused Changes:** Keep diffs scoped strictly to the approved milestone/task; avoid unrelated refactors.
- **Error Handling:** Fail loudly in logs, fail safely in user-facing responses. Never swallow exceptions silently.
- **Logging:** Structured JSON logs in backend services; include `request_id`, `service`, `environment`, and action context. Never log credentials, tokens, payment signatures, or private message content.
- **Security:** Parameterize queries, validate external inputs, verify signatures, apply least privilege, avoid dynamic `eval`/shell injection, and never hardcode secrets.
- **Dependencies:** Justify every new dependency; avoid duplicating existing libraries.

## Code Review Checklist

- Matches approved scope and phase boundaries.
- Layer separation respected (no DB in routes, no business logic in UI).
- Error, loading, empty, and edge cases handled.
- Authorization checked server-side.
- Tests added and actually run; lint/typecheck pass.
- Docs updated when architecture, APIs, DB schema, or workflows change.

## Open Questions

- Adoption of pre-commit hooks (optional developer convenience) once team size grows.

## Related Documents

- [Flutter Guidelines](FLUTTER_GUIDELINES.md)
- [Next.js Guidelines](NEXTJS_GUIDELINES.md)
- [Python & FastAPI Guidelines](PYTHON_FASTAPI_GUIDELINES.md)

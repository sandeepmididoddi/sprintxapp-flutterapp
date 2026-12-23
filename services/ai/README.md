# SprintX AI & MCP Service (`services/ai`)

**Status:** `PLANNED` (Phase 7) — Documented placeholder only.

No AI runtime code, Gemini SDK integration, or MCP servers are implemented during Phase 1 Foundation.

## Future Responsibilities (Phase 7)

- Google Gemini integration for startup/founder discovery, recommendations, and productivity assistance.
- Controlled Model Context Protocol (MCP) tools authenticating callers and routing strictly through permission-scoped internal SprintX APIs.
- Data minimization, usage quotas, rate limiting, and audit logging.

## Non-Negotiable Constraints

- Never grant AI models or MCP tools direct/unrestricted PostgreSQL or Redis access.
- Core platform capabilities (auth, feed, chat, payments, events) must never depend on `services/ai`.

See [MCP & AI Architecture](../../docs/architecture/MCP_AI_ARCHITECTURE.md).

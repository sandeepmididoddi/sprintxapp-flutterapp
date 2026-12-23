# MCP & AI Architecture

**Status:** `PLANNED` (Phase 7) — `services/ai/` is a documented placeholder only.

## Purpose and Scope

Defines the future boundaries for Google Gemini AI features and Model Context Protocol (MCP) tool integrations.

## Core Principles

1. **Isolated Service:** All AI/LLM logic lives under `services/ai/` and is deployed independently from `services/api`.
2. **Non-Critical Path:** Authentication, feed CRUD, chat, payments, and ticketing must function normally if `services/ai` is unavailable.
3. **No Direct Database Access:** Neither Gemini prompts nor MCP tools receive direct PostgreSQL or Redis credentials. Every read/write routes through authenticated, permission-scoped internal APIs.
4. **Data Minimization:** Strip unnecessary PII before sending prompts/context to Gemini. Log metadata/usage without leaking sensitive payloads.
5. **Audit & Rate Limits:** All MCP tool invocations validate inputs/outputs, enforce caller permissions, apply usage quotas, and emit structured audit logs.

## Potential Future Capabilities (Phase 7)

- Startup, founder, and investor discovery assistance.
- Personalized content, community, and opportunity recommendations.
- Semantic search powered by embeddings stored via `pgvector`.
- User productivity assistants (drafting pitch blurbs, event summaries).
- Controlled MCP tools for approved internal/user workflows.

## Guardrails

- Prompt-injection mitigation and output validation before taking state-changing actions.
- Human confirmation required for destructive or externally visible actions triggered via AI.
- Explicit privacy/consent notices and retention settings verified against Google Gemini terms prior to launch.

## Open Questions

- Exact Gemini model tier, token budget, and cost controls per user role.
- Whether user-facing opt-out from AI recommendations/indexing is required by launch.
- External data-processing location review for Gemini API calls.

## Related Documents

- [Data Privacy](../security/DATA_PRIVACY.md)
- [Security Architecture](../security/SECURITY_ARCHITECTURE.md)
- [Phased Roadmap](../implementation/PHASED_ROADMAP.md)

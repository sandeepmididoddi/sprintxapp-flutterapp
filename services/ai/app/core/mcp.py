"""Permission-scoped MCP tool registry with validation, confirmation guard & audit log."""

import logging
from dataclasses import dataclass
from typing import Any

from pydantic import BaseModel, Field

logger = logging.getLogger("sprintx.ai.audit")


@dataclass(frozen=True)
class McpToolSpec:
    name: str
    description: str
    required_scope: str
    requires_confirmation: bool
    input_schema: dict[str, Any]


MCP_TOOLS: dict[str, McpToolSpec] = {
    "discover_startups": McpToolSpec(
        name="discover_startups",
        description="Search public SprintX startups by domain, stage, or city.",
        required_scope="read:startups",
        requires_confirmation=False,
        input_schema={
            "type": "object",
            "properties": {
                "query": {"type": "string", "minLength": 2, "maxLength": 120},
                "stage": {"type": "string"},
            },
            "required": ["query"],
        },
    ),
    "summarize_event": McpToolSpec(
        name="summarize_event",
        description="Generate a concise summary and agenda highlights for an ecosystem event.",
        required_scope="read:events",
        requires_confirmation=False,
        input_schema={
            "type": "object",
            "properties": {
                "title": {"type": "string", "minLength": 3, "maxLength": 160},
                "details": {"type": "string", "minLength": 10, "maxLength": 2000},
            },
            "required": ["title", "details"],
        },
    ),
    "draft_sprint_pitch": McpToolSpec(
        name="draft_sprint_pitch",
        description="Create a structured startup sprint pitch draft (no database write).",
        required_scope="write:drafts",
        requires_confirmation=True,
        input_schema={
            "type": "object",
            "properties": {
                "startup_name": {"type": "string", "minLength": 2, "maxLength": 100},
                "problem": {"type": "string", "minLength": 8, "maxLength": 500},
                "solution": {"type": "string", "minLength": 8, "maxLength": 500},
            },
            "required": ["startup_name", "problem", "solution"],
        },
    ),
}


class McpInvokeRequest(BaseModel):
    tool_name: str = Field(min_length=2, max_length=64)
    arguments: dict[str, Any] = Field(default_factory=dict)
    scopes: list[str] = Field(default_factory=lambda: ["read:startups", "read:events"])
    confirmed: bool = False


def emit_audit_event(
    *,
    action: str,
    caller_id: str,
    status: str,
    redactions: int = 0,
    provider: str = "fallback",
) -> None:
    """Emit structured metadata-only audit log (never logs raw prompt or PII)."""
    logger.info(
        "ai_audit action=%s caller=%s status=%s redactions=%d provider=%s",
        action,
        caller_id,
        status,
        redactions,
        provider,
    )

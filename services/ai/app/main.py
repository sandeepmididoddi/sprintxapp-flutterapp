from fastapi import Depends, FastAPI, Header, HTTPException, Request
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field

from app.core.config import Settings, get_settings
from app.core.mcp import MCP_TOOLS, McpInvokeRequest, emit_audit_event
from app.core.privacy import rate_limiter
from app.services.assistant import (
    discover_recommendations,
    draft_pitch,
    summarize_event,
)


class PitchDraftRequest(BaseModel):
    startup_name: str = Field(min_length=2, max_length=100)
    problem: str = Field(min_length=5, max_length=600)
    solution: str = Field(min_length=5, max_length=600)
    stage: str = Field(default="IDEATION", min_length=2, max_length=40)


class PitchDraftResponse(BaseModel):
    pitch_blurb: str
    suggestions: list[str]
    provider: str
    pii_redacted_count: int


class EventSummaryRequest(BaseModel):
    title: str = Field(min_length=3, max_length=160)
    details: str = Field(min_length=10, max_length=2000)


class EventSummaryResponse(BaseModel):
    summary: str
    highlights: list[str]
    provider: str
    pii_redacted_count: int


class DiscoverRequest(BaseModel):
    query: str = Field(min_length=2, max_length=120)
    stage: str | None = None


def _check_rate_limit(caller_id: str, settings: Settings) -> None:
    if not rate_limiter.allow(caller_id, settings.rate_limit_per_minute):
        raise HTTPException(status_code=429, detail="AI rate limit exceeded. Try again shortly.")


def create_app() -> FastAPI:
    settings = get_settings()
    app = FastAPI(
        title="SprintX AI & MCP Service",
        version=settings.service_version,
        docs_url="/docs",
        redoc_url="/redoc",
    )

    app.add_middleware(
        CORSMiddleware,
        allow_origins=settings.cors_origin_list,
        allow_credentials=True,
        allow_methods=["GET", "POST", "OPTIONS"],
        allow_headers=["Authorization", "Content-Type", "X-Caller-Id"],
    )

    @app.get("/api/v1/health/live")
    async def health_live() -> dict[str, str]:
        return {
            "status": "ok",
            "service": settings.service_name,
            "version": settings.service_version,
        }

    @app.get("/api/v1/health/ready")
    async def health_ready() -> dict[str, str]:
        return {
            "status": "ok",
            "service": settings.service_name,
            "gemini_mode": "live" if settings.gemini_api_key else "local_fallback",
            "db_access": "disabled_by_architecture",
        }

    @app.post("/api/v1/ai/pitch-draft", response_model=PitchDraftResponse)
    async def create_pitch_draft(
        payload: PitchDraftRequest,
        request: Request,
        x_caller_id: str | None = Header(default=None),
        cfg: Settings = Depends(get_settings),  # noqa: B008
    ) -> PitchDraftResponse:
        caller = x_caller_id or (request.client.host if request.client else "anonymous")
        _check_rate_limit(caller, cfg)
        blurb, tips, provider, redactions = await draft_pitch(
            startup_name=payload.startup_name,
            problem=payload.problem,
            solution=payload.solution,
            stage=payload.stage,
            settings=cfg,
        )
        emit_audit_event(
            action="pitch_draft",
            caller_id=caller,
            status="ok",
            redactions=redactions,
            provider=provider,
        )
        return PitchDraftResponse(
            pitch_blurb=blurb,
            suggestions=tips,
            provider=provider,
            pii_redacted_count=redactions,
        )

    @app.post("/api/v1/ai/event-summary", response_model=EventSummaryResponse)
    async def create_event_summary(
        payload: EventSummaryRequest,
        request: Request,
        x_caller_id: str | None = Header(default=None),
        cfg: Settings = Depends(get_settings),  # noqa: B008
    ) -> EventSummaryResponse:
        caller = x_caller_id or (request.client.host if request.client else "anonymous")
        _check_rate_limit(caller, cfg)
        summary, highlights, provider, redactions = await summarize_event(
            title=payload.title,
            details=payload.details,
            settings=cfg,
        )
        emit_audit_event(
            action="event_summary",
            caller_id=caller,
            status="ok",
            redactions=redactions,
            provider=provider,
        )
        return EventSummaryResponse(
            summary=summary,
            highlights=highlights,
            provider=provider,
            pii_redacted_count=redactions,
        )

    @app.post("/api/v1/ai/discover")
    async def discover(
        payload: DiscoverRequest,
        request: Request,
        x_caller_id: str | None = Header(default=None),
        cfg: Settings = Depends(get_settings),  # noqa: B008
    ) -> dict:
        caller = x_caller_id or (request.client.host if request.client else "anonymous")
        _check_rate_limit(caller, cfg)
        results, redactions = discover_recommendations(query=payload.query, stage=payload.stage)
        emit_audit_event(
            action="discover",
            caller_id=caller,
            status="ok",
            redactions=redactions,
            provider="local_catalog",
        )
        return {
            "query": payload.query,
            "count": len(results),
            "results": results,
            "pii_redacted_count": redactions,
        }

    @app.get("/api/v1/ai/mcp/tools")
    async def list_mcp_tools() -> dict:
        return {
            "tools": [
                {
                    "name": spec.name,
                    "description": spec.description,
                    "required_scope": spec.required_scope,
                    "requires_confirmation": spec.requires_confirmation,
                    "input_schema": spec.input_schema,
                }
                for spec in MCP_TOOLS.values()
            ]
        }

    @app.post("/api/v1/ai/mcp/invoke")
    async def invoke_mcp_tool(
        payload: McpInvokeRequest,
        request: Request,
        x_caller_id: str | None = Header(default=None),
        cfg: Settings = Depends(get_settings),  # noqa: B008
    ) -> dict:
        caller = x_caller_id or (request.client.host if request.client else "anonymous")
        _check_rate_limit(caller, cfg)

        spec = MCP_TOOLS.get(payload.tool_name)
        if spec is None:
            raise HTTPException(status_code=404, detail=f"Unknown MCP tool: {payload.tool_name}")

        if spec.required_scope not in payload.scopes:
            emit_audit_event(
                action=f"mcp:{spec.name}",
                caller_id=caller,
                status="forbidden",
            )
            raise HTTPException(
                status_code=403,
                detail=f"Missing required scope: {spec.required_scope}",
            )

        if spec.requires_confirmation and not payload.confirmed:
            emit_audit_event(
                action=f"mcp:{spec.name}",
                caller_id=caller,
                status="confirmation_required",
            )
            return {
                "status": "confirmation_required",
                "tool": spec.name,
                "message": "Human confirmation is required before executing this MCP tool.",
            }

        if spec.name == "discover_startups":
            query = str(payload.arguments.get("query", "")).strip()
            if len(query) < 2:
                raise HTTPException(status_code=422, detail="Argument 'query' is required.")
            results, redactions = discover_recommendations(
                query=query,
                stage=payload.arguments.get("stage"),
            )
            emit_audit_event(
                action="mcp:discover_startups",
                caller_id=caller,
                status="ok",
                redactions=redactions,
            )
            return {"status": "ok", "tool": spec.name, "results": results}

        if spec.name == "summarize_event":
            title = str(payload.arguments.get("title", "")).strip()
            details = str(payload.arguments.get("details", "")).strip()
            if len(title) < 3 or len(details) < 10:
                raise HTTPException(
                    status_code=422,
                    detail="Arguments 'title' and 'details' are required.",
                )
            summary, highlights, provider, redactions = await summarize_event(
                title=title,
                details=details,
                settings=cfg,
            )
            emit_audit_event(
                action="mcp:summarize_event",
                caller_id=caller,
                status="ok",
                redactions=redactions,
                provider=provider,
            )
            return {
                "status": "ok",
                "tool": spec.name,
                "summary": summary,
                "highlights": highlights,
            }

        startup_name = str(payload.arguments.get("startup_name", "")).strip()
        problem = str(payload.arguments.get("problem", "")).strip()
        solution = str(payload.arguments.get("solution", "")).strip()
        if not startup_name or len(problem) < 8 or len(solution) < 8:
            raise HTTPException(
                status_code=422,
                detail="Arguments 'startup_name', 'problem', and 'solution' are required.",
            )
        blurb, tips, provider, redactions = await draft_pitch(
            startup_name=startup_name,
            problem=problem,
            solution=solution,
            stage=str(payload.arguments.get("stage", "IDEATION")),
            settings=cfg,
        )
        emit_audit_event(
            action="mcp:draft_sprint_pitch",
            caller_id=caller,
            status="ok",
            redactions=redactions,
            provider=provider,
        )
        return {
            "status": "ok",
            "tool": spec.name,
            "pitch_blurb": blurb,
            "suggestions": tips,
        }

    return app


app = create_app()

# Backend Architecture

**Status:** `APPROVED` baseline | Foundation bootstrap `IMPLEMENTED`

## Purpose and Scope

Describes the FastAPI modular monolith (`services/api`), layer separation, async worker boundaries, and private S3 media workflow.

## Service and Module Boundaries

```mermaid
flowchart TB
    subgraph API["services/api (FastAPI Modular Monolith)"]
        MW["Middleware (Request ID, CORS, Logging, Error Handling)"]
        Routes["api/v1/ (HTTP Routes)"]
        Auth["auth/ (Firebase Verification — Phase 2)"]
        Schemas["schemas/ (Pydantic v2 DTOs)"]
        Services["services/ (Business Logic & Transactions)"]
        Repos["repositories/ (SQLAlchemy Data Access)"]
        Models["models/ (SQLAlchemy ORM)"]
        Core["core/ (Config, Logging, Security)"]
        DB["db/ (Session & Alembic Migrations)"]
        MW --> Routes --> Auth & Schemas
        Routes --> Services --> Repos --> Models --> DB
        Services --> Core
    end

    Worker["services/worker (SQS Async Consumer)"] --> DB
    Realtime["services/realtime (WebSocket Service)"] --> DB
    API --> SQS["Amazon SQS"] --> Worker
```

## Layer Rules

- **`api/v1/`:** Parse inputs, enforce auth dependencies, call services, return Pydantic response schemas.
- **`services/`:** Business rules, transaction boundaries, idempotency checks, outbox writes.
- **`repositories/`:** Parameterized SQLAlchemy queries only; no HTTP concepts.
- **`models/`:** Normalized SQLAlchemy 2.x models with explicit constraints and indexes.
- **`core/`:** `pydantic-settings` config, structured JSON logging, shared error types.

## Private S3 File & Media Workflow (`PLANNED` — Phase 3)

```mermaid
sequenceDiagram
    actor Client
    participant API as services/api
    participant S3 as Amazon S3 (Private)
    participant DB as RDS PostgreSQL
    participant WRK as services/worker

    Client->>API: Request upload URL (MIME, size, purpose)
    API->>API: Authenticate & validate policy
    API->>DB: Create media record (PENDING_UPLOAD)
    API-->>Client: Short-lived presigned PUT URL
    Client->>S3: Upload file directly to S3
    Client->>API: Confirm upload complete
    API->>WRK: Enqueue media validation / thumbnail job (SQS)
    WRK->>S3: Verify metadata & optional scan/thumbnails
    WRK->>DB: Update status (READY / REJECTED)
    Client->>API: Request download access
    API->>API: Check ownership / visibility permission
    API-->>Client: Short-lived presigned GET / CloudFront signed URL
```

## Open Questions

- Exact malware scanning tool/service for user-uploaded files (e.g., S3 GuardDuty Malware Protection vs ClamAV worker).
- Max upload sizes per media category (avatar, post image/video, pitch deck PDF).

## Related Documents

- [Python & FastAPI Guidelines](../engineering/PYTHON_FASTAPI_GUIDELINES.md)
- [API Standards](../api/API_STANDARDS.md)
- [Database Design](../database/DATABASE_DESIGN.md)

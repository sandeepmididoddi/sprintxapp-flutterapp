# SprintX System Design

**Status:** `APPROVED` baseline design | Deployment: `PLANNED`

## Purpose and Scope

Defines SprintX's logical architecture, component responsibilities, data flows, and primary AWS (`ap-south-1`) runtime topology.

## Complete SprintX System Architecture

```mermaid
flowchart TB
    subgraph Clients["Client Applications"]
        MOB["Flutter Mobile App (iOS / Android)"]
        WEB["Next.js User App"]
        ADM["Next.js Admin App"]
    end

    subgraph Edge["AWS Edge & Routing (ap-south-1)"]
        R53["Route 53"]
        CF["CloudFront CDN"]
        WAF["AWS WAF"]
        ALB["Application Load Balancer"]
    end

    subgraph Compute["ECS Fargate Services"]
        API["services/api (FastAPI Modular Monolith)"]
        RT["services/realtime (FastAPI WebSockets)"]
        WRK["services/worker (SQS Async Worker)"]
        AI["services/ai (PLANNED — Gemini & MCP)"]
    end

    subgraph Data["Data, Cache & Messaging"]
        RDS[("RDS PostgreSQL (pg_trgm, FTS, pgvector)")]
        REDIS[("ElastiCache Redis (Presence / Pub-Sub)")]
        S3[("Amazon S3 (Private Media)")]
        SQS["Amazon SQS + DLQs"]
        EB["EventBridge"]
    end

    subgraph External["External Services"]
        FB["Firebase Auth & FCM"]
        SES["Amazon SES"]
        RP["Razorpay"]
        MAP["MapLibre Tile Provider (TBD)"]
        GEM["Google Gemini (PLANNED)"]
    end

    MOB & WEB & ADM --> R53 --> WAF --> ALB
    MOB & WEB --> CF --> S3
    MOB & WEB -.-> MAP
    ALB --> API
    ALB --> RT
    API --> RDS
    API --> S3
    API --> SQS
    API --> EB
    API --> FB
    API --> RP
    RT --> REDIS
    RT --> RDS
    RT --> FB
    SQS --> WRK
    EB --> SQS
    WRK --> RDS
    WRK --> FB
    WRK --> SES
    AI -.-> API
    AI -.-> GEM
```

## Component Boundaries

- **`services/api`:** Authoritative REST API (`/api/v1/`), authentication/RBAC, business logic, transactions, outbox writes, S3 presigning, Razorpay order/webhook handling.
- **`services/realtime`:** Stateful WebSocket connections, heartbeats, reconnects, Redis pub/sub fan-out, presence, durable chat persistence to PostgreSQL.
- **`services/worker`:** Asynchronous processing for notifications (in-app, FCM, SES), media post-processing, webhook/reconciliation retries, and scheduled jobs.
- **`services/ai`:** Future isolated service for Gemini inference and scoped MCP tool execution — never required for core transactions.

## Open Questions

- Exact task count and autoscaling policies pending load testing.
- Managed MapLibre-compatible tile provider selection.

## Related Documents

- [AWS Deployment](../deployment/AWS_DEPLOYMENT.md)
- [Backend Architecture](BACKEND_ARCHITECTURE.md)
- [Realtime Architecture](REALTIME_ARCHITECTURE.md)
- [Database Design](../database/DATABASE_DESIGN.md)

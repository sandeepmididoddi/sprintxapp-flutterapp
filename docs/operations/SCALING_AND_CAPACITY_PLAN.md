# Scaling and Capacity Plan

**Status:** `PROPOSED` planning framework — **no load tests executed yet; do not claim production scalability numbers**.

## Purpose and Scope

Records SprintX's capacity planning assumptions around the approved **100,000 registered users** initial target and defines the measurements required before sizing production infrastructure.

## Key Clarification

**100,000 registered users ≠ 100,000 concurrent users.** Infrastructure sizing must be derived from measured workload assumptions, not registered-user headcount alone.

## Required Workload Inputs (To Be Measured / Confirmed)

- Daily Active Users (DAU) and Monthly Active Users (MAU)
- Peak concurrent sessions (web + mobile)
- Peak API Requests Per Second (RPS) by read/write mix
- Peak concurrent WebSocket connections & messages/second
- Media upload/download volume & average object sizes
- Event-launch burst patterns (ticket drops, webhook spikes, QR check-in bursts)
- Notification bursts (push + email fan-out)
- Database storage growth & retention period

## Scaling Levers by Layer

- **`services/api` & `services/realtime`:** Horizontal ECS Fargate task autoscaling behind ALB.
- **Redis:** ElastiCache sizing for pub/sub & presence; stateless WS tasks subscribe across instances.
- **PostgreSQL:** Connection pooling (PgBouncer/RDS Proxy when needed), query indexing, read replicas only when justified by metrics.
- **Async Work:** SQS absorbs bursts so API latency stays bounded; scale worker tasks on queue depth.
- **Media:** Direct-to-S3 uploads + CloudFront caching keep large bytes off FastAPI.

## Load Testing Gate (Phase 8)

Run repeatable load tests (e.g., k6 or Locust) in `staging` covering feed reads, search, auth verification, WebSocket chat fan-out, and event-ticket burst checkouts before approving production sizing and cost estimates.

## Open Questions

- Confirmed DAU/MAU, peak RPS, concurrent WS, media GB/month, and ticket-drop burst targets.
- Approved monthly AWS budget guardrails.

## Related Documents

- [AWS Deployment](../deployment/AWS_DEPLOYMENT.md)
- [Monitoring & Alerting](MONITORING_AND_ALERTING.md)
- [Testing Strategy](../implementation/TESTING_STRATEGY.md)

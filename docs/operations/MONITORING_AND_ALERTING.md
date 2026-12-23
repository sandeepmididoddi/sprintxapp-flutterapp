# Monitoring and Alerting

**Status:** Health endpoints & structured logging foundation `IMPLEMENTED` | CloudWatch dashboards & alerts `PLANNED`

## Purpose and Scope

Defines observability standards across SprintX services: structured logs, health checks, metrics, dashboards, traces, and actionable alerts.

## Signals

- **Health Checks:**
  - `services/api`: `GET /api/v1/health` (liveness) & `GET /api/v1/health/ready` (readiness).
  - `services/realtime`: `GET /health`.
  - `services/worker`: periodic heartbeat log + future CloudWatch metric emission.
- **Structured Logs:** JSON output containing `timestamp`, `level`, `service`, `environment`, `request_id`, and `message` (redacting secrets/tokens/PII).
- **Metrics (Planned):**
  - API: request rate, latency (p50/p95/p99), 4xx/5xx error rate, ECS CPU/memory.
  - Realtime: active WebSocket connections, reconnect rate, message persist latency, Redis errors.
  - Worker/SQS: queue depth, message age, DLQ non-zero count, notification delivery failures.
  - Database/Redis: CPU, memory, connections, replication lag, slow queries.
  - Payments: Razorpay verification failures, duplicate webhook counts, unconfirmed reservations.
- **Distributed Tracing (Planned):** OpenTelemetry / AWS X-Ray once multi-service traffic justifies it.

## Alerting Principles

- Page only on **actionable** conditions tied to user impact or data loss (e.g., sustained 5xx spike, DLQ growth, RDS storage low, failed payment webhooks).
- Route non-urgent warnings to chat/email digests to avoid alert fatigue.

## Open Questions

- Exact alert thresholds, notification channels (SNS → Slack/PagerDuty/email), and log retention periods per environment.

## Related Documents

- [Incident Response](INCIDENT_RESPONSE.md)
- [Scaling & Capacity Plan](SCALING_AND_CAPACITY_PLAN.md)
- [AWS Deployment](../deployment/AWS_DEPLOYMENT.md)

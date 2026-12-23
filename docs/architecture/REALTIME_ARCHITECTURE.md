# Realtime Chat & Notification Architecture

**Status:** `APPROVED` baseline | Foundation bootstrap `IMPLEMENTED`; chat & outbox `PLANNED` (Phase 4)

## Purpose and Scope

Defines the dedicated WebSocket service (`services/realtime`), Redis pub/sub coordination, durable PostgreSQL storage, and outbox-based notification delivery.

## Chat Message Delivery Sequence

```mermaid
sequenceDiagram
    actor Sender
    participant WS1 as realtime Task A
    participant Redis as ElastiCache Redis
    participant DB as RDS PostgreSQL
    participant WS2 as realtime Task B
    actor Receiver

    Sender->>WS1: Send message (client_message_id, conversation_id, body)
    WS1->>WS1: Verify auth token & conversation membership
    WS1->>DB: Persist message idempotently (unique client_message_id)
    DB-->>WS1: Saved message record (message_id, created_at)
    WS1-->>Sender: ACK (persisted)
    WS1->>Redis: Publish event to conversation channel
    Redis-->>WS2: Deliver event to subscribed task
    WS2-->>Receiver: Push message frame
    Note over Sender,DB: Redis is NEVER durable storage. Reconnects sync missed messages from PostgreSQL.
```

## Notification Processing Sequence (Outbox Pattern)

```mermaid
sequenceDiagram
    participant API as services/api
    participant DB as RDS PostgreSQL
    participant SQS as Amazon SQS (+ DLQ)
    participant WRK as services/worker
    participant FCM as Firebase Cloud Messaging
    participant SES as Amazon SES

    API->>DB: Single TX: save domain record + insert outbox_event
    DB-->>API: Commit OK
    WRK->>DB: Poll / relay unpublished outbox_events
    WRK->>SQS: Enqueue notification job
    SQS-->>WRK: Consume job
    WRK->>DB: Store in-app notification & check preferences
    par Dispatch Channels
        WRK->>FCM: Send push notification (if device token & enabled)
        WRK->>SES: Send email (if transactional / enabled)
    end
    WRK->>DB: Mark delivery attempt status / retry or move to DLQ
```

## Reliability Rules

- Always verify Firebase ID token on WebSocket handshake and validate conversation membership before subscribing/sending.
- Persist chat messages to PostgreSQL **before** sending delivery ACK.
- Support heartbeat pings, exponential backoff reconnects, and `last_message_id` cursor catch-up.
- Never send notifications before the underlying business transaction commits.

## Open Questions

- Maximum attachment/message payload size and rate limits per socket.
- Presence TTL window in Redis and typing-indicator throttling.

## Related Documents

- [System Design](SYSTEM_DESIGN.md)
- [Backend Architecture](BACKEND_ARCHITECTURE.md)
- [Database Design](../database/DATABASE_DESIGN.md)

"""Data minimization, PII redaction, and per-caller rate limiting."""

import re
import time
from collections import defaultdict, deque

_EMAIL_RE = re.compile(r"\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}\b")
_PHONE_RE = re.compile(r"(?<!\w)(?:\+?\d[\d\s\-()]{7,}\d)(?!\w)")
_BEARER_RE = re.compile(r"(?i)\bbearer\s+[A-Za-z0-9\-._~+/]+=*")
_API_KEY_RE = re.compile(r"\b(?:AIza|sk-|spx_tkt_)[A-Za-z0-9\-_]{8,}\b")


def redact_pii(text: str) -> tuple[str, int]:
    """Strip common PII/secret patterns before prompts leave the service or enter logs."""
    redactions = 0

    def _sub(pattern: re.Pattern[str], label: str, value: str) -> str:
        nonlocal redactions
        value, count = pattern.subn(label, value)
        redactions += count
        return value

    cleaned = _sub(_BEARER_RE, "Bearer [REDACTED_TOKEN]", text)
    cleaned = _sub(_API_KEY_RE, "[REDACTED_SECRET]", cleaned)
    cleaned = _sub(_EMAIL_RE, "[REDACTED_EMAIL]", cleaned)
    cleaned = _sub(_PHONE_RE, "[REDACTED_PHONE]", cleaned)
    return cleaned, redactions


class SlidingWindowRateLimiter:
    """In-memory per-caller sliding window rate limiter for AI/MCP endpoints."""

    def __init__(self) -> None:
        self._hits: dict[str, deque[float]] = defaultdict(deque)

    def allow(self, caller_id: str, limit_per_minute: int) -> bool:
        now = time.monotonic()
        cutoff = now - 60.0
        bucket = self._hits[caller_id]
        while bucket and bucket[0] < cutoff:
            bucket.popleft()
        if len(bucket) >= limit_per_minute:
            return False
        bucket.append(now)
        return True

    def reset(self) -> None:
        self._hits.clear()


rate_limiter = SlidingWindowRateLimiter()

"""Minimal async worker loop bootstrap (SQS/outbox handlers arrive in Phase 4)."""

import asyncio
import contextlib
import logging
import signal

from app.core.config import get_settings

logger = logging.getLogger(__name__)


async def run_worker() -> None:
    """Run graceful heartbeat loop until interrupted."""
    settings = get_settings()
    logging.basicConfig(level=settings.log_level.upper())
    stop_event = asyncio.Event()

    loop = asyncio.get_running_loop()
    for sig in (signal.SIGINT, signal.SIGTERM):
        with contextlib.suppress(NotImplementedError):
            loop.add_signal_handler(sig, stop_event.set)

    logger.info(
        "Started %s v%s (%s) — no SQS consumers registered in Phase 1 Foundation",
        settings.service_name,
        settings.version,
        settings.environment,
    )

    while not stop_event.is_set():
        try:
            await asyncio.wait_for(
                stop_event.wait(),
                timeout=settings.worker_poll_interval_seconds,
            )
        except TimeoutError:
            logger.debug("Worker heartbeat tick")

    logger.info("Stopped %s", settings.service_name)


def main() -> None:
    asyncio.run(run_worker())


if __name__ == "__main__":
    main()

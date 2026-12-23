"""Phase 3 integration tests for social feed, network, startups, sprints, search, and media."""

from collections.abc import AsyncIterator

import pytest
from httpx import ASGITransport, AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine

from app.auth.verifier import TokenVerificationError, get_token_verifier
from app.db.base import Base
from app.db.session import get_db_session
from app.main import create_app
from app.schemas.identity import VerifiedIdentity


class FakeVerifier:
    def __init__(self) -> None:
        self._users = {
            "tok-a": VerifiedIdentity(
                provider_uid="uid-a",
                email="alice@sprintx.test",
                email_verified=True,
                display_name="Alice Founder",
            ),
            "tok-b": VerifiedIdentity(
                provider_uid="uid-b",
                email="bob@sprintx.test",
                email_verified=True,
                display_name="Bob Investor",
            ),
        }

    async def verify_id_token(self, token: str) -> VerifiedIdentity:
        if token not in self._users:
            raise TokenVerificationError("Invalid token")
        return self._users[token]


@pytest.fixture
async def client() -> AsyncIterator[AsyncClient]:
    engine = create_async_engine("sqlite+aiosqlite:///:memory:", future=True)
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)
    session_factory = async_sessionmaker(bind=engine, class_=AsyncSession, expire_on_commit=False)

    app = create_app()

    async def _override_db() -> AsyncIterator[AsyncSession]:
        async with session_factory() as session:
            yield session

    verifier = FakeVerifier()
    app.dependency_overrides[get_db_session] = _override_db
    app.dependency_overrides[get_token_verifier] = lambda: verifier

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as ac:
        yield ac

    await engine.dispose()


async def test_posts_reactions_comments_and_ownership(client: AsyncClient) -> None:
    ha = {"Authorization": "Bearer tok-a"}
    hb = {"Authorization": "Bearer tok-b"}
    await client.post("/api/v1/auth/session", headers=ha)
    await client.post("/api/v1/auth/session", headers=hb)

    created = await client.post(
        "/api/v1/posts",
        headers=ha,
        json={
            "title": "AI Innovation Massive Fund",
            "body": "Robotics startup updates from Hyderabad.",
            "category": "AIStartups",
        },
    )
    assert created.status_code == 201
    post_id = created.json()["id"]

    # Toggle like on/off
    like1 = await client.post(
        f"/api/v1/posts/{post_id}/reactions", headers=hb, json={"kind": "LIKE"}
    )
    assert like1.status_code == 200
    assert like1.json()["active"] is True
    assert like1.json()["count"] == 1

    like2 = await client.post(
        f"/api/v1/posts/{post_id}/reactions", headers=hb, json={"kind": "LIKE"}
    )
    assert like2.json()["active"] is False
    assert like2.json()["count"] == 0

    # Comment
    comment = await client.post(
        f"/api/v1/posts/{post_id}/comments",
        headers=hb,
        json={"body": "Exciting progress!"},
    )
    assert comment.status_code == 201
    comments = await client.get(f"/api/v1/posts/{post_id}/comments", headers=ha)
    assert len(comments.json()) == 1

    # Bob cannot delete Alice's post
    assert (await client.delete(f"/api/v1/posts/{post_id}", headers=hb)).status_code == 403
    assert (await client.delete(f"/api/v1/posts/{post_id}", headers=ha)).status_code == 204


async def test_network_startups_sprints_search_and_media(client: AsyncClient) -> None:
    ha = {"Authorization": "Bearer tok-a"}
    hb = {"Authorization": "Bearer tok-b"}
    alice_id = (await client.post("/api/v1/auth/session", headers=ha)).json()["user"]["id"]
    bob_id = (await client.post("/api/v1/auth/session", headers=hb)).json()["user"]["id"]

    # Self-follow rejected
    assert (await client.post(f"/api/v1/users/{alice_id}/follow", headers=ha)).status_code == 422

    # Bob follows Alice & sends connection request
    follow = await client.post(f"/api/v1/users/{alice_id}/follow", headers=hb)
    assert follow.status_code == 200
    assert follow.json()["followers_count"] == 1

    conn = await client.post(
        "/api/v1/connections/request", headers=hb, json={"target_user_id": alice_id}
    )
    assert conn.status_code == 200
    conn_id = conn.json()["id"]

    # Bob cannot accept his own request
    assert (
        await client.post(
            f"/api/v1/connections/{conn_id}/respond",
            headers=hb,
            json={"status": "ACCEPTED"},
        )
    ).status_code == 403

    accepted = await client.post(
        f"/api/v1/connections/{conn_id}/respond",
        headers=ha,
        json={"status": "ACCEPTED"},
    )
    assert accepted.status_code == 200
    assert accepted.json()["status"] == "ACCEPTED"

    # Explore shows connection
    explore = await client.get("/api/v1/explore", headers=ha)
    assert explore.status_code == 200
    assert any(u["user_id"] == bob_id for u in explore.json()["connections"])

    # Startup & Sprint lifecycle
    startup = await client.post(
        "/api/v1/startups",
        headers=ha,
        json={"name": "SprintX AI Lab", "slug": "sprintx-ai-lab", "category": "AIStartups"},
    )
    assert startup.status_code == 201
    sprint = await client.post(
        "/api/v1/sprints",
        headers=ha,
        json={
            "title": "India's first AI Robot Lab",
            "startup_id": startup.json()["id"],
            "stage": "SEED_FUND",
            "problem": "Gap in robotics innovation labs.",
            "solution": "AI-driven robotics R&D lab.",
        },
    )
    assert sprint.status_code == 201
    sprint_id = sprint.json()["id"]
    assert (
        await client.patch(
            f"/api/v1/sprints/{sprint_id}", headers=hb, json={"stage": "READY"}
        )
    ).status_code == 403
    assert (
        await client.patch(
            f"/api/v1/sprints/{sprint_id}", headers=ha, json={"stage": "READY"}
        )
    ).json()["stage"] == "READY"

    # Search
    search = await client.get("/api/v1/search?q=SprintX", headers=hb)
    assert search.status_code == 200
    assert len(search.json()["startups"]) == 1

    # Media upload validation
    bad_mime = await client.post(
        "/api/v1/media/upload-url",
        headers=ha,
        json={"purpose": "post", "mime_type": "application/x-msdownload", "size_bytes": 100},
    )
    assert bad_mime.status_code == 422

    ok_media = await client.post(
        "/api/v1/media/upload-url",
        headers=ha,
        json={"purpose": "pitchdeck", "mime_type": "application/pdf", "size_bytes": 1024},
    )
    assert ok_media.status_code == 201
    assert ok_media.json()["upload_url_status"] == "s3_not_configured"

"""Phase 5 integration tests for communities, jobs, mentorship, and hubs."""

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
            "tok-owner": VerifiedIdentity(provider_uid="owner", email="owner@sprintx.test"),
            "tok-member": VerifiedIdentity(provider_uid="member", email="member@sprintx.test"),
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


async def test_communities_jobs_mentorship_and_hubs(client: AsyncClient) -> None:
    ho = {"Authorization": "Bearer tok-owner"}
    hm = {"Authorization": "Bearer tok-member"}
    owner_id = (await client.post("/api/v1/auth/session", headers=ho)).json()["user"]["id"]
    member_id = (await client.post("/api/v1/auth/session", headers=hm)).json()["user"]["id"]

    # Community create -> join request -> non-owner approve denied -> owner approves
    comm = await client.post(
        "/api/v1/communities",
        headers=ho,
        json={"name": "AI Robotics", "slug": "ai-robotics", "category": "AI"},
    )
    assert comm.status_code == 201
    cid = comm.json()["id"]

    join = await client.post(f"/api/v1/communities/{cid}/join", headers=hm)
    assert join.json()["status"] == "PENDING"
    assert (
        await client.post(f"/api/v1/communities/{cid}/members/{member_id}/approve", headers=hm)
    ).status_code == 403
    approved = await client.post(
        f"/api/v1/communities/{cid}/members/{member_id}/approve", headers=ho
    )
    assert approved.json()["status"] == "ACTIVE"

    # Job & idempotent application
    job = await client.post(
        "/api/v1/jobs",
        headers=ho,
        json={
            "title": "Flutter Engineer",
            "company_name": "SprintX",
            "description": "Build SprintX mobile experiences.",
        },
    )
    assert job.status_code == 201
    jid = job.json()["id"]
    a1 = await client.post(f"/api/v1/jobs/{jid}/apply", headers=hm, json={"note": "Interested!"})
    a2 = await client.post(f"/api/v1/jobs/{jid}/apply", headers=hm, json={"note": "Duplicate"})
    assert a1.json()["id"] == a2.json()["id"]

    # Mentorship: self blocked, mentor-only respond
    assert (
        await client.post(
            "/api/v1/mentorship/requests",
            headers=hm,
            json={"mentor_user_id": member_id, "topic": "Growth"},
        )
    ).status_code == 422
    mreq = await client.post(
        "/api/v1/mentorship/requests",
        headers=hm,
        json={"mentor_user_id": owner_id, "topic": "Seed Fundraising"},
    )
    rid = mreq.json()["id"]
    assert (
        await client.post(
            f"/api/v1/mentorship/requests/{rid}/respond",
            headers=hm,
            json={"status": "ACCEPTED"},
        )
    ).status_code == 403
    assert (
        await client.post(
            f"/api/v1/mentorship/requests/{rid}/respond",
            headers=ho,
            json={"status": "ACCEPTED"},
        )
    ).json()["status"] == "ACCEPTED"

    # Hubs
    hub = await client.post(
        "/api/v1/hubs",
        headers=ho,
        json={
            "name": "T-Hub Hyderabad",
            "hub_type": "INNOVATION_HUB",
            "location": "Hyderabad, India",
        },
    )
    assert hub.status_code == 201
    assert len((await client.get("/api/v1/hubs", headers=hm)).json()) == 1

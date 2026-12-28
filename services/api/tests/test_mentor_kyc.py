"""Phase 8 tests: Mentor KYC Applications, Dual Emails, Review Gate & Auto-Promotion."""

from collections.abc import AsyncIterator

import pytest
from httpx import ASGITransport, AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine

from app.core.config import get_settings
from app.db.base import Base
from app.db.session import get_db_session
from app.main import create_app


@pytest.fixture
async def client() -> AsyncIterator[AsyncClient]:
    get_settings.cache_clear()
    engine = create_async_engine("sqlite+aiosqlite:///:memory:", future=True)
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)
    sf = async_sessionmaker(bind=engine, class_=AsyncSession, expire_on_commit=False)
    app = create_app()

    async def override_db() -> AsyncIterator[AsyncSession]:
        async with sf() as s:
            yield s

    app.dependency_overrides[get_db_session] = override_db
    transport = ASGITransport(app=app)
    async with AsyncClient(transport=transport, base_url="http://test") as c:
        yield c
    await engine.dispose()


@pytest.mark.anyio
async def test_mentor_kyc_lifecycle_dual_emails_and_promotion(client: AsyncClient) -> None:
    # 1. Submit full application (raw Aadhaar must be masked, never stored raw!)
    submit = await client.post(
        "/api/v1/mentors/applications",
        json={
            "full_name": "Sandeep Mididoddi",
            "email": "sandeep.mentor@example.com",
            "phone": "+919876543210",
            "city": "Hyderabad",
            "linkedin_url": "https://linkedin.com/in/sandeep-sprintx",
            "company_role": "CEO · SprintX",
            "experience_years": 7,
            "tagline": "Helping deep-tech founders go from idea to Seed",
            "bio": "7+ years building EV, AI, and founder ecosystem platforms.",
            "specialties": ["Pitch Deck", "Fundraising"],
            "hourly_rate_inr": 1500,
            "daily_rate_inr": 4500,
            "govt_id_type": "AADHAAR",
            "govt_id_number": "123456784821",
            "education_degree": "B.Tech CSE",
            "education_institution": "JNTU Hyderabad",
            "education_year": "2018",
        },
    )
    assert submit.status_code == 201, submit.text
    data = submit.json()
    app_row = data["application"]
    app_id = app_row["id"]
    ref_code = app_row["reference_code"]
    assert app_row["govt_id_masked"] == "XXXX-XXXX-4821"
    assert "123456784821" not in str(app_row)
    assert data["emails_queued"] == 2

    # 2. Verify Admin queue + dual email outbox logs (MENTOR + ADMIN)
    listing = await client.get("/api/v1/admin/applications")
    assert listing.status_code == 200
    body = listing.json()
    assert any(a["reference_code"] == ref_code for a in body["applications"])
    roles = {e["recipient_role"] for e in body["email_logs"] if e["related_ref"] == ref_code}
    assert roles == {"MENTOR", "ADMIN"}

    # 3. Approve WITHOUT checking all 4 boxes must fail (400)
    bad_approve = await client.post(
        f"/api/v1/admin/applications/{app_id}/review",
        json={
            "action": "APPROVED",
            "checks": {
                "id_name_match": True,
                "id_doc_valid": False,
                "edu_verified": True,
                "profile_authentic": True,
            },
        },
    )
    assert bad_approve.status_code == 400

    # 4. Approve WITH all 4 boxes ticked -> promotes mentor + sends approval email
    good_approve = await client.post(
        f"/api/v1/admin/applications/{app_id}/review",
        json={
            "action": "APPROVED",
            "checks": {
                "id_name_match": True,
                "id_doc_valid": True,
                "edu_verified": True,
                "profile_authentic": True,
            },
            "reviewer_notes": "Govt ID & B.Tech degree verified.",
        },
    )
    assert good_approve.status_code == 200, good_approve.text
    approved_data = good_approve.json()
    assert approved_data["application"]["status"] == "APPROVED"
    assert approved_data["promoted_mentor"]["verified"] is True
    assert approved_data["email_sent"]["template_key"] == "mentor_application_approved"

    # 5. Approved mentor completes profile setup -> flips to LIVE
    setup = await client.patch(
        "/api/v1/mentors/profile/setup",
        json={
            "reference_code": ref_code,
            "tagline": "Seed fundraising & AI product architecture",
            "bio": "I help early-stage founders sharpen pitch narratives and MVP roadmaps.",
            "specialties": ["Pitch Deck", "AI / ML"],
            "tools_badges": ["google_meet", "google_calendar", "notion"],
            "hourly_rate_inr": 1800,
            "daily_rate_inr": 5000,
            "availability_label": "Mon–Fri · 6–9 PM IST",
        },
    )
    assert setup.status_code == 200, setup.text
    assert setup.json()["status"] == "LIVE"
    assert setup.json()["mentor"]["hourly"] == 1800

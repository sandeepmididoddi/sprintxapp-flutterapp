"""Gemini REST adapter with deterministic fallback when GEMINI_API_KEY is unset."""

import httpx

from app.core.config import Settings
from app.core.privacy import redact_pii


async def _call_gemini(prompt: str, settings: Settings) -> str | None:
    if not settings.gemini_api_key:
        return None
    url = (
        f"https://generativelanguage.googleapis.com/v1beta/models/"
        f"{settings.gemini_model}:generateContent"
    )
    payload = {
        "contents": [{"parts": [{"text": prompt}]}],
        "generationConfig": {"temperature": 0.4, "maxOutputTokens": 280},
    }
    try:
        async with httpx.AsyncClient(timeout=settings.request_timeout_seconds) as client:
            response = await client.post(
                url,
                params={"key": settings.gemini_api_key},
                json=payload,
            )
            response.raise_for_status()
            data = response.json()
            candidates = data.get("candidates") or []
            if not candidates:
                return None
            parts = candidates[0].get("content", {}).get("parts") or []
            return parts[0].get("text") if parts else None
    except httpx.HTTPError:
        # Non-critical path rule: never crash callers if Gemini is unavailable.
        return None


async def draft_pitch(
    *,
    startup_name: str,
    problem: str,
    solution: str,
    stage: str,
    settings: Settings,
) -> tuple[str, list[str], str, int]:
    raw_prompt = (
        f"Draft a concise 2-sentence investor pitch blurb for {startup_name} ({stage}). "
        f"Problem: {problem}. Solution: {solution}."
    )
    clean_prompt, redactions = redact_pii(raw_prompt)
    generated = await _call_gemini(clean_prompt, settings)
    clean_name, r1 = redact_pii(startup_name)
    clean_problem, r2 = redact_pii(problem)
    clean_solution, r3 = redact_pii(solution)
    total_redactions = redactions + r1 + r2 + r3

    if generated:
        return (
            generated.strip(),
            [
                f"Highlight traction metrics for {stage}",
                "Keep the call-to-action specific for investors",
                "Validate customer pain with 1 proof point",
            ],
            "gemini",
            total_redactions,
        )

    fallback = (
        f"{clean_name} is tackling a clear market gap at the {stage} stage: {clean_problem}. "
        f"By delivering {clean_solution}, the team helps customers move faster with measurable "
        f"value and scalable unit economics."
    )
    return (
        fallback,
        [
            "Add 1 concrete metric (users, pilots, or revenue)",
            f"Clarify what {stage} milestone you are raising for",
            "State your unfair advantage in one sentence",
        ],
        "local_fallback",
        total_redactions,
    )


async def summarize_event(
    *,
    title: str,
    details: str,
    settings: Settings,
) -> tuple[str, list[str], str, int]:
    clean_title, r1 = redact_pii(title)
    clean_details, r2 = redact_pii(details)
    redactions = r1 + r2
    prompt = (
        f"Summarize the startup event '{clean_title}' in 2 concise sentences: {clean_details}"
    )
    generated = await _call_gemini(prompt, settings)
    if generated:
        return (
            generated.strip(),
            ["Key founder networking", "Live demos & Q&A", "Ecosystem hub takeaways"],
            "gemini",
            redactions,
        )

    snippet = clean_details.strip()
    if len(snippet) > 160:
        snippet = snippet[:157].rstrip() + "..."
    summary = (
        f"{clean_title} brings together founders, builders, and investors in the SprintX "
        f"ecosystem. Focus: {snippet}"
    )
    return (
        summary,
        ["Arrive 15 minutes early for check-in", "Keep your QR pass ready", "Prepare a 30s intro"],
        "local_fallback",
        redactions,
    )


def discover_recommendations(*, query: str, stage: str | None = None) -> tuple[list[dict], int]:
    clean_query, redactions = redact_pii(query.lower())
    catalog = [
        {
            "id": "st-greencharge",
            "name": "GreenCharge",
            "domain": "EV & CleanTech",
            "stage": "Seed",
            "summary": "Modular EV battery swapping stations for urban fleets.",
        },
        {
            "id": "st-quantum",
            "name": "Quantum.ai",
            "domain": "AI Robotics & Compute",
            "stage": "Pre-Seed",
            "summary": "Edge inference toolkits for autonomous warehouse robotics.",
        },
        {
            "id": "st-urobotics",
            "name": "Urobotics",
            "domain": "Industrial Automation",
            "stage": "MVP",
            "summary": "Affordable pick-and-place automation cells for Indian SMEs.",
        },
        {
            "id": "st-agriwave",
            "name": "AgriWave",
            "domain": "AgriTech & IoT",
            "stage": "Seed",
            "summary": "Soil-moisture telemetry and irrigation automation for farms.",
        },
    ]
    terms = [t for t in clean_query.split() if len(t) >= 2]
    matches = []
    for item in catalog:
        haystack = f"{item['name']} {item['domain']} {item['stage']} {item['summary']}".lower()
        if stage and stage.lower() not in item["stage"].lower():
            continue
        if not terms or any(term in haystack for term in terms):
            matches.append(item)
    return matches or catalog[:3], redactions

"""Private KYC document storage (local private dir in dev; swap to S3 SSE in AWS prod)."""

import base64
import re
import uuid
from pathlib import Path

from fastapi import HTTPException, status

from app.core.config import get_settings

ALLOWED_EXTENSIONS = {".jpg", ".jpeg", ".png", ".pdf"}
MAX_DOC_BYTES = 5 * 1024 * 1024  # 5 MB

MIME_BY_EXT = {
    ".jpg": "image/jpeg",
    ".jpeg": "image/jpeg",
    ".png": "image/png",
    ".pdf": "application/pdf",
}


def storage_root() -> Path:
    root = Path(get_settings().kyc_storage_dir).resolve()
    root.mkdir(parents=True, exist_ok=True)
    return root


def mask_govt_id(id_type: str, raw_value: str) -> str:
    """Never store full Aadhaar / PAN / Passport numbers in plain text."""
    cleaned = re.sub(r"[^A-Za-z0-9]", "", raw_value.strip().upper())
    if not cleaned:
        return "Not provided"
    last4 = cleaned[-4:] if len(cleaned) >= 4 else cleaned
    if id_type.upper() == "AADHAAR":
        return f"XXXX-XXXX-{last4}"
    if id_type.upper() == "PAN":
        return f"XXXXX{last4}X"
    return f"****{last4}"


def save_kyc_document(
    app_id: str,
    kind: str,
    filename: str,
    content_base64: str,
) -> tuple[str, str]:
    """Validate & save private KYC file. Returns (storage_key, safe_display_name)."""
    safe_name = re.sub(r"[^A-Za-z0-9._-]", "_", Path(filename).name)[:120] or f"{kind}.bin"
    ext = Path(safe_name).suffix.lower()
    if ext not in ALLOWED_EXTENSIONS:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Unsupported file type '{ext}'. Allowed: JPG, PNG, PDF.",
        )

    b64_payload = content_base64.split(",", 1)[1] if "," in content_base64 else content_base64
    try:
        raw_bytes = base64.b64decode(b64_payload, validate=True)
    except Exception as exc:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Invalid base64 document payload.",
        ) from exc

    if len(raw_bytes) == 0:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Uploaded document is empty.",
        )
    if len(raw_bytes) > MAX_DOC_BYTES:
        raise HTTPException(
            status_code=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE,
            detail="Document exceeds 5 MB limit.",
        )

    rel_key = f"{app_id}/{kind}_{uuid.uuid4().hex[:10]}{ext}"
    target = (storage_root() / rel_key).resolve()
    if not target.is_relative_to(storage_root()):
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Invalid path.")

    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_bytes(raw_bytes)
    return rel_key, safe_name


def read_kyc_document(storage_key: str) -> tuple[bytes, str]:
    """Return raw bytes and MIME type safely from private storage."""
    root = storage_root()
    target = (root / storage_key).resolve()
    if not target.is_relative_to(root) or not target.exists() or not target.is_file():
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="KYC document not found.",
        )
    mime = MIME_BY_EXT.get(target.suffix.lower(), "application/octet-stream")
    return target.read_bytes(), mime

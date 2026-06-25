import os
from dataclasses import dataclass

from dotenv import load_dotenv


load_dotenv()


@dataclass(frozen=True)
class Settings:
    judge0_base_url: str = os.getenv("JUDGE0_BASE_URL", "https://ce.judge0.com").rstrip("/")
    judge0_auth_token: str | None = os.getenv("JUDGE0_AUTH_TOKEN") or None
    judge0_c_language_id: int = int(os.getenv("JUDGE0_C_LANGUAGE_ID", "50"))
    judge0_request_timeout_seconds: float = float(
        os.getenv("JUDGE0_REQUEST_TIMEOUT_SECONDS", "30")
    )
    allowed_origins: tuple[str, ...] = tuple(
        origin.strip()
        for origin in os.getenv("ALLOWED_ORIGINS", "*").split(",")
        if origin.strip()
    )


settings = Settings()

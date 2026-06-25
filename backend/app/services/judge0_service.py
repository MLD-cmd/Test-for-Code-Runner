import httpx
from fastapi import HTTPException, status

from app.config import settings
from app.schemas import Judge0Status, RunnerResult


PENDING_STATUS_IDS = {1, 2}


def _headers() -> dict[str, str]:
    headers = {"Content-Type": "application/json"}
    if settings.judge0_auth_token:
        headers["X-Auth-Token"] = settings.judge0_auth_token
    return headers


def _normalize_result(result: dict) -> RunnerResult:
    status_payload = result.get("status") or {}
    status_id = status_payload.get("id")
    status_description = status_payload.get("description") or "Unknown"
    compiled = status_id not in {6}

    return RunnerResult(
        status=Judge0Status(id=status_id, description=status_description),
        compiled=compiled,
        stdout=result.get("stdout"),
        stderr=result.get("stderr"),
        compile_output=result.get("compile_output"),
        exit_code=result.get("exit_code"),
        time=result.get("time"),
        memory=result.get("memory"),
        raw_status_id=status_id,
    )


async def run_c_code(source_code: str, stdin: str = "") -> RunnerResult:
    payload = {
        "source_code": source_code,
        "language_id": settings.judge0_c_language_id,
        "stdin": stdin,
        "cpu_time_limit": 2,
        "wall_time_limit": 5,
        "memory_limit": 128000,
        "enable_network": False,
    }

    try:
        async with httpx.AsyncClient(
            timeout=settings.judge0_request_timeout_seconds
        ) as client:
            response = await client.post(
                f"{settings.judge0_base_url}/submissions",
                params={"base64_encoded": "false", "wait": "true"},
                headers=_headers(),
                json=payload,
            )
            response.raise_for_status()
    except httpx.ConnectError as exc:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail=(
                "Cannot connect to Judge0. Check that Judge0 is running at "
                f"{settings.judge0_base_url}."
            ),
        ) from exc
    except httpx.HTTPStatusError as exc:
        raise HTTPException(
            status_code=status.HTTP_502_BAD_GATEWAY,
            detail=f"Judge0 returned HTTP {exc.response.status_code}: {exc.response.text}",
        ) from exc
    except httpx.HTTPError as exc:
        raise HTTPException(
            status_code=status.HTTP_502_BAD_GATEWAY,
            detail=f"Judge0 request failed: {exc}",
        ) from exc

    result = response.json()
    if "token" in result and "status" not in result:
        result = await _poll_submission(result["token"])

    result_status_id = (result.get("status") or {}).get("id")
    if result_status_id in PENDING_STATUS_IDS and result.get("token"):
        result = await _poll_submission(result["token"])

    return _normalize_result(result)


async def _poll_submission(token: str) -> dict:
    async with httpx.AsyncClient(timeout=settings.judge0_request_timeout_seconds) as client:
        for _ in range(15):
            response = await client.get(
                f"{settings.judge0_base_url}/submissions/{token}",
                params={"base64_encoded": "false"},
                headers=_headers(),
            )
            response.raise_for_status()
            result = response.json()
            status_id = (result.get("status") or {}).get("id")
            if status_id not in PENDING_STATUS_IDS:
                return result

        raise HTTPException(
            status_code=status.HTTP_504_GATEWAY_TIMEOUT,
            detail="Judge0 submission did not finish before the POC timeout.",
        )


async def fetch_languages() -> list[dict]:
    try:
        async with httpx.AsyncClient(
            timeout=settings.judge0_request_timeout_seconds
        ) as client:
            response = await client.get(
                f"{settings.judge0_base_url}/languages",
                headers=_headers(),
            )
            response.raise_for_status()
            return response.json()
    except httpx.HTTPError as exc:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail=f"Could not fetch Judge0 languages: {exc}",
        ) from exc

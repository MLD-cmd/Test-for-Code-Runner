from fastapi import APIRouter, File, Form, HTTPException, UploadFile, status

from app.schemas import HandwrittenSubmissionResult, RunCodeRequest, RunnerResult
from app.services.judge0_service import fetch_languages, run_c_code
from app.services.transcription_service import transcribe_handwritten_c_code

router = APIRouter(prefix="/api/v1", tags=["submissions"])


@router.get("/judge0/languages")
async def judge0_languages() -> list[dict]:
    return await fetch_languages()


@router.post("/run/c", response_model=RunnerResult)
async def run_c(request: RunCodeRequest) -> RunnerResult:
    return await run_c_code(
        source_code=request.source_code,
        stdin=request.stdin,
    )


@router.post("/submissions/handwritten", response_model=HandwrittenSubmissionResult)
async def submit_handwritten_code(
    image: UploadFile = File(...),
    ocr_text: str | None = Form(default=None),
    source_code: str | None = Form(default=None),
    stdin: str = Form(default=""),
) -> HandwrittenSubmissionResult:
    image_bytes = await image.read()
    raw_ocr_text = (ocr_text or source_code or "").strip()
    if not raw_ocr_text:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail=(
                "Provide ocr_text. For the POC this is the temporary output of "
                "the future custom OCR module."
            ),
        )

    recognized_code, transcription_mode = await transcribe_handwritten_c_code(
        image=image,
        ocr_text=raw_ocr_text,
    )
    runner_result = await run_c_code(source_code=recognized_code, stdin=stdin)

    return HandwrittenSubmissionResult(
        filename=image.filename,
        content_type=image.content_type,
        image_size_bytes=len(image_bytes),
        raw_ocr_text=raw_ocr_text,
        corrected_code=recognized_code,
        correction_mode=transcription_mode,
        recognized_code=recognized_code,
        transcription_mode=transcription_mode,
        runner=runner_result,
    )

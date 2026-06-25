from pydantic import BaseModel, Field


class RunCodeRequest(BaseModel):
    source_code: str = Field(..., min_length=1)
    stdin: str = ""


class Judge0Status(BaseModel):
    id: int | None = None
    description: str = "Unknown"


class RunnerResult(BaseModel):
    status: Judge0Status
    compiled: bool
    stdout: str | None = None
    stderr: str | None = None
    compile_output: str | None = None
    exit_code: int | None = None
    time: str | None = None
    memory: int | None = None
    raw_status_id: int | None = None


class HandwrittenSubmissionResult(BaseModel):
    filename: str | None
    content_type: str | None
    image_size_bytes: int
    raw_ocr_text: str
    corrected_code: str
    correction_mode: str
    recognized_code: str
    transcription_mode: str
    runner: RunnerResult

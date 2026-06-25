from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.api.submissions import router as submissions_router
from app.config import settings


app = FastAPI(
    title="MaestrAI Code Runner POC",
    version="0.1.0",
    description="FastAPI backend for compiling and running transcribed handwritten C code.",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=list(settings.allowed_origins),
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(submissions_router)


@app.get("/health")
async def health() -> dict[str, str]:
    return {
        "status": "ok",
        "judge0_base_url": settings.judge0_base_url,
    }

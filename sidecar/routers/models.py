import asyncio
import json
from pathlib import Path

from fastapi import APIRouter, BackgroundTasks, HTTPException, Request
from huggingface_hub import snapshot_download
from pydantic import BaseModel
from sqlalchemy import text
from sse_starlette.sse import EventSourceResponse

from config import config
from database import AsyncSessionLocal
from services.llm_startup import get_persisted_model_id


router = APIRouter(prefix="/models", tags=["models"])

SUPPORTED_MODELS = [
    {
        "id": "mlx-community/Qwen2.5-7B-Instruct-4bit",
        "chip": "apple_silicon",
        "size_gb": 4.2,
        "label": "Recommended",
        "name": "Qwen2.5 7B Instruct 4-bit",
        "description": "Balanced quality and speed for Apple Silicon Macs.",
        "min_ram_gb": 16,
    },
    {
        "id": "mlx-community/gemma-4-e4b-it-4bit",
        "chip": "apple_silicon",
        "size_gb": 5.2,
        "label": "Fast",
        "name": "Gemma 4 E4B Instruct 4-bit",
        "description": "Google Gemma 4 edge model (google/gemma-4-e4b-it), optimized for Apple Silicon.",
        "min_ram_gb": 16,
    },
    {
        "id": "mlx-community/Phi-4-mini-instruct-4bit",
        "chip": "apple_silicon",
        "size_gb": 2.4,
        "label": None,
        "name": "Phi-4 Mini Instruct 4-bit",
        "description": "Compact instruction model for Apple Silicon.",
        "min_ram_gb": 8,
    },
    {
        "id": "mlx-community/Mistral-7B-Instruct-v0.3-4bit",
        "chip": "apple_silicon",
        "size_gb": 4.1,
        "label": None,
        "name": "Mistral 7B Instruct v0.3 4-bit",
        "description": "General-purpose 7B instruction model.",
        "min_ram_gb": 16,
    },
    {
        "id": "deepreinforce-ai/Ornith-1.0-9B",
        "repo_id": "mlx-community/Ornith-1.0-9B-4bit",
        "chip": "apple_silicon",
        "size_gb": 5.0,
        "label": None,
        "name": "Ornith 1.0 9B",
        "description": "DeepReinforce's efficient 9B Qwen3.5 model. MLX 4-bit build for Apple Silicon.",
        "min_ram_gb": 16,
    },
    {
        "id": "meta-llama/Llama-3.2-3B-Instruct",
        "repo_id": "mlx-community/Llama-3.2-3B-Instruct-4bit",
        "chip": "apple_silicon",
        "size_gb": 1.8,
        "label": None,
        "name": "Llama 3.2 3B Instruct",
        "description": "Meta's compact 3B instruction model. MLX 4-bit build for Apple Silicon.",
        "min_ram_gb": 8,
    },
    {
        "id": "mradermacher/gemma-4-E4B-it-GGUF",
        "chip": "intel_mac",
        "size_gb": 5.4,
        "label": "Intel Mac",
        "name": "Gemma 4 E4B Instruct GGUF",
        "description": "GGUF build of google/gemma-4-e4b-it for Intel Macs via llama.cpp.",
        "min_ram_gb": 16,
    },
]

_download_state = {
    "model_id": "",
    "status": "idle",
    "done": False,
    "error": "",
}


class ModelDownloadRequest(BaseModel):
    model_id: str


class ModelLoadRequest(BaseModel):
    model_id: str


@router.get("")
async def list_models() -> list[dict]:
    active_model = await get_persisted_model_id() or ""
    return [
        {
            **model,
            "downloaded": _model_path(model["id"]).exists(),
            "active": model["id"] == active_model,
        }
        for model in SUPPORTED_MODELS
    ]


@router.post("/download")
async def download_model(
    payload: ModelDownloadRequest,
    background_tasks: BackgroundTasks,
) -> dict:
    model = _supported_model(payload.model_id)
    _download_state.update(
        {
            "model_id": model["id"],
            "status": "downloading",
            "done": False,
            "error": "",
        }
    )
    background_tasks.add_task(_download_snapshot, model["id"])
    return {"status": "downloading"}


@router.get("/download/progress")
async def download_progress() -> EventSourceResponse:
    async def event_generator():
        while True:
            model_id = _download_state["model_id"]
            if not model_id:
                yield _sse(
                    "progress",
                    {
                        "model_id": "",
                        "progress": 0,
                        "downloaded_gb": 0,
                        "total_gb": 0,
                    },
                )
                await asyncio.sleep(1)
                continue

            model = _supported_model(model_id)
            total_gb = model["size_gb"]
            downloaded_gb = _directory_size_gb(_model_path(model_id))
            progress = min(100, int((downloaded_gb / total_gb) * 100)) if total_gb else 0

            yield _sse(
                "progress",
                {
                    "model_id": model_id,
                    "progress": progress,
                    "downloaded_gb": round(downloaded_gb, 3),
                    "total_gb": total_gb,
                },
            )

            if _download_state["done"]:
                yield _sse("done", {"model_id": model_id})
                break

            if _download_state["error"]:
                yield _sse("error", {"message": _download_state["error"]})
                break

            await asyncio.sleep(1)

    return EventSourceResponse(event_generator())


@router.post("/load")
async def load_model(payload: ModelLoadRequest, request: Request) -> dict:
    model = _supported_model(payload.model_id)
    model_path = _model_path(model["id"])
    if not model_path.exists():
        raise HTTPException(status_code=404, detail="Model is not downloaded")

    await request.app.state.llm.load_model(str(model_path))

    async with AsyncSessionLocal() as db:
        await db.execute(
            text("UPDATE settings SET active_model = :model_id WHERE id = 1"),
            {"model_id": model["id"]},
        )
        await db.commit()

    return {"status": "loaded", "model_id": model["id"]}


@router.post("/unload")
async def unload_model(request: Request) -> dict:
    llm = request.app.state.llm
    if not llm.is_loaded():
        return {"status": "unloaded", "model_id": await get_persisted_model_id() or ""}

    await llm.unload_model()
    model_id = await get_persisted_model_id() or ""
    return {"status": "unloaded", "model_id": model_id}


@router.get("/active")
async def active_model(request: Request) -> dict:
    persisted_model_id = await get_persisted_model_id() or ""
    return {
        "model_id": persisted_model_id,
        "loaded": request.app.state.llm.is_loaded(),
    }


def _supported_model(model_id: str) -> dict:
    for model in SUPPORTED_MODELS:
        if model["id"] == model_id:
            return model

    raise HTTPException(status_code=404, detail="Unsupported model")


def resolve_model_id(model_name: str) -> str:
    if not model_name:
        return ""

    for model in SUPPORTED_MODELS:
        if str(_model_path(model["id"])) == model_name or model["id"] == model_name:
            return model["id"]

    return model_name


def _model_path(model_id: str) -> Path:
    return config.model_path(model_id)


def _download_snapshot(model_id: str) -> None:
    model = _supported_model(model_id)
    repo_id = model.get("repo_id", model["id"])
    try:
        snapshot_download(
            repo_id=repo_id,
            local_dir=_model_path(model_id),
        )
        _download_state.update({"status": "done", "done": True, "error": ""})
    except Exception as error:
        _download_state.update({"status": "error", "done": False, "error": str(error)})


def _directory_size_gb(path: Path) -> float:
    if not path.exists():
        return 0

    size_bytes = sum(file.stat().st_size for file in path.rglob("*") if file.is_file())
    return size_bytes / 1_000_000_000


def _sse(event: str, data: dict) -> dict:
    return {"event": event, "data": json.dumps(data)}

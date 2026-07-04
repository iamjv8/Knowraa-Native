from fastapi import APIRouter, Request
from pydantic import BaseModel

from config import config
from routers.models import _model_path, resolve_model_id
from services.llm_startup import get_persisted_model_id


router = APIRouter()


class RagModelHealth(BaseModel):
    model_id: str
    downloaded: bool
    loaded: bool
    status: str
    progress: float = 0.0
    message: str = ""
    size_gb: float = 0.0


class HealthResponse(BaseModel):
    status: str
    llm_loaded: bool
    model: str
    chip: str
    onboarding_required: bool
    embedding_model: RagModelHealth
    reranker_model: RagModelHealth


@router.get("/health", response_model=HealthResponse)
async def health(request: Request) -> HealthResponse:
    llm = getattr(request.app.state, "llm", None)
    llm_loaded = llm.is_loaded() if llm is not None else False
    persisted_model_id = await get_persisted_model_id() or ""

    if llm_loaded:
        model = resolve_model_id(llm.get_model_name())
    else:
        model = persisted_model_id

    chip = "apple_silicon" if config.is_apple_silicon else "intel_mac"
    model_configured = bool(
        persisted_model_id and _model_path(persisted_model_id).exists()
    )
    onboarding_required = not llm_loaded and not model_configured
    rag_models = getattr(request.app.state, "rag_models", {})

    return HealthResponse(
        status="ok",
        llm_loaded=llm_loaded,
        model=model,
        chip=chip,
        onboarding_required=onboarding_required,
        embedding_model=_rag_model_health(rag_models, "embedding", config.embedding_model),
        reranker_model=_rag_model_health(rag_models, "reranker", config.reranker_model),
    )


def _rag_model_health(rag_models: dict, key: str, model_id: str) -> RagModelHealth:
    state = rag_models.get(key)
    if state is None:
        return RagModelHealth(
            model_id=model_id,
            downloaded=False,
            loaded=False,
            status="starting",
            progress=0.0,
            message="Starting sidecar",
            size_gb=0.0,
        )

    return RagModelHealth(
        model_id=state.model_id,
        downloaded=state.downloaded,
        loaded=state.loaded,
        status=state.status,
        progress=state.progress,
        message=state.message,
        size_gb=state.size_gb,
    )

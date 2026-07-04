import logging
from dataclasses import dataclass

from config import config
from services.embedding import EmbeddingEngine
from services.huggingface_models import download_model_async, is_model_downloaded
from services.reranker import Reranker

logger = logging.getLogger("knowraa.sidecar")


@dataclass
class RagModelState:
    model_id: str
    downloaded: bool = False
    loaded: bool = False
    status: str = "pending"
    progress: float = 0.0
    message: str = ""
    size_gb: float = 0.0


def create_initial_rag_states() -> dict[str, RagModelState]:
    return {
        "embedding": RagModelState(
            model_id=config.embedding_model,
            size_gb=config.embedding_model_size_gb,
            message="Waiting to prepare embedding model",
        ),
        "reranker": RagModelState(
            model_id=config.reranker_model,
            size_gb=config.reranker_model_size_gb,
            message="Waiting to prepare reranker model",
        ),
    }


async def bootstrap_rag_models(
    embedding_engine: EmbeddingEngine,
    reranker: Reranker,
    states: dict[str, RagModelState],
) -> dict[str, RagModelState]:
    await _prepare_model(
        role="embedding",
        state=states["embedding"],
        download=lambda: download_model_async(config.embedding_model),
        load=embedding_engine.load,
        is_loaded=embedding_engine.is_ready,
    )
    await _prepare_model(
        role="reranker",
        state=states["reranker"],
        download=lambda: download_model_async(config.reranker_model),
        load=reranker.load,
        is_loaded=reranker.is_loaded,
    )

    return states


async def _prepare_model(
    *,
    role: str,
    state: RagModelState,
    download,
    load,
    is_loaded,
) -> None:
    state.model_id = state.model_id or config.embedding_model
    state.downloaded = is_model_downloaded(state.model_id)
    state.status = "cached" if state.downloaded else "missing"
    state.progress = 1.0 if state.downloaded else 0.0
    state.message = f"{role.title()} model ready to load" if state.downloaded else f"Preparing {role} model"

    if not state.downloaded:
        logger.warning(
            "RAG %s model is not downloaded yet: %s. Downloading from Hugging Face...",
            role,
            state.model_id,
        )
        state.status = "downloading"
        state.progress = 0.05
        state.message = f"Downloading {state.model_id}"
        try:
            await download()
            state.downloaded = True
            state.status = "downloaded"
            state.progress = 0.85
            state.message = f"Downloaded {state.model_id}"
            logger.info("RAG %s model downloaded: %s", role, state.model_id)
        except Exception as error:
            state.status = f"download_failed: {error}"
            state.progress = 0.0
            state.message = f"Failed to download {state.model_id}"
            logger.exception("Failed to download RAG %s model %s", role, state.model_id)
            return

    state.status = "loading"
    state.progress = max(state.progress, 0.9)
    state.message = f"Loading {state.model_id}"
    try:
        await load()
        if is_loaded():
            state.status = "ready"
            state.loaded = True
            state.progress = 1.0
            state.message = f"{state.model_id} ready"
            logger.info("RAG %s model loaded: %s", role, state.model_id)
        else:
            state.status = "load_failed"
            state.progress = 0.0
            state.message = f"Failed to load {state.model_id}"
            logger.error("RAG %s model did not load: %s", role, state.model_id)
    except Exception as error:
        state.status = f"load_failed: {error}"
        state.progress = 0.0
        state.message = f"Failed to load {state.model_id}"
        logger.exception("Failed to load RAG %s model %s", role, state.model_id)

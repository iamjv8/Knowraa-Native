from contextlib import asynccontextmanager
import asyncio
import contextlib
import logging
import os
import platform
import subprocess

import chromadb
from chromadb.config import Settings
from fastapi import FastAPI

from config import config
from database import init_db
from routers import chat, documents, health, models, settings
from services.embedding import EmbeddingEngine
from services.llm import get_llm_provider
from services.llm_startup import load_persisted_llm
from services.rag_model_bootstrap import bootstrap_rag_models, create_initial_rag_states
from services.reranker import Reranker


logger = logging.getLogger("knowraa.sidecar")


@asynccontextmanager
async def lifespan(app: FastAPI):
    config.ensure_dirs()
    await init_db()

    chroma_client = chromadb.PersistentClient(
        path=str(config.chroma_dir),
        settings=Settings(anonymized_telemetry=False),
    )
    app.state.collection = chroma_client.get_or_create_collection(
        name="knowraa_documents",
        metadata={"hnsw:space": "cosine"},
    )

    app.state.embedding_engine = EmbeddingEngine()
    _warn_if_low_memory_for_reranker()
    app.state.reranker = Reranker()
    app.state.rag_models = create_initial_rag_states()
    app.state.rag_bootstrap_task = asyncio.create_task(
        bootstrap_rag_models(
            app.state.embedding_engine,
            app.state.reranker,
            app.state.rag_models,
        )
    )
    app.state.llm = get_llm_provider()
    await load_persisted_llm(app.state.llm)

    yield

    app.state.rag_bootstrap_task.cancel()
    with contextlib.suppress(asyncio.CancelledError):
        await app.state.rag_bootstrap_task


app = FastAPI(title="Knowraa Sidecar", lifespan=lifespan)

app.include_router(health.router)
app.include_router(documents.router)
app.include_router(chat.router)
app.include_router(models.router)
app.include_router(settings.router)

if os.environ.get("DEBUG_MODE", "").lower() == "true":
    from routers import debug

    app.include_router(debug.router)


def _warn_if_low_memory_for_reranker() -> None:
    memory_gb = _system_memory_gb()
    if memory_gb and memory_gb < 8:
        logger.warning(
            "System RAM is %.1fGB. Loading the reranker may be tight on low-memory Macs; "
            "a future settings toggle can disable reranking if needed.",
            memory_gb,
        )


def _system_memory_gb() -> float:
    if platform.system() == "Darwin":
        try:
            output = subprocess.check_output(["sysctl", "-n", "hw.memsize"], text=True)
            return int(output.strip()) / 1_000_000_000
        except Exception:
            return 0

    try:
        return (os.sysconf("SC_PAGE_SIZE") * os.sysconf("SC_PHYS_PAGES")) / 1_000_000_000
    except (AttributeError, ValueError, OSError):
        return 0

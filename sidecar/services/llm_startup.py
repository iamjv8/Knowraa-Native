import logging

from sqlalchemy import text

from config import config
from database import AsyncSessionLocal

logger = logging.getLogger("knowraa.sidecar")


async def get_persisted_model_id() -> str | None:
    async with AsyncSessionLocal() as db:
        result = await db.execute(text("SELECT active_model FROM settings WHERE id = 1"))
        row = result.mappings().first()

    if row is None:
        return None

    model_id = row["active_model"]
    return model_id or None


async def ensure_llm_loaded(llm) -> bool:
    if llm.is_loaded():
        return True

    model_id = await get_persisted_model_id()
    if not model_id:
        return False

    model_path = config.model_path(model_id)
    if not model_path.exists():
        logger.info("Persisted model %s is not on disk yet", model_id)
        return False

    try:
        await llm.load_model(str(model_path))
        logger.info("Loaded persisted model: %s", model_id)
        return True
    except Exception:
        logger.exception("Failed to load persisted model %s", model_id)
        return False


async def load_persisted_llm(llm) -> str | None:
    """Load the last active LLM from disk when the sidecar starts."""
    if not await ensure_llm_loaded(llm):
        return None

    return await get_persisted_model_id()

import asyncio
import logging
from pathlib import Path

from huggingface_hub import snapshot_download

from config import config

logger = logging.getLogger("knowraa.sidecar")

_DOWNLOAD_MARKERS = ("config.json", "modules.json", "model.safetensors", "pytorch_model.bin")


def local_model_path(repo_id: str) -> Path:
    return config.model_path(repo_id)


def is_model_downloaded(repo_id: str) -> bool:
    model_path = local_model_path(repo_id)
    if not model_path.exists():
        return False

    return any((model_path / marker).exists() for marker in _DOWNLOAD_MARKERS)


def download_model(repo_id: str) -> None:
    model_path = local_model_path(repo_id)
    model_path.parent.mkdir(parents=True, exist_ok=True)

    logger.info("Downloading Hugging Face model to %s", model_path)
    snapshot_download(repo_id, local_dir=model_path)
    logger.info("Finished downloading Hugging Face model: %s", repo_id)


async def download_model_async(repo_id: str) -> None:
    loop = asyncio.get_running_loop()
    await loop.run_in_executor(None, download_model, repo_id)

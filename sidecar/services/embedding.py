import hashlib
import logging
import math

from config import config
from services.huggingface_models import local_model_path

logger = logging.getLogger("knowraa.sidecar")

NOMIC_QUERY_PREFIX = "search_query: "
NOMIC_DOCUMENT_PREFIX = "search_document: "


def _uses_nomic_prefixes() -> bool:
    return "nomic-embed" in config.embedding_model


class EmbeddingEngine:
    def __init__(self) -> None:
        self._model = None
        self._backend = ""

    @property
    def model_id(self) -> str:
        return config.embedding_model

    @property
    def model_path(self) -> str:
        return str(local_model_path(config.embedding_model))

    @property
    def loaded(self) -> bool:
        return self._model is not None

    def is_ready(self) -> bool:
        return self._backend == "sentence_transformers" and self._model is not None

    async def load(self) -> None:
        self._load_sentence_transformer()

    def _load_sentence_transformer(self) -> None:
        try:
            from sentence_transformers import SentenceTransformer

            model_kwargs = {}
            if _uses_nomic_prefixes():
                model_kwargs["trust_remote_code"] = True

            self._model = SentenceTransformer(self.model_path, **model_kwargs)
            self._backend = "sentence_transformers"
            logger.info("Embedding model loaded from %s", self.model_path)
        except Exception as error:
            self._model = True
            self._backend = "deterministic"
            logger.warning(
                "Falling back to deterministic embeddings because %s failed to load: %s",
                self.model_id,
                error,
            )

    def embed(self, texts: list[str], *, task: str = "document") -> list[list[float]]:
        if self._model is None:
            raise RuntimeError("Embedding engine is not loaded")

        if self._backend == "deterministic":
            return [_deterministic_embedding(text) for text in texts]

        encoded_texts = _apply_task_prefixes(texts, task=task)
        vectors = self._model.encode(encoded_texts)

        if hasattr(vectors, "tolist"):
            return vectors.tolist()

        return [list(vector) for vector in vectors]

    def embed_query(self, query: str) -> list[float]:
        return self.embed([query], task="query")[0]


def _apply_task_prefixes(texts: list[str], *, task: str) -> list[str]:
    if not _uses_nomic_prefixes():
        return texts

    prefix = NOMIC_QUERY_PREFIX if task == "query" else NOMIC_DOCUMENT_PREFIX
    return [f"{prefix}{text}" for text in texts]


def _deterministic_embedding(text: str, dimensions: int = 768) -> list[float]:
    values: list[float] = []
    seed = text.encode("utf-8")

    for index in range(dimensions):
        digest = hashlib.sha256(seed + index.to_bytes(2, "big")).digest()
        value = int.from_bytes(digest[:4], "big") / 0xFFFFFFFF
        values.append((value * 2.0) - 1.0)

    norm = math.sqrt(sum(value * value for value in values)) or 1.0
    return [value / norm for value in values]

import asyncio
import logging

from config import config
from services.huggingface_models import local_model_path

logger = logging.getLogger("knowraa.sidecar")


class Reranker:
    """
    Cross-encoder reranker. Loaded once at startup, reused across requests.
    Takes (query, candidate_chunks) and returns them re-sorted by relevance.
    """

    def __init__(self) -> None:
        self._model = None

    @property
    def model_id(self) -> str:
        return config.reranker_model

    @property
    def model_path(self) -> str:
        return str(local_model_path(config.reranker_model))

    async def load(self) -> None:
        from sentence_transformers import CrossEncoder

        loop = asyncio.get_running_loop()
        self._model = await loop.run_in_executor(
            None,
            lambda: CrossEncoder(self.model_path, max_length=512),
        )
        logger.info("Reranker model loaded from %s", self.model_path)

    def rerank(self, query: str, chunks: list, top_k: int = 5) -> list:
        """
        chunks: list of RetrievedChunk objects (must have .text attribute)
        Returns: top_k chunks re-sorted by cross-encoder relevance score,
                 with chunk.score overwritten by the new rerank score.
        """
        if not chunks:
            return []

        pairs = [[query, chunk.text] for chunk in chunks]
        rerank_scores = self._model.predict(pairs)

        scored = list(zip(chunks, rerank_scores))
        scored.sort(key=lambda item: item[1], reverse=True)

        result = []
        for chunk, score in scored[:top_k]:
            chunk.score = float(score)
            result.append(chunk)

        return result

    def is_loaded(self) -> bool:
        return self._model is not None

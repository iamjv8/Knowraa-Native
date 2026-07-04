from dataclasses import dataclass
from typing import Any

from config import config


MIN_RELEVANCE_SCORE = 0.22
MAX_CONTEXT_CHARS_PER_SOURCE = 1_200


@dataclass
class RetrievedChunk:
    chunk_id: str
    text: str
    metadata: dict
    score: float


async def retrieve(
    query: str,
    collection,
    embedding_engine,
    top_k: int = config.candidate_k,
    doc_ids: list[str] | None = None,
) -> list[RetrievedChunk]:
    if not embedding_engine.loaded:
        await embedding_engine.load()

    vector = embedding_engine.embed_query(query)
    where = {"doc_id": {"$in": doc_ids}} if doc_ids else None
    results = collection.query(
        query_embeddings=[vector],
        n_results=top_k,
        where=where,
        include=["documents", "metadatas", "distances"],
    )

    ids = _first_result_set(results.get("ids"))
    documents = _first_result_set(results.get("documents"))
    metadatas = _first_result_set(results.get("metadatas"))
    distances = _first_result_set(results.get("distances"))

    chunks: list[RetrievedChunk] = []
    seen: set[tuple[str, int, str]] = set()
    for index, chunk_id in enumerate(ids):
        distance = distances[index] if index < len(distances) else 1.0
        text = documents[index] if index < len(documents) else ""
        metadata = metadatas[index] if index < len(metadatas) else {}
        score = 1 - float(distance)
        dedupe_key = (
            str(metadata.get("filename", "")),
            int(metadata.get("page_number", -1) or -1),
            _normalize_for_dedupe(text),
        )

        if not text.strip() or score < MIN_RELEVANCE_SCORE or dedupe_key in seen:
            continue

        seen.add(dedupe_key)
        chunks.append(
            RetrievedChunk(
                chunk_id=chunk_id,
                text=text.strip(),
                metadata=metadata,
                score=score,
            )
        )

        if len(chunks) >= top_k:
            break

    return chunks


async def retrieve_and_rerank(
    query: str,
    collection,
    embedding_engine,
    reranker,
    candidate_k: int = config.candidate_k,
    final_k: int = config.top_k,
    doc_ids: list[str] | None = None,
) -> list[RetrievedChunk]:
    """
    Two-stage retrieval:
    1. Vector search gets candidate_k chunks.
    2. Cross-encoder reranks candidates and returns final_k chunks.
    """
    candidates = await retrieve(
        query=query,
        collection=collection,
        embedding_engine=embedding_engine,
        top_k=candidate_k,
        doc_ids=doc_ids,
    )
    if not candidates:
        return []

    return reranker.rerank(query, candidates, top_k=final_k)


def build_rag_prompt(query: str, chunks: list[RetrievedChunk]) -> str:
    context = "\n\n---\n\n".join(
        f"[{index}] {chunk.metadata.get('filename', 'Unknown')}, "
        f"page {chunk.metadata.get('page_number', -1)}, "
        f"relevance {chunk.score:.2f}\n"
        f"{_trim_context(chunk.text)}"
        for index, chunk in enumerate(chunks, start=1)
    )

    return f"""You are Knowraa, a private local research assistant.

Use only the context below to answer the question. Sources are labeled [1], [2], and so on.

Rules:
- Give one clear answer in Markdown. Do not show your reasoning, planning, or analysis steps.
- Use **bold** for key terms, names, amounts, and dates.
- Use bullet lists (- item) when listing multiple points.
- Use a short ## heading only when the answer has clear sections.
- Cite claims inline with [1], [2], etc. Never write "[Source N]".
- If the context is insufficient, reply only: "I don't find enough information in your documents to answer that."
- Do not invent facts or use outside knowledge.
- Keep simple questions to one short paragraph.

CONTEXT:
{context}

QUESTION: {query}

Answer:"""


def not_enough_information_answer() -> str:
    return "I don't find enough information in your documents to answer that."


def _first_result_set(value: Any) -> list:
    if not value:
        return []

    return value[0] if isinstance(value[0], list) else value


def _normalize_for_dedupe(text: str) -> str:
    return " ".join(text.lower().split())[:240]


def _trim_context(text: str) -> str:
    clean_text = " ".join(text.split())
    if len(clean_text) <= MAX_CONTEXT_CHARS_PER_SOURCE:
        return clean_text

    return f"{clean_text[:MAX_CONTEXT_CHARS_PER_SOURCE]}..."

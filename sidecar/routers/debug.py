from fastapi import APIRouter, Request
from pydantic import BaseModel, Field

from services.retrieval import retrieve


router = APIRouter(prefix="/debug", tags=["debug"])


class DebugRetrieveRequest(BaseModel):
    query: str
    doc_ids: list[str] = Field(default_factory=list)
    top_k: int = 10


@router.post("/retrieve")
async def debug_retrieve(payload: DebugRetrieveRequest, request: Request) -> dict:
    embedding_engine = request.app.state.embedding_engine
    if not embedding_engine.loaded:
        await embedding_engine.load()

    query_vector = embedding_engine.embed_query(payload.query)
    chunks = await retrieve(
        query=payload.query,
        collection=request.app.state.collection,
        embedding_engine=embedding_engine,
        top_k=payload.top_k,
        doc_ids=payload.doc_ids,
    )

    return {
        "query": payload.query,
        "embedding_dim": len(query_vector),
        "results": [
            {
                "rank": rank,
                "score": chunk.score,
                "filename": str(chunk.metadata.get("filename", "")),
                "page_number": int(chunk.metadata.get("page_number", -1) or -1),
                "chunk_index": int(chunk.metadata.get("chunk_index", -1) or -1),
                "text": chunk.text,
                "char_count": len(chunk.text),
            }
            for rank, chunk in enumerate(chunks, start=1)
        ],
    }

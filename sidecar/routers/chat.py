import json
from uuid import uuid4

from fastapi import APIRouter, Request
from pydantic import BaseModel, Field
from sqlalchemy import text
from sse_starlette.sse import EventSourceResponse

from config import config
from database import AsyncSessionLocal
from services.llm_startup import ensure_llm_loaded
from services.retrieval import RetrievedChunk, build_rag_prompt, not_enough_information_answer, retrieve_and_rerank
from services.llm.response_cleaner import clean_assistant_response

router = APIRouter(prefix="/chat", tags=["chat"])


class ChatRequest(BaseModel):
    query: str
    doc_ids: list[str] = Field(default_factory=list)
    conversation_id: str | None = None


@router.post("/stream")
async def stream_chat(chat_request: ChatRequest, request: Request) -> EventSourceResponse:
    async def event_generator():
        try:
            llm_provider = request.app.state.llm
            if not llm_provider.is_loaded():
                if not await ensure_llm_loaded(llm_provider):
                    yield _sse("error", {"message": "Model not loaded. Open Settings to load your model."})
                    return

            chunks = await retrieve_and_rerank(
                query=chat_request.query,
                collection=request.app.state.collection,
                embedding_engine=request.app.state.embedding_engine,
                reranker=request.app.state.reranker,
                candidate_k=config.candidate_k,
                final_k=config.top_k,
                doc_ids=chat_request.doc_ids,
            )

            if not chunks:
                conversation_id = chat_request.conversation_id or str(uuid4())
                answer = not_enough_information_answer()
                await _save_messages(
                    conversation_id=conversation_id,
                    query=chat_request.query,
                    answer=answer,
                    sources=[],
                )
                yield _sse("token", {"token": answer})
                yield _sse("sources", {"sources": []})
                yield _sse(
                    "done",
                    {
                        "conversation_id": conversation_id,
                        "total_tokens": len(answer.split()),
                    },
                )
                return

            prompt = build_rag_prompt(chat_request.query, chunks)
            answer_parts: list[str] = []
            total_tokens = 0

            async for token in llm_provider.generate_stream(
                prompt=prompt,
                max_tokens=config.max_tokens,
                temperature=config.temperature,
            ):
                answer_parts.append(token)
                total_tokens += 1
                yield _sse("token", {"token": token})

            conversation_id = chat_request.conversation_id or str(uuid4())
            sources = [_source_payload(chunk) for chunk in chunks]
            answer = clean_assistant_response("".join(answer_parts))

            await _save_messages(
                conversation_id=conversation_id,
                query=chat_request.query,
                answer=answer,
                sources=sources,
            )

            yield _sse("sources", {"sources": sources})
            yield _sse(
                "done",
                {
                    "conversation_id": conversation_id,
                    "total_tokens": total_tokens,
                },
            )
        except Exception as error:
            yield _sse("error", {"message": str(error)})

    return EventSourceResponse(event_generator())


def _sse(event: str, data: dict) -> dict:
    return {"event": event, "data": json.dumps(data)}


def _source_payload(chunk: RetrievedChunk) -> dict:
    return {
        "chunk_id": chunk.chunk_id,
        "filename": chunk.metadata.get("filename", ""),
        "page_number": chunk.metadata.get("page_number", -1),
        "text": chunk.text,
        "score": chunk.score,
    }


async def _save_messages(
    conversation_id: str,
    query: str,
    answer: str,
    sources: list[dict],
) -> None:
    async with AsyncSessionLocal() as db:
        await db.execute(
            text(
                """
                INSERT INTO conversations (id, title, updated_at)
                VALUES (:id, :title, CURRENT_TIMESTAMP)
                ON CONFLICT(id) DO UPDATE SET updated_at = CURRENT_TIMESTAMP
                """
            ),
            {"id": conversation_id, "title": query[:80]},
        )
        await db.execute(
            text(
                """
                INSERT INTO messages (
                    id,
                    conversation_id,
                    role,
                    content,
                    sources_json
                )
                VALUES (
                    :id,
                    :conversation_id,
                    'user',
                    :content,
                    NULL
                )
                """
            ),
            {
                "id": str(uuid4()),
                "conversation_id": conversation_id,
                "content": query,
            },
        )
        await db.execute(
            text(
                """
                INSERT INTO messages (
                    id,
                    conversation_id,
                    role,
                    content,
                    sources_json
                )
                VALUES (
                    :id,
                    :conversation_id,
                    'assistant',
                    :content,
                    :sources_json
                )
                """
            ),
            {
                "id": str(uuid4()),
                "conversation_id": conversation_id,
                "content": answer,
                "sources_json": json.dumps(sources),
            },
        )
        await db.commit()

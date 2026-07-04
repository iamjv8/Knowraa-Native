import mimetypes
import shutil
from pathlib import Path
from uuid import uuid4

from fastapi import APIRouter, BackgroundTasks, Depends, File, HTTPException, Request, Response, UploadFile
from pydantic import BaseModel
from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from config import config
from database import AsyncSessionLocal, get_session
from services.ingestion import ingest_document

router = APIRouter(prefix="/documents", tags=["documents"])


class UploadResponse(BaseModel):
    doc_id: str
    filename: str
    status: str


class DocumentStatusResponse(BaseModel):
    status: str
    progress: int | None
    chunk_count: int | None


@router.post("/upload", response_model=UploadResponse)
async def upload_document(
    request: Request,
    background_tasks: BackgroundTasks,
    file: UploadFile = File(...),
    db: AsyncSession = Depends(get_session),
) -> UploadResponse:
    doc_id = str(uuid4())
    filename = file.filename or "document"
    extension = Path(filename).suffix.lower()
    document_dir = config.documents_dir / doc_id
    document_dir.mkdir(parents=True, exist_ok=True)
    file_path = document_dir / f"original{extension}"

    content = await file.read()
    file_path.write_bytes(content)

    await db.execute(
        text(
            """
            INSERT INTO documents (
                id,
                filename,
                file_path,
                file_size,
                mime_type,
                status,
                chunk_count
            )
            VALUES (
                :id,
                :filename,
                :file_path,
                :file_size,
                :mime_type,
                'pending',
                0
            )
            """
        ),
        {
            "id": doc_id,
            "filename": filename,
            "file_path": str(file_path),
            "file_size": len(content),
            "mime_type": file.content_type
            or mimetypes.guess_type(filename)[0]
            or "application/octet-stream",
        },
    )
    await db.commit()

    background_tasks.add_task(
        _run_ingestion,
        doc_id,
        file_path,
        filename,
        request.app.state.collection,
        request.app.state.embedding_engine,
    )

    return UploadResponse(doc_id=doc_id, filename=filename, status="pending")


@router.get("")
async def list_documents(db: AsyncSession = Depends(get_session)) -> list[dict]:
    result = await db.execute(
        text(
            """
            SELECT
                id,
                filename,
                status,
                chunk_count,
                file_size,
                created_at
            FROM documents
            ORDER BY created_at DESC
            """
        )
    )

    return [dict(row) for row in result.mappings().all()]


@router.get("/{doc_id}/status", response_model=DocumentStatusResponse)
async def document_status(
    doc_id: str,
    db: AsyncSession = Depends(get_session),
) -> DocumentStatusResponse:
    result = await db.execute(
        text(
            """
            SELECT status, chunk_count
            FROM documents
            WHERE id = :id
            """
        ),
        {"id": doc_id},
    )
    document = result.mappings().first()
    if document is None:
        raise HTTPException(status_code=404, detail="Document not found")

    status = document["status"]
    progress = 100 if status in {"indexed", "error"} else None

    return DocumentStatusResponse(
        status=status,
        progress=progress,
        chunk_count=document["chunk_count"],
    )


@router.delete("/{doc_id}", status_code=204)
async def delete_document(
    doc_id: str,
    request: Request,
    db: AsyncSession = Depends(get_session),
) -> Response:
    document = await _get_document(db, doc_id)
    request.app.state.collection.delete(where={"doc_id": doc_id})

    document_dir = Path(document["file_path"]).parent
    shutil.rmtree(document_dir, ignore_errors=True)

    await db.execute(text("DELETE FROM documents WHERE id = :id"), {"id": doc_id})
    await db.commit()

    return Response(status_code=204)


@router.post("/{doc_id}/reindex", status_code=204)
async def reindex_document(
    doc_id: str,
    request: Request,
    background_tasks: BackgroundTasks,
    db: AsyncSession = Depends(get_session),
) -> Response:
    document = await _get_document(db, doc_id)
    request.app.state.collection.delete(where={"doc_id": doc_id})

    await db.execute(
        text(
            """
            UPDATE documents
            SET status = 'pending',
                error_msg = NULL,
                chunk_count = 0,
                indexed_at = NULL
            WHERE id = :id
            """
        ),
        {"id": doc_id},
    )
    await db.commit()

    background_tasks.add_task(
        _run_ingestion,
        doc_id,
        Path(document["file_path"]),
        document["filename"],
        request.app.state.collection,
        request.app.state.embedding_engine,
    )

    return Response(status_code=204)


async def _get_document(db: AsyncSession, doc_id: str):
    result = await db.execute(
        text(
            """
            SELECT id, filename, file_path
            FROM documents
            WHERE id = :id
            """
        ),
        {"id": doc_id},
    )
    document = result.mappings().first()
    if document is None:
        raise HTTPException(status_code=404, detail="Document not found")

    return document


async def _run_ingestion(
    doc_id: str,
    file_path: Path,
    filename: str,
    collection,
    embedding_engine,
) -> None:
    async with AsyncSessionLocal() as db:
        await ingest_document(
            doc_id=doc_id,
            file_path=file_path,
            filename=filename,
            db=db,
            collection=collection,
            embedding_engine=embedding_engine,
        )

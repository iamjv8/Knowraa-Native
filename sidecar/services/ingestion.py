from pathlib import Path

from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from config import config
from parsers.docx_parser import parse_docx
from parsers.pdf_parser import parse_pdf
from parsers.text_parser import parse_text


SPLIT_PRIORITIES = ["\n\n", "\n", ". ", " ", ""]


def chunk_text(
    text: str,
    chunk_size: int = config.chunk_size,
    overlap: int = config.chunk_overlap,
) -> list[dict]:
    clean_text = text.strip()
    if not clean_text:
        return []

    pieces = _split_recursive(clean_text, chunk_size, SPLIT_PRIORITIES)
    chunks: list[dict] = []
    search_start = 0

    for index, piece in enumerate(pieces):
        if not piece.strip():
            continue

        char_start = clean_text.find(piece, search_start)
        if char_start == -1:
            char_start = search_start

        char_end = char_start + len(piece)
        chunks.append(
            {
                "text": piece,
                "chunk_index": index,
                "char_start": char_start,
                "char_end": char_end,
            }
        )
        search_start = max(char_end - overlap, char_start)

    return chunks


async def ingest_document(
    doc_id: str,
    file_path: Path,
    filename: str,
    db: AsyncSession,
    collection,
    embedding_engine,
) -> None:
    try:
        await db.execute(
            text("UPDATE documents SET status = 'indexing', error_msg = NULL WHERE id = :id"),
            {"id": doc_id},
        )
        await db.commit()

        pages = _parse_file(file_path)
        chunks: list[dict] = []

        for page in pages:
            page_chunks = chunk_text(page["text"])
            for page_chunk in page_chunks:
                page_chunk["chunk_index"] = len(chunks)
                page_chunk["page_number"] = page["page_number"]
                chunks.append(page_chunk)

        if chunks:
            if not embedding_engine.loaded:
                await embedding_engine.load()

            for start in range(0, len(chunks), 32):
                batch = chunks[start : start + 32]
                texts = [chunk["text"] for chunk in batch]
                embeddings = embedding_engine.embed(texts)
                ids = [f"{doc_id}_chunk_{chunk['chunk_index']}" for chunk in batch]
                metadatas = [
                    {
                        "doc_id": doc_id,
                        "filename": filename,
                        "chunk_index": chunk["chunk_index"],
                        "page_number": chunk["page_number"],
                        "char_start": chunk["char_start"],
                        "char_end": chunk["char_end"],
                    }
                    for chunk in batch
                ]

                collection.upsert(
                    ids=ids,
                    documents=texts,
                    embeddings=embeddings,
                    metadatas=metadatas,
                )

        await db.execute(
            text(
                """
                UPDATE documents
                SET status = 'indexed',
                    chunk_count = :chunk_count,
                    indexed_at = CURRENT_TIMESTAMP,
                    error_msg = NULL
                WHERE id = :id
                """
            ),
            {"id": doc_id, "chunk_count": len(chunks)},
        )
        await db.commit()
    except Exception as error:
        await db.execute(
            text(
                """
                UPDATE documents
                SET status = 'error',
                    error_msg = :error_msg
                WHERE id = :id
                """
            ),
            {"id": doc_id, "error_msg": str(error)},
        )
        await db.commit()


def _parse_file(file_path: Path) -> list[dict]:
    extension = file_path.suffix.lower()

    if extension == ".pdf":
        return parse_pdf(file_path)
    if extension == ".docx":
        return parse_docx(file_path)
    if extension in {".txt", ".md"}:
        return parse_text(file_path)

    raise ValueError(f"Unsupported document type: {extension}")


def _split_recursive(text: str, chunk_size: int, separators: list[str]) -> list[str]:
    if len(text) <= chunk_size:
        return [text]

    separator = separators[0]
    remaining_separators = separators[1:]

    if separator == "":
        return _split_by_length(text, chunk_size)

    pieces = text.split(separator)
    chunks: list[str] = []
    current = ""

    for piece in pieces:
        candidate = piece if not current else f"{current}{separator}{piece}"

        if len(candidate) <= chunk_size:
            current = candidate
            continue

        if current:
            chunks.extend(_with_overlap(current, chunk_size, separators))
            current = piece
        else:
            chunks.extend(_split_recursive(piece, chunk_size, remaining_separators))
            current = ""

    if current:
        chunks.extend(_with_overlap(current, chunk_size, separators))

    return chunks


def _with_overlap(text: str, chunk_size: int, separators: list[str]) -> list[str]:
    chunks = _split_recursive(text, chunk_size, separators[1:] if len(text) > chunk_size else separators)
    if len(chunks) <= 1:
        return chunks

    overlapped: list[str] = []
    for index, chunk in enumerate(chunks):
        if index == 0:
            overlapped.append(chunk)
            continue

        previous = overlapped[-1]
        prefix = previous[-config.chunk_overlap :]
        overlapped.append(f"{prefix}{chunk}")

    return overlapped


def _split_by_length(text: str, chunk_size: int) -> list[str]:
    chunks: list[str] = []
    start = 0

    while start < len(text):
        end = min(start + chunk_size, len(text))
        chunks.append(text[start:end])
        if end == len(text):
            break
        start = max(end - config.chunk_overlap, start + 1)

    return chunks

from fastapi import APIRouter, Depends, Request, Response
from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from database import get_session


router = APIRouter(prefix="/settings", tags=["settings"])


@router.post("/reset-index", status_code=204)
async def reset_index(
    request: Request,
    db: AsyncSession = Depends(get_session),
) -> Response:
    collection = request.app.state.collection
    existing = collection.get()
    ids = existing.get("ids", [])

    if ids:
        collection.delete(ids=ids)

    await db.execute(
        text(
            """
            UPDATE documents
            SET
                status = 'pending',
                chunk_count = 0,
                indexed_at = NULL,
                error_msg = NULL
            """
        )
    )
    await db.commit()

    return Response(status_code=204)

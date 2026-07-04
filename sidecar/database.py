from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine

from config import config


DATABASE_URL = f"sqlite+aiosqlite:///{config.db_path}"

engine = create_async_engine(DATABASE_URL, future=True)
AsyncSessionLocal = async_sessionmaker(
    bind=engine,
    class_=AsyncSession,
    expire_on_commit=False,
)


async def init_db() -> None:
    async with engine.begin() as connection:
        await connection.execute(
            text(
                """
                CREATE TABLE IF NOT EXISTS documents (
                    id          TEXT PRIMARY KEY,
                    filename    TEXT NOT NULL,
                    file_path   TEXT NOT NULL,
                    file_size   INTEGER NOT NULL,
                    mime_type   TEXT NOT NULL,
                    status      TEXT NOT NULL DEFAULT 'pending',
                    error_msg   TEXT,
                    chunk_count INTEGER DEFAULT 0,
                    created_at  DATETIME DEFAULT CURRENT_TIMESTAMP,
                    indexed_at  DATETIME
                )
                """
            )
        )
        await connection.execute(
            text(
                """
                CREATE TABLE IF NOT EXISTS conversations (
                    id          TEXT PRIMARY KEY,
                    title       TEXT,
                    created_at  DATETIME DEFAULT CURRENT_TIMESTAMP,
                    updated_at  DATETIME DEFAULT CURRENT_TIMESTAMP
                )
                """
            )
        )
        await connection.execute(
            text(
                """
                CREATE TABLE IF NOT EXISTS messages (
                    id              TEXT PRIMARY KEY,
                    conversation_id TEXT REFERENCES conversations(id) ON DELETE CASCADE,
                    role            TEXT NOT NULL,
                    content         TEXT NOT NULL,
                    sources_json    TEXT,
                    created_at      DATETIME DEFAULT CURRENT_TIMESTAMP
                )
                """
            )
        )
        await connection.execute(
            text(
                """
                CREATE TABLE IF NOT EXISTS settings (
                    id              INTEGER PRIMARY KEY DEFAULT 1,
                    active_model    TEXT DEFAULT 'mlx-community/Qwen2.5-7B-Instruct-4bit',
                    chunk_size      INTEGER DEFAULT 512,
                    chunk_overlap   INTEGER DEFAULT 80,
                    top_k           INTEGER DEFAULT 6,
                    max_tokens      INTEGER DEFAULT 1024,
                    temperature     REAL DEFAULT 0.0
                )
                """
            )
        )
        await connection.execute(
            text(
                """
                INSERT INTO settings (
                    id,
                    active_model,
                    chunk_size,
                    chunk_overlap,
                    top_k,
                    max_tokens,
                    temperature
                )
                SELECT
                    1,
                    :active_model,
                    :chunk_size,
                    :chunk_overlap,
                    :top_k,
                    :max_tokens,
                    :temperature
                WHERE NOT EXISTS (SELECT 1 FROM settings WHERE id = 1)
                """
            ),
            {
                "active_model": config.default_model,
                "chunk_size": config.chunk_size,
                "chunk_overlap": config.chunk_overlap,
                "top_k": config.top_k,
                "max_tokens": config.max_tokens,
                "temperature": config.temperature,
            },
        )


async def get_session():
    async with AsyncSessionLocal() as session:
        yield session

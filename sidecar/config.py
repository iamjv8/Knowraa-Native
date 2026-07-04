import platform
from pathlib import Path

from pydantic_settings import BaseSettings


class AppConfig(BaseSettings):
    app_data_dir: Path = Path.home() / ".knowraa"
    documents_dir: Path = Path.home() / ".knowraa" / "documents"
    chroma_dir: Path = Path.home() / ".knowraa" / "chroma_db"
    models_dir: Path = Path.home() / ".knowraa" / "models"
    db_path: Path = Path.home() / ".knowraa" / "metadata.db"

    sidecar_port: int = 42001

    # Tuned for general document Q&A (PDF, Word, text, markdown) without user configuration.
    chunk_size: int = 512          # ~1 paragraph; works across most document types
    chunk_overlap: int = 80        # 15% overlap so answers aren't split across chunk edges
    candidate_k: int = 40          # wide vector recall; reranker picks the best matches
    top_k: int = 6                 # enough multi-doc context without adding noise
    max_tokens: int = 1024         # room for clear, complete answers
    temperature: float = 0.0       # stick to retrieved sources; no creative drift

    embedding_model: str = "nomic-ai/nomic-embed-text-v1.5"
    embedding_model_size_gb: float = 0.3
    reranker_model: str = "BAAI/bge-reranker-v2-m3"
    reranker_model_size_gb: float = 1.1
    default_model: str = "mlx-community/Qwen2.5-7B-Instruct-4bit"

    @property
    def is_apple_silicon(self) -> bool:
        return platform.processor() == "arm" and platform.system() == "Darwin"

    def model_path(self, repo_id: str) -> Path:
        return self.models_dir / repo_id

    def ensure_dirs(self) -> None:
        for directory in [
            self.app_data_dir,
            self.documents_dir,
            self.chroma_dir,
            self.models_dir,
        ]:
            directory.mkdir(parents=True, exist_ok=True)


config = AppConfig()

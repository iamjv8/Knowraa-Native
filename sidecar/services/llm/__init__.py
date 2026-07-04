from config import config
from services.llm.base import LLMProvider
from services.llm.llamacpp_provider import LlamaCppProvider
from services.llm.mlx_provider import MLXProvider


_provider: LLMProvider | None = None


def get_llm_provider() -> LLMProvider:
    global _provider

    if _provider is None:
        _provider = MLXProvider() if config.is_apple_silicon else LlamaCppProvider()

    return _provider


__all__ = ["LLMProvider", "get_llm_provider"]

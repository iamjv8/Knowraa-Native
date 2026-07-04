from abc import ABC, abstractmethod
from collections.abc import AsyncGenerator


class LLMProvider(ABC):
    @abstractmethod
    async def load_model(self, model_path: str) -> None:
        pass

    @abstractmethod
    async def unload_model(self) -> None:
        pass

    @abstractmethod
    async def generate_stream(
        self,
        prompt: str,
        max_tokens: int,
        temperature: float,
    ) -> AsyncGenerator[str, None]:
        if False:
            yield ""

    @abstractmethod
    def is_loaded(self) -> bool:
        pass

    @abstractmethod
    def get_model_name(self) -> str:
        pass

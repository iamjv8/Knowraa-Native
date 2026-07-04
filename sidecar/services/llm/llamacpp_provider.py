import asyncio
from collections.abc import AsyncGenerator

from services.llm.base import LLMProvider
from services.llm.streaming import StopSequenceFilter


class LlamaCppProvider(LLMProvider):
    def __init__(self) -> None:
        self._llm = None
        self._model_name = ""

    async def load_model(self, model_path: str) -> None:
        if self.is_loaded() and self._model_name == model_path:
            return

        from llama_cpp import Llama

        loop = asyncio.get_running_loop()
        self._llm = await loop.run_in_executor(
            None,
            lambda: Llama(model_path=model_path, n_ctx=4096, n_gpu_layers=-1),
        )
        self._model_name = model_path

    async def unload_model(self) -> None:
        self._llm = None
        self._model_name = ""
        import gc

        gc.collect()

    async def generate_stream(
        self,
        prompt: str,
        max_tokens: int = 1024,
        temperature: float = 0.1,
    ) -> AsyncGenerator[str, None]:
        if not self.is_loaded():
            raise RuntimeError("llama.cpp model is not loaded")

        loop = asyncio.get_running_loop()
        queue: asyncio.Queue[str | None] = asyncio.Queue()

        def run_generation() -> None:
            stop_filter = StopSequenceFilter()
            try:
                for chunk in self._llm(
                    prompt,
                    max_tokens=max_tokens,
                    temperature=min(temperature, 0.3),
                    stream=True,
                ):
                    text = chunk["choices"][0]["text"]
                    emitted_text, should_stop = stop_filter.feed(text)

                    if emitted_text:
                        loop.call_soon_threadsafe(queue.put_nowait, emitted_text)

                    if should_stop:
                        break

                remaining_text = stop_filter.flush()
                if remaining_text:
                    loop.call_soon_threadsafe(queue.put_nowait, remaining_text)
            finally:
                loop.call_soon_threadsafe(queue.put_nowait, None)

        loop.run_in_executor(None, run_generation)

        while True:
            token = await queue.get()
            if token is None:
                break
            yield token

    def is_loaded(self) -> bool:
        return self._llm is not None

    def get_model_name(self) -> str:
        return self._model_name

import asyncio
import json
from collections.abc import AsyncGenerator
from pathlib import Path

from services.llm.base import LLMProvider
from services.llm.response_cleaner import ThinkingStreamFilter
from services.llm.streaming import StopSequenceFilter


def _load_mlx_model(model_path: str):
    """Load an MLX model, relaxing strict weight checks for Gemma 4 checkpoints."""
    from mlx_lm.utils import load_model, load_tokenizer

    path = Path(model_path)
    with open(path / "config.json", encoding="utf-8") as config_file:
        config = json.load(config_file)

    # Gemma 4 MLX checkpoints may include KV weights for shared layers that the
    # model architecture omits; ignore those extras until mlx-lm filters them.
    strict = config.get("model_type") != "gemma4"
    model, _ = load_model(path, strict=strict)
    tokenizer = load_tokenizer(
        path,
        eos_token_ids=config.get("eos_token_id", None),
    )
    return model, tokenizer


def _release_mlx_memory() -> None:
    import gc

    gc.collect()
    try:
        import mlx.core as mx

        if hasattr(mx, "metal") and hasattr(mx.metal, "clear_cache"):
            mx.metal.clear_cache()
    except Exception:
        pass


class MLXProvider(LLMProvider):
    def __init__(self) -> None:
        self._model = None
        self._tokenizer = None
        self._model_name = ""

    async def load_model(self, model_path: str) -> None:
        if self.is_loaded() and self._model_name == model_path:
            return

        loop = asyncio.get_running_loop()
        self._model, self._tokenizer = await loop.run_in_executor(
            None,
            _load_mlx_model,
            model_path,
        )
        self._model_name = model_path

    async def unload_model(self) -> None:
        self._model = None
        self._tokenizer = None
        self._model_name = ""
        _release_mlx_memory()

    async def generate_stream(
        self,
        prompt: str,
        max_tokens: int = 1024,
        temperature: float = 0.1,
    ) -> AsyncGenerator[str, None]:
        if not self.is_loaded():
            raise RuntimeError("MLX model is not loaded")

        from mlx_lm import stream_generate
        from mlx_lm.sample_utils import make_sampler

        loop = asyncio.get_running_loop()
        queue: asyncio.Queue[str | None] = asyncio.Queue()
        generation_prompt = self._format_prompt(prompt)
        sampler = make_sampler(temp=min(temperature, 0.3))

        def run_generation() -> None:
            stop_filter = StopSequenceFilter()
            thinking_filter = ThinkingStreamFilter()
            try:
                for token in stream_generate(
                    self._model,
                    self._tokenizer,
                    generation_prompt,
                    max_tokens=max_tokens,
                    sampler=sampler,
                ):
                    text = getattr(token, "text", token)
                    visible_text, should_stop = stop_filter.feed(str(text))
                    if not visible_text:
                        if should_stop:
                            break
                        continue

                    cleaned_text = thinking_filter.feed(visible_text)
                    if cleaned_text:
                        loop.call_soon_threadsafe(queue.put_nowait, cleaned_text)

                    if should_stop:
                        break

                remaining_text = thinking_filter.flush()
                remaining_text += stop_filter.flush()
                if remaining_text:
                    loop.call_soon_threadsafe(queue.put_nowait, remaining_text)
            except Exception as error:
                loop.call_soon_threadsafe(
                    queue.put_nowait,
                    f"__GENERATION_ERROR__:{error}",
                )
            finally:
                loop.call_soon_threadsafe(queue.put_nowait, None)

        loop.run_in_executor(None, run_generation)

        while True:
            token = await queue.get()
            if token is None:
                break
            if token.startswith("__GENERATION_ERROR__:"):
                raise RuntimeError(token.removeprefix("__GENERATION_ERROR__:"))
            yield token

    def is_loaded(self) -> bool:
        return self._model is not None and self._tokenizer is not None

    def get_model_name(self) -> str:
        return self._model_name

    def _format_prompt(self, prompt: str) -> str:
        if not hasattr(self._tokenizer, "apply_chat_template"):
            return prompt

        messages = [{"role": "user", "content": prompt}]
        try:
            return self._tokenizer.apply_chat_template(
                messages,
                tokenize=False,
                add_generation_prompt=True,
                enable_thinking=False,
            )
        except TypeError:
            return self._tokenizer.apply_chat_template(
                messages,
                tokenize=False,
                add_generation_prompt=True,
            )
        except Exception:
            return prompt

STOP_SEQUENCES = [
    "<|endoftext|>",
    "<|im_end|>",
    "</s>",
    "\nHuman:",
    "\nAssistant:",
    "\nUser:",
    "\nQUESTION:",
    "\nANSWER",
    "I don't find enough information in your documents to answer that. However",
]

_MAX_STOP_SEQUENCE_LENGTH = max(len(sequence) for sequence in STOP_SEQUENCES)


class StopSequenceFilter:
    def __init__(self) -> None:
        self._buffer = ""
        self._stopped = False

    def feed(self, text: str) -> tuple[str, bool]:
        if self._stopped:
            return "", True

        self._buffer += text
        clean_text, should_stop = split_on_stop_sequence(self._buffer)
        if should_stop:
            self._stopped = True
            self._buffer = ""
            return clean_text, True

        safe_length = max(0, len(self._buffer) - _MAX_STOP_SEQUENCE_LENGTH + 1)
        safe_text = self._buffer[:safe_length]
        self._buffer = self._buffer[safe_length:]
        return safe_text, False

    def flush(self) -> str:
        if self._stopped:
            return ""

        safe_text = self._buffer
        self._buffer = ""
        return safe_text


def split_on_stop_sequence(text: str) -> tuple[str, bool]:
    stop_positions = [text.find(sequence) for sequence in STOP_SEQUENCES if sequence in text]
    if not stop_positions:
        return text, False

    return text[: min(stop_positions)], True

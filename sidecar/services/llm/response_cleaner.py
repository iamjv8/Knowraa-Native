import re

_THINK_TAG = "redacted_thinking"
_THINKING_OPEN = "<" + _THINK_TAG + ">"
_THINKING_CLOSE = "</" + _THINK_TAG + ">"

THINKING_BLOCK_PATTERN = re.compile(
    re.escape(_THINKING_OPEN) + r".*?" + re.escape(_THINKING_CLOSE),
    re.DOTALL | re.IGNORECASE,
)

ANSWER_START_MARKERS = (
    "**Answer:**",
    "**Details:**",
    "FINAL ANSWER:",
    "Answer:",
)

THINKING_SECTION_MARKERS = (
    "Thinking Process",
    "Analyze the Request",
    "Analyze the Context",
    "Final Review against Constraints",
    "Strict Rules:",
    "Suggested format:",
    "Suggested Format:",
    "Role: Knowraa",
)

PROMPT_ECHO_MARKERS = (
    "\nCONTEXT:",
    "\nQUESTION:",
    "\nFINAL ANSWER:",
)

THINKING_END_TAGS = (
    _THINKING_CLOSE,
    "</" + "think" + ">",
)


def clean_assistant_response(text: str) -> str:
    if not text:
        return ""

    cleaned = THINKING_BLOCK_PATTERN.sub("", text).strip()

    for marker in ANSWER_START_MARKERS:
        lowered = cleaned.casefold()
        marker_folded = marker.casefold()
        if marker_folded in lowered:
            start = lowered.index(marker_folded)
            cleaned = cleaned[start + len(marker) :].lstrip()
            break

    for echo in PROMPT_ECHO_MARKERS:
        if echo in cleaned:
            cleaned = cleaned[: cleaned.index(echo)]

    cleaned = _drop_leading_thinking_sections(cleaned)
    return cleaned.strip()


def _drop_leading_thinking_sections(text: str) -> str:
    lines = text.splitlines()
    output: list[str] = []
    skipping = True

    for line in lines:
        stripped = line.strip()
        if skipping:
            if not stripped:
                continue

            if any(marker.casefold() in stripped.casefold() for marker in THINKING_SECTION_MARKERS):
                continue

            if stripped.startswith(("1.", "2.", "3.", "4.", "5.")) and (
                "Analyze" in stripped or "Review" in stripped or "Thinking" in stripped
            ):
                continue

            skipping = False

        output.append(line)

    return "\n".join(output).strip()


class ThinkingStreamFilter:
    """Suppress model reasoning/thinking tokens until the final answer begins."""

    def __init__(self) -> None:
        self._buffer = ""
        self._revealing = False

    def feed(self, text: str) -> str:
        if self._revealing:
            return text

        self._buffer += text

        if _contains_closed_thinking_block(self._buffer):
            self._buffer = _strip_thinking_blocks(self._buffer)
            self._revealing = True
            output = clean_assistant_response(self._buffer)
            self._buffer = ""
            return output

        for marker in ANSWER_START_MARKERS:
            if marker.casefold() in self._buffer.casefold():
                start = self._buffer.casefold().index(marker.casefold())
                self._revealing = True
                output = clean_assistant_response(self._buffer[start + len(marker) :])
                self._buffer = ""
                return output

        return ""

    def flush(self) -> str:
        if not self._buffer:
            return ""

        output = clean_assistant_response(self._buffer)
        self._buffer = ""
        self._revealing = True
        return output


def _contains_closed_thinking_block(text: str) -> bool:
    lowered = text.casefold()
    return any(tag.casefold() in lowered for tag in THINKING_END_TAGS)


def _strip_thinking_blocks(text: str) -> str:
    return THINKING_BLOCK_PATTERN.sub("", text).strip()

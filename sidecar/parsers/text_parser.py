from pathlib import Path


def parse_text(file_path: Path) -> list[dict]:
    return [{"text": file_path.read_text(encoding="utf-8"), "page_number": -1}]

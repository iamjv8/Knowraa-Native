from pathlib import Path

from docx import Document


def parse_docx(file_path: Path) -> list[dict]:
    document = Document(file_path)
    parts: list[str] = []

    for paragraph in document.paragraphs:
        text = paragraph.text.strip()
        if text:
            parts.append(text)

    for table in document.tables:
        for row in table.rows:
            for cell in row.cells:
                text = cell.text.strip()
                if text:
                    parts.append(text)

    return [{"text": "\n".join(parts), "page_number": -1}]

from pathlib import Path

from PyPDF2 import PdfReader


def parse_pdf(file_path: Path) -> list[dict]:
    reader = PdfReader(file_path)
    pages: list[dict] = []

    for index, page in enumerate(reader.pages, start=1):
        pages.append(
            {
                "text": page.extract_text() or "",
                "page_number": index,
            }
        )

    return pages

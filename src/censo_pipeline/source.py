from __future__ import annotations

import logging
from pathlib import Path
from typing import Optional

import requests

logger = logging.getLogger(__name__)


def ensure_source_zip(source_zip_path: Optional[Path], source_url: Optional[str]) -> Path:
    """Return a local ZIP path, downloading it when only a URL is provided."""
    if source_zip_path and source_zip_path.exists():
        return source_zip_path

    if source_zip_path and not source_zip_path.exists() and not source_url:
        raise FileNotFoundError(f"ZIP não encontrado: {source_zip_path}")

    if not source_url:
        raise ValueError("SOURCE_URL não foi definido para download do arquivo.")

    target = source_zip_path or Path("data/raw/microdados_censo_escolar.zip")
    target.parent.mkdir(parents=True, exist_ok=True)

    logger.info("Baixando arquivo fonte para %s", target)
    with requests.get(source_url, stream=True, timeout=60) as response:
        response.raise_for_status()
        with target.open("wb") as f:
            for chunk in response.iter_content(chunk_size=1024 * 1024):
                if chunk:
                    f.write(chunk)
    return target

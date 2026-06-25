from __future__ import annotations

import os
from dataclasses import dataclass
from pathlib import Path
from typing import Optional

from dotenv import load_dotenv


@dataclass(frozen=True)
class PipelineConfig:
    """Runtime configuration loaded from environment variables."""

    database_url: str
    source_zip_path: Optional[Path]
    source_url: Optional[str]
    chunk_size: int = 20_000
    sql_dir: Path = Path("sql")

    @staticmethod
    def from_env() -> "PipelineConfig":
        load_dotenv()

        database_url = os.getenv("DATABASE_URL", "").strip()
        if not database_url:
            raise ValueError(
                "DATABASE_URL não foi definido. Configure no .env usando o formato "
                "postgresql://USER:PASSWORD@HOST:5432/DBNAME?sslmode=require"
            )

        raw_zip = os.getenv("SOURCE_ZIP_PATH", "").strip()
        source_zip_path = Path(raw_zip) if raw_zip else None

        source_url = os.getenv("SOURCE_URL", "").strip() or None
        if not source_zip_path and not source_url:
            raise ValueError(
                "Defina SOURCE_ZIP_PATH para um ZIP local ou SOURCE_URL para download."
            )

        chunk_size = int(os.getenv("CHUNK_SIZE", "20000"))
        return PipelineConfig(
            database_url=database_url,
            source_zip_path=source_zip_path,
            source_url=source_url,
            chunk_size=chunk_size,
        )

from __future__ import annotations

import argparse
import logging
from pathlib import Path

from censo_pipeline.config import PipelineConfig
from censo_pipeline.db import connect, execute_sql_dir
from censo_pipeline.ingest import ingest_bronze
from censo_pipeline.source import ensure_source_zip

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s | %(levelname)s | %(name)s | %(message)s",
)
logger = logging.getLogger(__name__)


def run_pipeline(skip_ingest: bool = False, skip_transform: bool = False) -> None:
    config = PipelineConfig.from_env()
    zip_path = ensure_source_zip(config.source_zip_path, config.source_url)
    sql_dir = Path(config.sql_dir)

    logger.info("Conectando ao banco")
    with connect(config.database_url) as conn:
        if not skip_ingest:
            logger.info("Iniciando ingestão bronze a partir de %s", zip_path)
            results = ingest_bronze(conn, zip_path, config.chunk_size)
            logger.info("Ingestão finalizada: %s", results)

        if not skip_transform:
            logger.info("Executando transformações SQL")
            execute_sql_dir(conn, sql_dir)
            logger.info("Transformações finalizadas")


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Pipeline one-shot do Censo Escolar 2025")
    parser.add_argument("--skip-ingest", action="store_true", help="Não recarrega bronze; roda só SQL")
    parser.add_argument("--skip-transform", action="store_true", help="Carrega bronze, mas não roda SQL")
    return parser.parse_args()


def main() -> None:
    args = parse_args()
    run_pipeline(skip_ingest=args.skip_ingest, skip_transform=args.skip_transform)


if __name__ == "__main__":
    main()

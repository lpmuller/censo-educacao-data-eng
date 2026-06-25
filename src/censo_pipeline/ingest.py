from __future__ import annotations

import csv
import hashlib
import io
import logging
import uuid
import zipfile
from dataclasses import dataclass
from pathlib import Path
from typing import Dict, Iterable, List

import pandas as pd
from psycopg2.extensions import connection as PGConnection

from censo_pipeline.utils import deduplicate_identifiers, quote_ident

logger = logging.getLogger(__name__)


@dataclass(frozen=True)
class BronzeTableSpec:
    logical_name: str
    bronze_table: str
    file_token: str


BRONZE_TABLES: tuple[BronzeTableSpec, ...] = (
    BronzeTableSpec(
        logical_name="escolas",
        bronze_table="escolas_raw",
        file_token="tabela_escola_2025.csv",
    ),
    BronzeTableSpec(
        logical_name="turmas",
        bronze_table="turmas_raw",
        file_token="tabela_turma_2025.csv",
    ),
)

METADATA_COLUMNS = [
    "_ingestion_id",
    "_source_file",
    "_source_md5",
    "_loaded_at",
    "_row_number",
]


def _find_zip_member(zip_file: zipfile.ZipFile, file_token: str) -> str:
    matches = [
        name
        for name in zip_file.namelist()
        if name.lower().endswith(file_token.lower())
    ]
    if not matches:
        raise FileNotFoundError(f"Arquivo {file_token} não encontrado dentro do ZIP.")
    if len(matches) > 1:
        logger.warning("Mais de um arquivo encontrado para %s. Usando %s", file_token, matches[0])
    return matches[0]


def _md5_zip_member(zip_file: zipfile.ZipFile, member_name: str) -> str:
    digest = hashlib.md5()  # noqa: S324 - used as checksum, not for security.
    with zip_file.open(member_name) as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def _read_header(zip_file: zipfile.ZipFile, member_name: str) -> List[str]:
    with zip_file.open(member_name) as f:
        first_line = f.readline().decode("latin1").strip("\r\n")
    return first_line.split(";")


def _create_bronze_table(conn: PGConnection, table_name: str, columns: Iterable[str]) -> None:
    data_columns_sql = ",\n        ".join(f"{quote_ident(col)} TEXT" for col in columns)
    sql = f"""
    DROP TABLE IF EXISTS bronze.{quote_ident(table_name)} CASCADE;
    CREATE TABLE bronze.{quote_ident(table_name)} (
        _ingestion_id TEXT NOT NULL,
        _source_file TEXT NOT NULL,
        _source_md5 TEXT NOT NULL,
        _loaded_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
        _row_number BIGINT NOT NULL,
        {data_columns_sql},
        CONSTRAINT {table_name}_source_row_uk UNIQUE (_source_file, _source_md5, _row_number)
    );
    """
    with conn.cursor() as cur:
        cur.execute("CREATE SCHEMA IF NOT EXISTS bronze;")
        cur.execute(sql)
    conn.commit()


def _copy_dataframe(conn: PGConnection, schema: str, table_name: str, df: pd.DataFrame) -> None:
    buffer = io.StringIO()
    df.to_csv(
        buffer,
        index=False,
        header=False,
        sep="\t",
        na_rep="\\N",
        quoting=csv.QUOTE_MINIMAL,
        quotechar='"',
        escapechar='"',
        lineterminator="\n",
    )
    buffer.seek(0)
    columns_sql = ", ".join(quote_ident(col) for col in df.columns)
    sql = f"""
        COPY {quote_ident(schema)}.{quote_ident(table_name)} ({columns_sql})
        FROM STDIN WITH (FORMAT CSV, DELIMITER E'\t', QUOTE '"', ESCAPE '"', NULL '\\N')
    """
    with conn.cursor() as cur:
        cur.copy_expert(sql, buffer)


def ingest_bronze(conn: PGConnection, zip_path: Path, chunk_size: int) -> Dict[str, int]:
    """Load ESCOLAS and TURMAS CSV files into bronze tables."""
    results: dict[str, int] = {}
    ingestion_id = str(uuid.uuid4())

    with zipfile.ZipFile(zip_path) as z:
        for spec in BRONZE_TABLES:
            member_name = _find_zip_member(z, spec.file_token)
            source_md5 = _md5_zip_member(z, member_name)
            raw_header = _read_header(z, member_name)
            normalized_columns = deduplicate_identifiers(raw_header)

            logger.info("Criando bronze.%s com %d colunas", spec.bronze_table, len(normalized_columns))
            _create_bronze_table(conn, spec.bronze_table, normalized_columns)

            total_rows = 0
            row_number_start = 1
            with z.open(member_name) as f:
                reader = pd.read_csv(
                    f,
                    sep=";",
                    encoding="latin1",
                    dtype=str,
                    chunksize=chunk_size,
                    keep_default_na=False,
                    low_memory=False,
                )
                for chunk in reader:
                    chunk.columns = normalized_columns
                    rows = len(chunk)
                    chunk.insert(0, "_row_number", range(row_number_start, row_number_start + rows))
                    chunk.insert(0, "_loaded_at", pd.Timestamp.utcnow().isoformat())
                    chunk.insert(0, "_source_md5", source_md5)
                    chunk.insert(0, "_source_file", member_name)
                    chunk.insert(0, "_ingestion_id", ingestion_id)

                    _copy_dataframe(conn, "bronze", spec.bronze_table, chunk)
                    conn.commit()
                    total_rows += rows
                    row_number_start += rows
                    logger.info("bronze.%s: %d linhas carregadas", spec.bronze_table, total_rows)

            results[spec.logical_name] = total_rows

            with conn.cursor() as cur:
                cur.execute(
                    f"CREATE INDEX IF NOT EXISTS idx_{spec.bronze_table}_entity "
                    f"ON bronze.{quote_ident(spec.bronze_table)} (co_entidade);"
                )
            conn.commit()

    return results

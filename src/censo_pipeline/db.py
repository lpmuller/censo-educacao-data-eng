from __future__ import annotations

import logging
from pathlib import Path
from typing import Iterable

import psycopg2
from psycopg2.extensions import connection as PGConnection

logger = logging.getLogger(__name__)


def connect(database_url: str) -> PGConnection:
    conn = psycopg2.connect(database_url)
    conn.autocommit = False
    return conn


def execute_sql(conn: PGConnection, sql: str) -> None:
    with conn.cursor() as cur:
        cur.execute(sql)
    conn.commit()


def execute_sql_file(conn: PGConnection, path: Path) -> None:
    logger.info("Executando SQL: %s", path)
    execute_sql(conn, path.read_text(encoding="utf-8"))


def execute_sql_dir(conn: PGConnection, sql_dir: Path) -> None:
    sql_files: Iterable[Path] = sorted(sql_dir.glob("*.sql"))
    for path in sql_files:
        execute_sql_file(conn, path)

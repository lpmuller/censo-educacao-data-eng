from __future__ import annotations

from censo_pipeline.config import PipelineConfig
from censo_pipeline.db import connect

CHECK_QUERIES = {
    "bronze_escolas": "SELECT COUNT(*) FROM bronze.escolas_raw",
    "bronze_turmas": "SELECT COUNT(*) FROM bronze.turmas_raw",
    "silver_escolas": "SELECT COUNT(*) FROM silver.escolas",
    "silver_turmas": "SELECT COUNT(*) FROM silver.turmas_por_escola",
    "gold_escolas_uf_dependencia": "SELECT COUNT(*) FROM gold.escolas_por_uf_dependencia",
    "gold_turmas_uf": "SELECT COUNT(*) FROM gold.turmas_por_uf",
}


def main() -> None:
    config = PipelineConfig.from_env()
    with connect(config.database_url) as conn, conn.cursor() as cur:
        for name, query in CHECK_QUERIES.items():
            cur.execute(query)
            print(f"{name}: {cur.fetchone()[0]}")


if __name__ == "__main__":
    main()

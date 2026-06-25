DROP TABLE IF EXISTS silver.data_quality_summary CASCADE;

CREATE TABLE silver.data_quality_summary AS
SELECT 'bronze.escolas_raw' AS table_name, 'total_rows' AS check_name, COUNT(*)::BIGINT AS check_value FROM bronze.escolas_raw
UNION ALL
SELECT 'bronze.turmas_raw', 'total_rows', COUNT(*)::BIGINT FROM bronze.turmas_raw
UNION ALL
SELECT 'bronze.escolas_raw', 'invalid_school_id', COUNT(*)::BIGINT FROM bronze.escolas_raw WHERE NOT (co_entidade ~ '^-?[0-9]+$')
UNION ALL
SELECT 'bronze.turmas_raw', 'invalid_school_id', COUNT(*)::BIGINT FROM bronze.turmas_raw WHERE NOT (co_entidade ~ '^-?[0-9]+$')
UNION ALL
SELECT 'bronze.escolas_raw', 'duplicate_year_school_id', COUNT(*)::BIGINT
FROM (
    SELECT nu_ano_censo, co_entidade
    FROM bronze.escolas_raw
    GROUP BY 1, 2
    HAVING COUNT(*) > 1
) d
UNION ALL
SELECT 'bronze.turmas_raw', 'duplicate_year_school_id', COUNT(*)::BIGINT
FROM (
    SELECT nu_ano_censo, co_entidade
    FROM bronze.turmas_raw
    GROUP BY 1, 2
    HAVING COUNT(*) > 1
) d
UNION ALL
SELECT 'silver.escolas', 'active_schools', COUNT(*)::BIGINT FROM silver.escolas WHERE is_active
UNION ALL
SELECT 'silver.escolas', 'inactive_schools', COUNT(*)::BIGINT FROM silver.escolas WHERE NOT is_active;

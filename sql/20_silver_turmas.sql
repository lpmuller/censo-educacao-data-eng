DROP TABLE IF EXISTS silver.turmas_por_escola CASCADE;

CREATE TABLE silver.turmas_por_escola AS
WITH typed AS (
    SELECT
        CASE WHEN nu_ano_censo ~ '^-?[0-9]+$' THEN nu_ano_censo::INTEGER END AS ano_censo,
        CASE WHEN co_entidade ~ '^-?[0-9]+$' THEN co_entidade::BIGINT END AS escola_id,
        CASE WHEN qt_tur_bas ~ '^-?[0-9]+$' THEN qt_tur_bas::INTEGER ELSE 0 END AS qt_turmas_basica,
        CASE WHEN qt_tur_inf ~ '^-?[0-9]+$' THEN qt_tur_inf::INTEGER ELSE 0 END AS qt_turmas_infantil,
        CASE WHEN qt_tur_fund ~ '^-?[0-9]+$' THEN qt_tur_fund::INTEGER ELSE 0 END AS qt_turmas_fundamental,
        CASE WHEN qt_tur_med ~ '^-?[0-9]+$' THEN qt_tur_med::INTEGER ELSE 0 END AS qt_turmas_medio,
        CASE WHEN qt_tur_prof ~ '^-?[0-9]+$' THEN qt_tur_prof::INTEGER ELSE 0 END AS qt_turmas_profissional,
        CASE WHEN qt_tur_eja ~ '^-?[0-9]+$' THEN qt_tur_eja::INTEGER ELSE 0 END AS qt_turmas_eja,
        CASE WHEN qt_tur_esp ~ '^-?[0-9]+$' THEN qt_tur_esp::INTEGER ELSE 0 END AS qt_turmas_educacao_especial,
        _source_file,
        _source_md5,
        _loaded_at,
        _row_number,
        ROW_NUMBER() OVER (
            PARTITION BY nu_ano_censo, co_entidade
            ORDER BY _loaded_at DESC, _row_number DESC
        ) AS rn
    FROM bronze.turmas_raw
), clean AS (
    SELECT *
    FROM typed
    WHERE ano_censo IS NOT NULL
      AND escola_id IS NOT NULL
      AND rn = 1
)
SELECT
    ano_censo,
    escola_id,
    qt_turmas_basica,
    qt_turmas_infantil,
    qt_turmas_fundamental,
    qt_turmas_medio,
    qt_turmas_profissional,
    qt_turmas_eja,
    qt_turmas_educacao_especial,
    _source_file,
    _source_md5,
    _loaded_at,
    _row_number
FROM clean;

CREATE UNIQUE INDEX idx_silver_turmas_key ON silver.turmas_por_escola (ano_censo, escola_id);

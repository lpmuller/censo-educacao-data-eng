DROP TABLE IF EXISTS silver.escolas CASCADE;

CREATE TABLE silver.escolas AS
WITH typed AS (
    SELECT
        CASE WHEN nu_ano_censo ~ '^-?[0-9]+$' THEN nu_ano_censo::INTEGER END AS ano_censo,
        CASE WHEN co_entidade ~ '^-?[0-9]+$' THEN co_entidade::BIGINT END AS escola_id,
        NULLIF(TRIM(no_entidade), '') AS escola_nome,
        UPPER(NULLIF(TRIM(sg_uf), '')) AS uf,
        NULLIF(TRIM(no_uf), '') AS nome_uf,
        CASE WHEN co_municipio ~ '^-?[0-9]+$' THEN co_municipio::BIGINT END AS municipio_id,
        NULLIF(TRIM(no_municipio), '') AS municipio,
        CASE WHEN tp_dependencia ~ '^-?[0-9]+$' THEN tp_dependencia::INTEGER END AS dependencia_id,
        CASE
            WHEN tp_dependencia = '1' THEN 'Federal'
            WHEN tp_dependencia = '2' THEN 'Estadual'
            WHEN tp_dependencia = '3' THEN 'Municipal'
            WHEN tp_dependencia = '4' THEN 'Privada'
            ELSE 'Não informado'
        END AS dependencia,
        CASE WHEN tp_localizacao ~ '^-?[0-9]+$' THEN tp_localizacao::INTEGER END AS localizacao_id,
        CASE
            WHEN tp_localizacao = '1' THEN 'Urbana'
            WHEN tp_localizacao = '2' THEN 'Rural'
            ELSE 'Não informado'
        END AS localizacao,
        CASE WHEN tp_situacao_funcionamento ~ '^-?[0-9]+$' THEN tp_situacao_funcionamento::INTEGER END AS situacao_funcionamento_id,
        CASE
            WHEN tp_situacao_funcionamento = '1' THEN 'Em atividade'
            WHEN tp_situacao_funcionamento = '2' THEN 'Paralisada'
            WHEN tp_situacao_funcionamento = '3' THEN 'Extinta'
            ELSE 'Não informado'
        END AS situacao_funcionamento,
        (tp_situacao_funcionamento = '1') AS is_active,
        (COALESCE(in_internet, '0') = '1') AS has_internet,
        (COALESCE(in_biblioteca, '0') = '1' OR COALESCE(in_biblioteca_sala_leitura, '0') = '1') AS has_biblioteca_ou_sala_leitura,
        (COALESCE(in_laboratorio_informatica, '0') = '1') AS has_laboratorio_informatica,
        (COALESCE(in_laboratorio_ciencias, '0') = '1') AS has_laboratorio_ciencias,
        (COALESCE(in_agua_potavel, '0') = '1') AS has_agua_potavel,
        (
            COALESCE(in_energia_rede_publica, '0') = '1'
            OR COALESCE(in_energia_gerador_fossil, '0') = '1'
            OR COALESCE(in_energia_renovavel, '0') = '1'
        ) AS has_energia_eletrica,
        (
            COALESCE(in_acessibilidade_corrimao, '0') = '1'
            OR COALESCE(in_acessibilidade_elevador, '0') = '1'
            OR COALESCE(in_acessibilidade_pisos_tateis, '0') = '1'
            OR COALESCE(in_acessibilidade_rampas, '0') = '1'
            OR COALESCE(in_acessibilidade_sinal_sonoro, '0') = '1'
            OR COALESCE(in_acessibilidade_sinal_tatil, '0') = '1'
            OR COALESCE(in_acessibilidade_sinal_visual, '0') = '1'
            OR COALESCE(in_acessibilidade_sinalizacao, '0') = '1'
            OR CASE WHEN qt_salas_utilizadas_acessiveis ~ '^-?[0-9]+$' THEN qt_salas_utilizadas_acessiveis::INTEGER ELSE 0 END > 0
        ) AS has_recursos_acessibilidade,
        _source_file,
        _source_md5,
        _loaded_at,
        _row_number,
        ROW_NUMBER() OVER (
            PARTITION BY nu_ano_censo, co_entidade
            ORDER BY _loaded_at DESC, _row_number DESC
        ) AS rn
    FROM bronze.escolas_raw
), clean AS (
    SELECT *
    FROM typed
    WHERE ano_censo IS NOT NULL
      AND escola_id IS NOT NULL
      AND uf IS NOT NULL
      AND dependencia_id IN (1, 2, 3, 4)
      AND localizacao_id IN (1, 2)
      AND rn = 1
)
SELECT
    ano_censo,
    escola_id,
    escola_nome,
    uf,
    nome_uf,
    municipio_id,
    municipio,
    dependencia_id,
    dependencia,
    localizacao_id,
    localizacao,
    situacao_funcionamento_id,
    situacao_funcionamento,
    is_active,
    has_internet,
    has_biblioteca_ou_sala_leitura,
    has_laboratorio_informatica,
    has_laboratorio_ciencias,
    has_agua_potavel,
    has_energia_eletrica,
    has_recursos_acessibilidade,
    _source_file,
    _source_md5,
    _loaded_at,
    _row_number
FROM clean;

CREATE UNIQUE INDEX idx_silver_escolas_key ON silver.escolas (ano_censo, escola_id);
CREATE INDEX idx_silver_escolas_uf ON silver.escolas (uf);
CREATE INDEX idx_silver_escolas_active ON silver.escolas (is_active);

DROP TABLE IF EXISTS gold.escolas_por_uf_dependencia CASCADE;
CREATE TABLE gold.escolas_por_uf_dependencia AS
SELECT
    ano_censo,
    uf,
    nome_uf,
    dependencia,
    COUNT(*)::BIGINT AS qtd_escolas
FROM silver.escolas
WHERE is_active
GROUP BY 1, 2, 3, 4;

DROP TABLE IF EXISTS gold.escolas_por_uf_localizacao CASCADE;
CREATE TABLE gold.escolas_por_uf_localizacao AS
SELECT
    ano_censo,
    uf,
    nome_uf,
    localizacao,
    COUNT(*)::BIGINT AS qtd_escolas
FROM silver.escolas
WHERE is_active
GROUP BY 1, 2, 3, 4;

DROP TABLE IF EXISTS gold.infraestrutura_escolas_uf CASCADE;
CREATE TABLE gold.infraestrutura_escolas_uf AS
WITH base AS (
    SELECT *
    FROM silver.escolas
    WHERE is_active
), metrics AS (
    SELECT ano_censo, uf, nome_uf, 'Internet' AS infraestrutura, has_internet AS has_infra FROM base
    UNION ALL
    SELECT ano_censo, uf, nome_uf, 'Biblioteca ou sala de leitura', has_biblioteca_ou_sala_leitura FROM base
    UNION ALL
    SELECT ano_censo, uf, nome_uf, 'Laboratório de informática', has_laboratorio_informatica FROM base
    UNION ALL
    SELECT ano_censo, uf, nome_uf, 'Laboratório de ciências', has_laboratorio_ciencias FROM base
    UNION ALL
    SELECT ano_censo, uf, nome_uf, 'Água potável', has_agua_potavel FROM base
    UNION ALL
    SELECT ano_censo, uf, nome_uf, 'Energia elétrica', has_energia_eletrica FROM base
    UNION ALL
    SELECT ano_censo, uf, nome_uf, 'Recursos de acessibilidade', has_recursos_acessibilidade FROM base
)
SELECT
    ano_censo,
    uf,
    nome_uf,
    infraestrutura,
    COUNT(*)::BIGINT AS qtd_escolas,
    SUM(CASE WHEN has_infra THEN 1 ELSE 0 END)::BIGINT AS qtd_escolas_com_infra,
    ROUND(100.0 * SUM(CASE WHEN has_infra THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 2) AS pct_escolas_com_infra
FROM metrics
GROUP BY 1, 2, 3, 4;

DROP TABLE IF EXISTS gold.turmas_por_uf CASCADE;
CREATE TABLE gold.turmas_por_uf AS
SELECT
    e.ano_censo,
    e.uf,
    e.nome_uf,
    COUNT(e.escola_id)::BIGINT AS qtd_escolas,
    COUNT(t.escola_id)::BIGINT AS qtd_escolas_com_registro_turma,
    SUM(COALESCE(t.qt_turmas_basica, 0))::BIGINT AS qtd_turmas,
    ROUND(AVG(COALESCE(t.qt_turmas_basica, 0))::NUMERIC, 2) AS media_turmas_por_escola
FROM silver.escolas e
LEFT JOIN silver.turmas_por_escola t
    ON e.ano_censo = t.ano_censo
   AND e.escola_id = t.escola_id
WHERE e.is_active
GROUP BY 1, 2, 3;

DROP TABLE IF EXISTS gold.resumo_uf CASCADE;
CREATE TABLE gold.resumo_uf AS
SELECT
    t.ano_censo,
    t.uf,
    t.nome_uf,
    t.qtd_escolas,
    t.qtd_turmas,
    t.media_turmas_por_escola,
    MAX(CASE WHEN i.infraestrutura = 'Internet' THEN i.pct_escolas_com_infra END) AS pct_escolas_com_internet,
    MAX(CASE WHEN i.infraestrutura = 'Biblioteca ou sala de leitura' THEN i.pct_escolas_com_infra END) AS pct_escolas_com_biblioteca_ou_sala_leitura,
    MAX(CASE WHEN i.infraestrutura = 'Laboratório de informática' THEN i.pct_escolas_com_infra END) AS pct_escolas_com_lab_informatica,
    MAX(CASE WHEN i.infraestrutura = 'Laboratório de ciências' THEN i.pct_escolas_com_infra END) AS pct_escolas_com_lab_ciencias,
    MAX(CASE WHEN i.infraestrutura = 'Água potável' THEN i.pct_escolas_com_infra END) AS pct_escolas_com_agua_potavel,
    MAX(CASE WHEN i.infraestrutura = 'Energia elétrica' THEN i.pct_escolas_com_infra END) AS pct_escolas_com_energia_eletrica,
    MAX(CASE WHEN i.infraestrutura = 'Recursos de acessibilidade' THEN i.pct_escolas_com_infra END) AS pct_escolas_com_recursos_acessibilidade
FROM gold.turmas_por_uf t
LEFT JOIN gold.infraestrutura_escolas_uf i
    ON t.ano_censo = i.ano_censo
   AND t.uf = i.uf
GROUP BY 1, 2, 3, 4, 5, 6;

CREATE INDEX idx_gold_escolas_uf_dep ON gold.escolas_por_uf_dependencia (uf, dependencia);
CREATE INDEX idx_gold_escolas_uf_loc ON gold.escolas_por_uf_localizacao (uf, localizacao);
CREATE INDEX idx_gold_infra_uf ON gold.infraestrutura_escolas_uf (uf, infraestrutura);
CREATE INDEX idx_gold_turmas_uf ON gold.turmas_por_uf (uf);

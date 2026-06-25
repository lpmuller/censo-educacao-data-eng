# Case Técnico — Data Engineer | Analytics Platform

Mini pipeline de dados para os Microdados do Censo Escolar da Educação Básica 2025, com ingestão em Python, persistência em PostgreSQL e transformações SQL organizadas em arquitetura medalhão.

## 1. Objetivo

Construir um pipeline one-shot que:

1. lê os arquivos públicos do INEP a partir de um ZIP local ou URL;
2. carrega os dados raw em PostgreSQL;
3. modela os dados em camadas `bronze`, `silver` e `gold`;
4. gera tabelas agregadas para responder às métricas solicitadas no case.

Escopo implementado:

- `Tabela_Escola_2025.csv`
- `Tabela_Turma_2025.csv`

Arquivos de matrículas e docentes ficaram fora do escopo para manter a solução menor, reprodutível e compatível com free tier de PostgreSQL.

## 2. Arquitetura proposta e avaliação

A arquitetura proposta faz sentido para o case e foi mantida, com um pequeno refinamento de responsabilidade por camada:

```text
INEP ZIP
  └── Python extractor/ingestor
        └── bronze.escolas_raw / bronze.turmas_raw
              └── SQL transformations
                    └── silver.escolas / silver.turmas_por_escola
                          └── SQL aggregations
                                └── gold.*
```

### Bronze

Objetivo: ingestão confiável, rastreável e auditável.

Decisões:

- leitura dos CSVs com `sep=';'` e `encoding='latin1'`;
- colunas normalizadas para nomes seguros no PostgreSQL, mas valores mantidos como texto;
- metadados adicionados por linha:
  - `_ingestion_id`
  - `_source_file`
  - `_source_md5`
  - `_loaded_at`
  - `_row_number`
- constraint única em `(_source_file, _source_md5, _row_number)` para rastreabilidade e idempotência técnica da carga.

### Silver

Objetivo: dados limpos, tipados e prontos para modelagem analítica.

Decisões:

- seleção apenas das colunas necessárias para as métricas;
- cast seguro com regex antes de converter para `INTEGER`/`BIGINT`;
- tradução de códigos para nomes de negócio, por exemplo:
  - dependência administrativa: Federal, Estadual, Municipal, Privada;
  - localização: Urbana, Rural;
  - situação de funcionamento: Em atividade, Paralisada, Extinta;
- deduplicação por chave natural `ano_censo + escola_id`;
- criação de flags booleanas de infraestrutura.

### Gold

Objetivo: tabelas finais de consumo.

Tabelas criadas:

- `gold.escolas_por_uf_dependencia`
- `gold.escolas_por_uf_localizacao`
- `gold.infraestrutura_escolas_uf`
- `gold.turmas_por_uf`
- `gold.resumo_uf`

As métricas `gold` consideram apenas escolas com `is_active = true`, para evitar contar escolas paralisadas ou extintas em indicadores operacionais.

## 3. Estrutura do projeto

```text
.
├── README.md
├── requirements.txt
├── pyproject.toml
├── .env.example
├── data/
│   └── raw/
│       └── .gitkeep
├── docs/
│   └── sample_results.md
├── sql/
│   ├── 00_create_schemas.sql
│   ├── 10_silver_escolas.sql
│   ├── 20_silver_turmas.sql
│   ├── 30_quality_checks.sql
│   └── 40_gold_metrics.sql
├── src/
│   └── censo_pipeline/
│       ├── __init__.py
│       ├── checks.py
│       ├── config.py
│       ├── db.py
│       ├── ingest.py
│       ├── pipeline.py
│       ├── source.py
│       └── utils.py
└── tests/
    └── test_utils.py
```

## 4. Como executar

### 4.1. Pré-requisitos

- Python 3.10+
- PostgreSQL gerenciado, por exemplo Neon ou Supabase
- ZIP dos Microdados do Censo Escolar 2025

### Fonte dos dados

Este projeto utiliza os Microdados do Censo Escolar da Educação Básica 2025, disponibilizados pelo INEP na página oficial de dados abertos:

https://www.gov.br/inep/pt-br/acesso-a-informacao/dados-abertos/microdados/censo-escolar

O pipeline foi validado com o arquivo ZIP oficial do ano de 2025, contendo os arquivos nacionais `Tabela_Escola_2025.csv` e `Tabela_Turma_2025.csv`.

Os dados brutos não são versionados no repositório porque são arquivos grandes e reproduzíveis a partir da fonte pública. Para executar o pipeline, baixe o ZIP oficial e salve-o em:

`data/raw/microdados_censo_escolar_2025.zip`

ou configure outro caminho na variável `SOURCE_ZIP_PATH`.

### 4.2. Configurar ambiente

```bash
python -m venv .venv
source .venv/bin/activate  # Windows: .venv\\Scripts\\activate
pip install -r requirements.txt
cp .env.example .env
```

Edite o `.env`:

```env
DATABASE_URL=postgresql://USER:PASSWORD@HOST:5432/DBNAME?sslmode=require
SOURCE_ZIP_PATH=data/raw/microdados_censo_escolar_2025.zip
CHUNK_SIZE=20000
```

Coloque o ZIP em:

```text
data/raw/microdados_censo_escolar_2025.zip
```

Também é possível usar uma URL pública em vez de arquivo local:

```env
SOURCE_URL=https://...
```

### 4.3. Rodar o pipeline one-shot

```bash
python -m censo_pipeline.pipeline
```

Esse comando:

1. localiza ou baixa o ZIP;
2. carrega `Tabela_Escola_2025.csv` e `Tabela_Turma_2025.csv` em `bronze`;
3. executa todos os scripts SQL em ordem;
4. cria as tabelas finais em `gold`.

### 4.4. Rodar apenas transformações SQL

Útil quando a bronze já foi carregada e você está iterando no modelo:

```bash
python -m censo_pipeline.pipeline --skip-ingest
```

### 4.5. Checar volumes básicos

```bash
python -m censo_pipeline.checks
```

### 4.6. Rodar testes unitários

## Testes e CI

O projeto possui testes unitários para funções auxiliares do pipeline e um workflow de CI com GitHub Actions em `.github/workflows/tests.yml`.

A cada `push` ou `pull_request` para a branch `main`, o GitHub Actions instala as dependências, instala o pacote localmente e executa:

```bash
pytest -1
```

## 5. Métricas implementadas

### Nº de escolas por UF e dependência administrativa

Tabela: `gold.escolas_por_uf_dependencia`

Campos principais:

- `ano_censo`
- `uf`
- `nome_uf`
- `dependencia`
- `qtd_escolas`

### Nº de escolas por localização, por UF

Tabela: `gold.escolas_por_uf_localizacao`

Campos principais:

- `ano_censo`
- `uf`
- `nome_uf`
- `localizacao`
- `qtd_escolas`

### % de escolas com infraestrutura

Tabela: `gold.infraestrutura_escolas_uf`

Infraestruturas calculadas:

- Internet
- Biblioteca ou sala de leitura
- Laboratório de informática
- Laboratório de ciências
- Água potável
- Energia elétrica
- Recursos de acessibilidade

Campos principais:

- `ano_censo`
- `uf`
- `nome_uf`
- `infraestrutura`
- `qtd_escolas`
- `qtd_escolas_com_infra`
- `pct_escolas_com_infra`

### Nº de turmas e média de turmas por escola, por UF

Tabela: `gold.turmas_por_uf`

Campos principais:

- `ano_censo`
- `uf`
- `nome_uf`
- `qtd_escolas`
- `qtd_escolas_com_registro_turma`
- `qtd_turmas`
- `media_turmas_por_escola`

### Resumo consolidado por UF

Tabela: `gold.resumo_uf`

Essa tabela facilita o consumo no Metabase, reunindo as principais métricas em uma visão larga por UF.

## 6. Qualidade de dados

A tabela `silver.data_quality_summary` consolida checks simples:

- total de linhas raw carregadas;
- IDs inválidos;
- duplicidades por `ano_censo + escola_id`;
- escolas ativas e inativas.

Exemplo:

```sql
SELECT *
FROM silver.data_quality_summary
ORDER BY table_name, check_name;
```

## 7. Queries úteis

```sql
-- Top UFs por quantidade de escolas ativas
SELECT uf, nome_uf, SUM(qtd_escolas) AS qtd_escolas
FROM gold.escolas_por_uf_dependencia
GROUP BY 1, 2
ORDER BY qtd_escolas DESC;
```

```sql
-- Infraestrutura por UF
SELECT *
FROM gold.infraestrutura_escolas_uf
WHERE infraestrutura IN ('Internet', 'Laboratório de informática')
ORDER BY uf, infraestrutura;
```

```sql
-- Resumo pronto para dashboard
SELECT *
FROM gold.resumo_uf
ORDER BY uf;
```

## 8. Perguntas conceituais

### 8.1. Como eu faria para esses dados se atualizarem diariamente?

Embora o Censo Escolar não seja uma fonte naturalmente diária, eu desenharia o pipeline como se novas versões pudessem surgir periodicamente.

Proposta:

1. Orquestração diária com GitHub Actions, Cloud Scheduler + Cloud Run, Airflow/Cloud Composer ou similar.
2. Etapa de descoberta da fonte, verificando se existe novo arquivo por ano ou nova versão do ZIP.
3. Registro de controle em uma tabela `metadata.ingestion_runs`, com:
   - ano;
   - URL ou caminho do arquivo;
   - checksum do ZIP;
   - data/hora de início e fim;
   - status;
   - quantidade de linhas carregadas.
4. Se o checksum não mudou, o pipeline encerra sem recarregar dados.
5. Se mudou, carrega em tabelas staging/bronze com novo `_ingestion_id`.
6. Promove para silver/gold apenas após validações mínimas de qualidade.

Para um cenário realmente incremental com vários anos, eu adicionaria `ano_censo` como parte explícita da chave e permitiria reprocessamento isolado por ano.

### 8.2. Como garantir que não teremos dados duplicados?

Eu aplicaria deduplicação em múltiplas camadas:

- **Bronze:** constraint única em `(_source_file, _source_md5, _row_number)`, evitando duplicar exatamente a mesma linha do mesmo arquivo.
- **Controle de execução:** tabela de runs com checksum do arquivo para impedir reprocessamento desnecessário.
- **Silver:** deduplicação por chave natural de negócio, por exemplo `ano_censo + escola_id` para escolas e turmas agregadas por escola.
- **Gold:** agregações sempre partem da silver deduplicada.
- **Validação:** checks automáticos de duplicidade por chave antes de publicar as tabelas gold.

Em produção, eu preferiria carregar primeiro em staging e depois fazer `MERGE`/`UPSERT` para a silver, com constraints únicas nas chaves de negócio.

### 8.3. Como preparar o consumo por stakeholders não-técnicos no Metabase?

Eu evitaria expor a bronze e, na maioria dos casos, também evitaria expor a silver diretamente.

Proposta:

1. Expor apenas tabelas `gold` com nomes de negócio e colunas bem descritas.
2. Criar uma tabela larga `gold.resumo_uf` para reduzir joins manuais.
3. Criar modelos/saved questions no Metabase com filtros padronizados por ano, UF, dependência e localização.
4. Documentar cada métrica no próprio Metabase:
   - definição;
   - fórmula;
   - filtros aplicados;
   - última atualização;
   - granularidade.
5. Usar permissões para limitar acesso a schemas técnicos.
6. Criar dashboards oficiais certificados, evitando múltiplas versões conflitantes da mesma métrica.
7. Manter testes de reconciliação para garantir que os números dos dashboards batem com as tabelas gold.

A ideia é transformar o banco em uma camada semântica simples: stakeholders escolhem dimensões e filtros, mas não precisam conhecer os detalhes do raw do INEP.

## 9. Uso de IA

Usei IA como apoio para:

- estruturar a arquitetura medalhão;
- revisar decisões de modelagem;
- acelerar a escrita de código Python e SQL;
- pensar em validações e respostas conceituais.

O que funcionou bem:

- geração inicial da estrutura do projeto;
- organização do README;
- padronização de nomes e separação por camadas.

Onde a saída precisava de validação humana:

- identificação correta das colunas reais do INEP;
- confirmação de encoding `latin1` e separador `;`;
- escolha das colunas de infraestrutura;
- definição de que as métricas gold deveriam considerar apenas escolas em atividade;
- uso de casts seguros no PostgreSQL para evitar falhas com valores vazios.

Validei essas decisões inspecionando o ZIP real e conferindo amostras dos arquivos antes de fechar a implementação.

## 10. Limitações e próximos passos

Limitações assumidas:

- o pipeline processa apenas ESCOLAS e TURMAS;
- matrículas/docentes não foram incluídos;
- não há Airflow, Docker ou deploy cloud, pois o case não exige;
- as tabelas bronze são recriadas a cada execução one-shot.

Próximos passos possíveis:

- incluir matrículas por região;
- adicionar métricas de alunos por turma;
- criar `metadata.ingestion_runs`;
- publicar views finais com `COMMENT ON COLUMN` para documentação no Metabase;
- adicionar testes SQL com dbt ou SQLMesh;
- separar execução por ano para suportar histórico incremental.

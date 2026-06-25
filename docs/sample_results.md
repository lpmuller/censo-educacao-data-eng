# Amostra de resultados esperados

Resultados validados após execução do pipeline one-shot no PostgreSQL/Neon, a partir dos arquivos nacionais de ESCOLAS e TURMAS do Censo Escolar 2025.

## Volume de dados

| Camada/arquivo | Linhas |
|---|---:|
| Bronze escolas | 214.192 |
| Bronze turmas | 178.772 |
| Escolas ativas | 180.540 |

## Tabelas finais validadas

| Tabela | Linhas |
|---|---:|
| `bronze.escolas_raw` | 214.192 |
| `bronze.turmas_raw` | 178.772 |
| `silver.escolas` | 214.192 |
| `silver.turmas_por_escola` | 178.772 |
| `gold.resumo_uf` | 27 |

## Escolas ativas por dependência administrativa

| Dependência | Escolas |
|---|---:|
| Municipal | 107.372 |
| Privada | 42.454 |
| Estadual | 29.998 |
| Federal | 716 |

## Infraestrutura — Brasil

| Infraestrutura | Escolas com infraestrutura | % escolas ativas |
|---|---:|---:|
| Internet | 170.762 | 94,58% |
| Biblioteca ou sala de leitura | 100.293 | 55,55% |
| Laboratório de informática | 52.102 | 28,86% |
| Laboratório de ciências | 25.637 | 14,20% |
| Água potável | 174.355 | 96,57% |
| Energia elétrica | 178.739 | 99,00% |
| Recursos de acessibilidade | 133.980 | 74,21% |

## Turmas

| Métrica | Valor |
|---|---:|
| Total de turmas em escolas ativas | 2.233.976 |
| Média de turmas por escola ativa | 12,37 |

## Checks de qualidade

| Tabela | Check | Valor |
|---|---|---:|
| `bronze.escolas_raw` | Total de registros | 214.192 |
| `bronze.escolas_raw` | IDs de escola inválidos | 0 |
| `bronze.escolas_raw` | Duplicidades por ano e escola | 0 |
| `bronze.turmas_raw` | Total de registros | 178.772 |
| `bronze.turmas_raw` | IDs de escola inválidos | 0 |
| `bronze.turmas_raw` | Duplicidades por ano e escola | 0 |
| `silver.escolas` | Escolas em atividade | 180.540 |
| `silver.escolas` | Escolas inativas | 33.652 |

>> As métricas da camada gold consideram apenas escolas em atividade, usando o campo `is_active` da camada silver. A bronze e a silver preservam o total de registros do arquivo original para fins de rastreabilidade e auditoria. A fonte oficial de consumo do case são as tabelas `gold.*` criadas no PostgreSQL.

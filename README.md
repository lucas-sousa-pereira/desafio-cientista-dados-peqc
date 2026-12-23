# Absenteísmo crônico no RMI (dbt + BigQuery)

Projeto dbt que transforma os dados educacionais do desafio e responde: **quais escolas têm mais alunos com frequência abaixo de 75%?**

## Como reproduzir

Pré-requisitos: Python 3.10 a 3.12, Google Cloud CLI e um projeto no BigQuery (o Sandbox basta).

```bash
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
export GCP_PROJECT_ID=seu-projeto
gcloud auth login
gcloud config set project "$GCP_PROJECT_ID"
gcloud auth application-default login
bash scripts/carregar_raw.sh
dbt deps
dbt build
dbt source freshness
```

Resultado esperado do `dbt build`: 46 PASS, 4 WARN, 0 ERROR. Os avisos são anomalias conhecidas da fonte.

## Lineage

```mermaid
flowchart LR
  aluno[raw.aluno] --> sa[stg aluno]
  freq[raw.frequencia] --> sf[stg frequencia]
  aval[raw.avaliacao] --> sv[stg avaliacao]
  esc[raw.escola] --> se[stg escola]
  turma[raw.turma] --> st[stg turma]
  sa --> int[int aluno_frequencia]
  sf --> int
  sv --> int
  int --> mart[mart absenteismo]
  se --> mart
  st -.testes.-> t[vínculo aluno-turma]
```

## O que os dados mostraram e o que foi decidido

| Achado | Decisão | Teste |
|---|---|---|
| `frequencia.frequencia` vai de 97,33 a 100 | Usar `avaliacao.frequencia` (0 a 100) no indicador | faixa 0 a 100 |
| Só 11 de 105.934 pares aluno-turma da frequência batem com o cadastro | Join por `id_aluno`, nunca por turma | `assert_frequencia_na_turma_do_aluno` (warn) |
| 6.952 de 75.923 pares da avaliação sem vínculo | Manter e sinalizar | `assert_avaliacao_na_turma_do_aluno` (warn) |
| 1.483 e 3 linhas idênticas (frequência e avaliação) | `distinct` no staging | unicidade da chave |
| 1.093 e 31 chaves com valores conflitantes | Não escolher um valor no staging; média por bimestre no intermediate | warn, com limite de erro se piorar |
| `turma` é um vínculo aluno-turma, sem série ou turno | Não analisar perfil de turma | `unique` em `id_aluno` |
| Nota de inglês 100% nula | Manter a coluna e documentar | nenhum |
| `id_aluno` é binário e `bimestre` é texto, diferente do `schema.yml` do bucket | Converter no staging | `not_null`, `accepted_values` |
| Bairro anonimizado por hash | Sem join com `datario.dados_mestres.bairro` | não se aplica |
| Não há tabelas de matrícula, movimentação ou carga horária | Regras de negócio baseadas só nos dados disponíveis | não se aplica |

A fórmula do `schema.yml` do bucket, `100 - (faltas / dias letivos)`, não produz um percentual, provavelmente por faltar o fator 100. Reconstruir com esse fator é plausível (só 0,07% das linhas ficariam negativas), mas resulta em 2,9% de absenteísmo crônico, contra 10,4% pela avaliação, e a correlação entre as duas fontes por aluno é próxima de zero. Usei a avaliação por já vir em percentual, sem depender de uma correção não confirmada. **O resultado muda muito conforme a fonte**, e isso precisa ser resolvido com o dono do dado antes de qualquer decisão (`analyses/sensibilidade_fonte_frequencia.sql`).

## Regra de negócio

Um aluno tem absenteísmo crônico se a média dos seus bimestres é **menor que 75%** (variável `limite_frequencia`). Sem dado, o indicador é nulo, e não falso. A taxa usa só alunos com dado, e `pct_cobertura` mostra quanto da escola ela representa.

A escola do aluno é a do registro de frequência mais recente, pois é a única tabela que liga aluno e escola. Cerca de 3,5 mil alunos aparecem em mais de uma.

## Estratégia de testes

- **Chaves** (`unique`, `not_null`): garantem a granularidade de cada modelo e evitam duplicação nos joins.
- **Integridade** (`relationships`): aluno e escola das tabelas de fatos precisam existir no cadastro.
- **Domínios** (`accepted_values`, `accepted_range`): detectam mudança de codificação ou de escala.
- **Regras de negócio**: períodos sem sobreposição, aluno na turma certa e cobertura mínima de 65% (observado: 70,8%; abaixo disso a taxa deixa de representar a rede).
- **Reconciliação**: a soma de alunos no mart é igual ao cadastro.
- **Unit test**: fixa o limite (74,9 é crônico, 75 não), o aluno sem dado, a média por bimestre e a escola mais recente.

`error` indica que o mart não é confiável. `warn` indica anomalia da fonte que foi tratada ou documentada.

## Resultados

Consultas em `analyses/`, executadas com `dbt show --select <nome>` após o `dbt build`.

- 97.044 alunos, 68.735 com frequência (70,8%).
- 7.161 com absenteísmo crônico (10,4%).
- Entre as 422 escolas com 30 ou mais alunos com dado, a taxa mediana é 10,5% (mínimo 1,6%, máximo 19,4%).

| Faixa etária | Cobertura | Taxa |
|---|---|---|
| 0-5 | 44,3% | 50,2% |
| 6-10 | 33,4% | 21,9% |
| 11-14 | 44,2% | 17,4% |
| 15-17 | 94,6% | 3,3% |
| 18+ | 65,7% | 22,8% |

**Leitura:** a composição etária pesa muito na taxa de cada escola, e a cobertura também muda por idade. Um ranking direto entre escolas não deve ser usado para decisão sem comparar faixas equivalentes. Para 0 a 5 anos, o limite de 75% é questionável: a LDB fixa 60% de frequência mínima na pré-escola.

Os dados são anonimizados e aleatorizados. Os números demonstram o método, não descrevem a rede real.

Escolas com maior taxa (30 ou mais alunos com dado):

| Escola (id) | Alunos com dado | Cobertura | Taxa |
|---|---|---|---|
| 8280232226162554380 | 36 | 69% | 19,4% |
| 4707348728582721378 | 57 | 70% | 19,3% |
| 4039422856044025279 | 68 | 78% | 19,1% |
| 565600966753737879 | 33 | 70% | 18,2% |
| 6755985956836092917 | 59 | 70% | 16,9% |

## Decisões de arquitetura

- **Camadas:** staging apenas limpa e tipa; intermediate concentra joins e regra; mart agrega.
- **Materialização:** views em staging e intermediate, table no mart. Sem incremental, pois os dados são estáticos e o Sandbox não permite DML.
- **Sem particionamento:** o Sandbox expira partições antigas, e as datas são do ano 2000.
- **Nomes:** `stg_educacao__`, `int_educacao__`, `mart_educacao__`; colunas com prefixos `id_`, `pct_`, `nota_`.
- **Freshness:** mede a data da carga, para avisar antes da expiração de 60 dias.

## Trade-offs e próximos passos

- A média simples dos bimestres não pondera dias letivos, que a fonte de avaliação não traz.
- A atribuição de uma única escola simplifica transferências.
- Com mais tempo: confirmar a escala de frequência e a divergência de turmas com o dono do dado, separar o mart por faixa etária e adotar limite por etapa de ensino.
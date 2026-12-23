-- Remove apenas linhas idênticas em todas as colunas.
with sem_duplicatas as (
    select distinct * from {{ source('rmi_raw', 'frequencia') }}
)

select
    id_escola,
    to_hex(id_aluno) as id_aluno,
    id_turma,
    parse_date('%Y-%m-%d', data_inicio) as data_inicio,
    parse_date('%Y-%m-%d', data_fim) as data_fim,
    disciplina,
    frequencia as pct_frequencia
from sem_duplicatas
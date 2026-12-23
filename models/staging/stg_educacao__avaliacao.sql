-- Remove apenas linhas idênticas em todas as colunas.
with sem_duplicatas as (
    select distinct * from {{ source('rmi_raw', 'avaliacao') }}
)

select
    to_hex(id_aluno) as id_aluno,
    id_turma,
    cast(bimestre as int64) as bimestre,
    frequencia as pct_frequencia,
    disciplina_1 as nota_portugues,
    disciplina_2 as nota_ciencias,
    disciplina_3 as nota_ingles,
    disciplina_4 as nota_matematica
from sem_duplicatas
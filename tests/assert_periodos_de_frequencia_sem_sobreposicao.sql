-- Um dia letivo não pode ser contado em dois períodos.
with periodos as (
    select distinct id_aluno, id_turma, disciplina, data_inicio, data_fim
    from {{ ref('stg_educacao__frequencia') }}
)

select a.*
from periodos as a
inner join periodos as b
    on a.id_aluno = b.id_aluno
    and a.id_turma = b.id_turma
    and a.disciplina = b.disciplina
    and a.data_inicio < b.data_inicio
    and b.data_inicio <= a.data_fim
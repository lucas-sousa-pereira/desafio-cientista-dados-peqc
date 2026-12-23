-- Aluno só pode ser avaliado na turma em que está vinculado.
{{ config(severity='warn') }}

select distinct v.id_aluno, v.id_turma
from {{ ref('stg_educacao__avaliacao') }} as v
left join {{ ref('stg_educacao__turma') }} as t
    on v.id_aluno = t.id_aluno and v.id_turma = t.id_turma
where t.id_aluno is null
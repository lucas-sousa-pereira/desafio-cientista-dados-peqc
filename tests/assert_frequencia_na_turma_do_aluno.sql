-- Frequência deve ser registrada na turma do aluno. Hoje quase nunca é.
{{ config(severity='warn') }}

select distinct f.id_aluno, f.id_turma
from {{ ref('stg_educacao__frequencia') }} as f
left join {{ ref('stg_educacao__turma') }} as t
    on f.id_aluno = t.id_aluno and f.id_turma = t.id_turma
where t.id_aluno is null
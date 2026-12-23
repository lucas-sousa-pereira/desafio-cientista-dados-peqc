-- Compara o indicador com a coluna de frequência reconstruída (x100).
with reconstruida as (
    select
        id_aluno,
        avg(greatest(0, 100 - 100 * (100 - pct_frequencia))) as pct
    from {{ ref('stg_educacao__frequencia') }}
    group by id_aluno
)

select
    count(*) as alunos,
    round(countif(r.pct < {{ var('limite_frequencia') }}) / count(*), 3) as taxa_reconstruida,
    round(corr(r.pct, i.pct_frequencia_media), 3) as correlacao
from reconstruida as r
inner join {{ ref('int_educacao__aluno_frequencia') }} as i using (id_aluno)
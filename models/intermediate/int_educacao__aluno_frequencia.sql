-- 1 linha por aluno. Join por id_aluno: id_turma é inconsistente na frequência.
with escolas_do_aluno as (
    select
        id_aluno,
        id_escola,
        max(data_fim) as ultima_data,
        count(*) as registros
    from {{ ref('stg_educacao__frequencia') }}
    group by id_aluno, id_escola
),

escola_atual as (
    select
        id_aluno,
        id_escola,
        count(*) over (partition by id_aluno) as qtd_escolas
    from escolas_do_aluno
    where true
    qualify row_number() over (
        partition by id_aluno
        order by ultima_data desc, registros desc, id_escola
    ) = 1
),

por_bimestre as (
    select id_aluno, bimestre, avg(pct_frequencia) as pct_frequencia
    from {{ ref('stg_educacao__avaliacao') }}
    group by id_aluno, bimestre
),

por_aluno as (
    select
        id_aluno,
        count(pct_frequencia) as bimestres_com_frequencia,
        avg(pct_frequencia) as pct_frequencia_media
    from por_bimestre
    group by id_aluno
)

select
    a.id_aluno,
    a.faixa_etaria,
    e.id_escola,
    e.qtd_escolas,
    coalesce(p.bimestres_com_frequencia, 0) as bimestres_com_frequencia,
    p.pct_frequencia_media,
    -- nulo quando não há dado: ausência de registro não é frequência zero
    p.pct_frequencia_media < {{ var('limite_frequencia') }} as is_absenteismo_cronico
from {{ ref('stg_educacao__aluno') }} as a
left join escola_atual as e using (id_aluno)
left join por_aluno as p using (id_aluno)
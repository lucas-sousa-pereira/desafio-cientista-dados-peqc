-- Distribuição da taxa entre escolas com 30 ou mais alunos com dado.
with quantis as (
    select
        count(*) as escolas,
        approx_quantiles(taxa_absenteismo_cronico, 100) as q
    from {{ ref('mart_educacao__absenteismo') }}
    where alunos_com_frequencia >= 30
)

select
    escolas,
    round(q[offset(0)], 3) as minimo,
    round(q[offset(50)], 3) as mediana,
    round(q[offset(100)], 3) as maximo
from quantis

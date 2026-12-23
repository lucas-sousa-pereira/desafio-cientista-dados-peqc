select
    faixa_etaria,
    count(*) as alunos,
    round(count(is_absenteismo_cronico) / count(*), 3) as cobertura,
    round(safe_divide(
        countif(is_absenteismo_cronico),
        count(is_absenteismo_cronico)
    ), 3) as taxa
from {{ ref('int_educacao__aluno_frequencia') }}
group by faixa_etaria
order by faixa_etaria

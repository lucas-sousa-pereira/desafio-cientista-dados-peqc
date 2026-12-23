select
    i.id_escola,
    esc.id_bairro,
    count(*) as total_alunos,
    count(i.is_absenteismo_cronico) as alunos_com_frequencia,
    countif(i.is_absenteismo_cronico) as alunos_cronicos,
    safe_divide(count(i.is_absenteismo_cronico), count(*)) as pct_cobertura,
    safe_divide(
        countif(i.is_absenteismo_cronico),
        count(i.is_absenteismo_cronico)
    ) as taxa_absenteismo_cronico
from {{ ref('int_educacao__aluno_frequencia') }} as i
left join {{ ref('stg_educacao__escola') }} as esc using (id_escola)
group by i.id_escola, esc.id_bairro
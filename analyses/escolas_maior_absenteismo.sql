-- Escolas com maior taxa, entre as que têm 30 ou mais alunos com dado.
select
    id_escola,
    alunos_com_frequencia,
    round(pct_cobertura, 2) as cobertura,
    round(taxa_absenteismo_cronico, 3) as taxa
from {{ ref('mart_educacao__absenteismo') }}
where alunos_com_frequencia >= 30
order by taxa_absenteismo_cronico desc, id_escola
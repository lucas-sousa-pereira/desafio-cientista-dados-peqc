-- Sem cobertura mínima a taxa não representa a rede. Observado: 70,8%.
select
    count(pct_frequencia_media) / count(*) as cobertura
from {{ ref('int_educacao__aluno_frequencia') }}
having count(pct_frequencia_media) / count(*) < 0.65
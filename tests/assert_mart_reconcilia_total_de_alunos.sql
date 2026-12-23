-- O mart não pode perder nem duplicar alunos.
with mart as (select sum(total_alunos) as n from {{ ref('mart_educacao__absenteismo') }}),
cadastro as (select count(*) as n from {{ ref('stg_educacao__aluno') }})

select mart.n as no_mart, cadastro.n as no_cadastro
from mart cross join cadastro
where mart.n != cadastro.n
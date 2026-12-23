-- A fonte é um vínculo aluno-turma, não um cadastro de turmas.
select
    to_hex(id_aluno) as id_aluno,
    id_turma,
    ano as ano_letivo
from {{ source('rmi_raw', 'turma') }}
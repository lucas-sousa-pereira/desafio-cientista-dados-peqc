select
    to_hex(id_aluno) as id_aluno,
    id_turma,
    faixa_etaria,
    bairro as id_bairro
from {{ source('rmi_raw', 'aluno') }}
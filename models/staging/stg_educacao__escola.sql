select
    id_escola,
    bairro as id_bairro
from {{ source('rmi_raw', 'escola') }}
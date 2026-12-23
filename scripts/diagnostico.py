"""Perguntas que definem a modelagem. Roda sobre os Parquets locais."""
from pathlib import Path

import duckdb

DATA_DIR = Path(__file__).resolve().parent.parent / "data"

con = duckdb.connect()
for t in ["aluno", "turma", "frequencia", "avaliacao"]:
    caminho = (DATA_DIR / f"{t}.parquet").as_posix()
    con.execute(f"create view {t} as select * from read_parquet('{caminho}')")

CONSULTAS = {
    "1. distribuicao frequencia.frequencia": """
        select count(*) as n, count(*) filter (frequencia = 100) as iguais_100,
               quantile_cont(frequencia, [0.01, 0.1, 0.5]) as p01_p10_p50
        from frequencia""",
    "2. distribuicao avaliacao.frequencia": """
        select count(frequencia) as n, count(*) filter (frequencia < 75) as abaixo_75,
               count(*) filter (frequencia = 0) as zeros,
               quantile_cont(frequencia, [0.01, 0.1, 0.5]) as p01_p10_p50
        from avaliacao""",
    "3. chaves repetidas em frequencia (apos distinct)": """
        select count(*) as chaves_repetidas from (
            select 1 from (select distinct * from frequencia)
            group by id_aluno, id_turma, data_inicio, disciplina
            having count(*) > 1)""",
    "4. chaves repetidas em avaliacao (apos distinct)": """
        select count(*) as chaves_repetidas from (
            select 1 from (select distinct * from avaliacao)
            group by id_aluno, id_turma, bimestre
            having count(*) > 1)""",
    "5. turmas e escolas por aluno em frequencia": """
        select n_turmas, n_escolas, count(*) as alunos from (
            select id_aluno, count(distinct id_turma) as n_turmas,
                   count(distinct id_escola) as n_escolas
            from frequencia group by 1)
        group by all order by alunos desc limit 6""",
    "6. turma da frequencia x turma do cadastro": """
        select f.id_turma = a.id_turma as mesma_turma, count(*) as pares
        from (select distinct id_aluno, id_turma from frequencia) f
        left join aluno a using (id_aluno)
        group by 1""",
    "7. cadastro x tabela turma": """
        select count(*) as divergentes from aluno a
        full join turma t using (id_aluno)
        where a.id_turma is distinct from t.id_turma""",
    "8. pares de avaliacao sem vinculo em turma": """
        select count(*) as pares, count(*) filter (t.id_aluno is null) as orfaos
        from (select distinct id_aluno, id_turma from avaliacao) v
        left join turma t using (id_aluno, id_turma)""",
    "9. turmas da frequencia que existem no cadastro": """
        select count(*) as turmas, count(a.id_turma) as no_cadastro
        from (select distinct id_turma from frequencia) f
        left join (select distinct id_turma from aluno) a using (id_turma)""",
}

for titulo, sql in CONSULTAS.items():
    res = con.execute(sql)
    colunas = [c[0] for c in res.description]
    print(f"\n## {titulo}")
    for linha in res.fetchall():
        print(dict(zip(colunas, linha)))
"""Perfil dos Parquets locais: tipos, nulos, cardinalidade e domínios."""
from pathlib import Path

import duckdb

DATA_DIR = Path(__file__).resolve().parent.parent / "data"
TABELAS = ["aluno", "escola", "turma", "frequencia", "avaliacao"]
MAX_DOMINIO = 20
COM_FAIXA = ("INT", "BIGINT", "DOUBLE", "FLOAT", "DECIMAL", "DATE", "TIMESTAMP")

con = duckdb.connect()

for tabela in TABELAS:
    caminho = DATA_DIR / f"{tabela}.parquet"
    rel = f"read_parquet('{caminho.as_posix()}')"
    total = con.execute(f"select count(*) from {rel}").fetchone()[0]
    distintas = con.execute(
        f"select count(*) from (select distinct * from {rel})"
    ).fetchone()[0]
    print(f"\n## {tabela}: {total} linhas, {total - distintas} duplicadas exatas")

    for nome, tipo, *_ in con.execute(f"describe select * from {rel}").fetchall():
        col = f'"{nome}"'
        nulos, unicos = con.execute(
            f"select count(*) - count({col}), count(distinct {col}) from {rel}"
        ).fetchone()
        linha = f"- {nome} ({tipo}): nulos={nulos}, distintos={unicos}"

        if unicos <= MAX_DOMINIO:
            valores = con.execute(
                f"select {col}, count(*) from {rel} group by 1 order by 2 desc"
            ).fetchall()
            linha += f", valores={[(str(v), n) for v, n in valores]}"
        elif tipo.startswith(COM_FAIXA):
            minimo, maximo = con.execute(
                f"select min({col}), max({col}) from {rel}"
            ).fetchone()
            linha += f", faixa=[{minimo}, {maximo}]"

        print(linha)
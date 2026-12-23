#!/usr/bin/env bash
set -euo pipefail

: "${GCP_PROJECT_ID:?defina GCP_PROJECT_ID}"
LOCATION="${BQ_LOCATION:-US}"
DATASET="${GCP_PROJECT_ID}:rmi_raw"
BUCKET="gs://case_vagas/rmi"
TABELAS=(aluno escola turma frequencia avaliacao)

mkdir -p data
gcloud storage cp "${BUCKET}/schema.yml" data/schema.yml
for t in "${TABELAS[@]}"; do
  gcloud storage cp "${BUCKET}/${t}" "data/${t}.parquet"
done

bq show "$DATASET" >/dev/null 2>&1 || bq --location="$LOCATION" mk --dataset "$DATASET"

for t in "${TABELAS[@]}"; do
  bq --location="$LOCATION" load --replace --source_format=PARQUET \
    "${DATASET}.${t}" "data/${t}.parquet"
done
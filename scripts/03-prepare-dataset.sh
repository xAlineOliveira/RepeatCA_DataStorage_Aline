#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$HOME/data-repeat"
RAW_DIR="$PROJECT_DIR/data/raw"
PROCESSED_DIR="$PROJECT_DIR/data/processed"
EVIDENCE_DIR="$PROJECT_DIR/evidence"
PARQUET_FILE="$RAW_DIR/yellow_tripdata_2025-01.parquet"
CSV_FILE="$PROCESSED_DIR/yellow_taxi_2025_01.csv"
SOURCE_URL="https://d37ci6vzurychx.cloudfront.net/trip-data/yellow_tripdata_2025-01.parquet"
ZONE_URL="https://d37ci6vzurychx.cloudfront.net/misc/taxi_zone_lookup.csv"

mkdir -p "$RAW_DIR" "$PROCESSED_DIR" "$EVIDENCE_DIR"
exec > >(tee "$EVIDENCE_DIR/03-dataset-preparation.log") 2>&1

echo "=== NYC TLC YELLOW TAXI DATASET ACQUISITION ==="
date --iso-8601=seconds
echo "Official source page: https://www.nyc.gov/site/tlc/about/tlc-trip-record-data.page"
echo "Direct source file: $SOURCE_URL"

curl -fL --retry 3 -o "$PARQUET_FILE" "$SOURCE_URL"
curl -fL --retry 3 -o "$RAW_DIR/taxi_zone_lookup.csv" "$ZONE_URL"
sha256sum "$PARQUET_FILE" "$RAW_DIR/taxi_zone_lookup.csv" | tee "$EVIDENCE_DIR/dataset-sha256.txt"

python3 -m venv "$PROJECT_DIR/venv"
"$PROJECT_DIR/venv/bin/pip" install --quiet --upgrade pip
"$PROJECT_DIR/venv/bin/pip" install --quiet pyarrow
"$PROJECT_DIR/venv/bin/python" /tmp/prepare_taxi_data.py \
  "$PARQUET_FILE" "$CSV_FILE" "$EVIDENCE_DIR/dataset-metadata.txt"

echo "=== DATASET VERIFICATION ==="
cat "$EVIDENCE_DIR/dataset-metadata.txt"
ls -lh "$PARQUET_FILE" "$CSV_FILE" "$RAW_DIR/taxi_zone_lookup.csv"
head -n 3 "$CSV_FILE"
wc -l "$CSV_FILE"

source /etc/profile.d/hadoop.sh
hdfs dfs -rm -f /user/admin/input/yellow_taxi_2025_01.csv || true
hdfs dfs -put "$CSV_FILE" /user/admin/input/yellow_taxi_2025_01.csv
hdfs dfs -ls -h /user/admin/input
hdfs fsck /user/admin/input/yellow_taxi_2025_01.csv -files -blocks -locations

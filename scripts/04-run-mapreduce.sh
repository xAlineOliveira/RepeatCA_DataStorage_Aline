#!/usr/bin/env bash
set -euo pipefail

source /etc/profile.d/hadoop.sh
PROJECT_DIR="$HOME/data-repeat/project"
EVIDENCE_DIR="$HOME/data-repeat/evidence"
RESULTS_DIR="$HOME/data-repeat/results/mapreduce"
INPUT="/user/admin/input/yellow_taxi_2025_01.csv"
OUTPUT="/user/admin/output/taxi-analysis"

mkdir -p "$EVIDENCE_DIR" "$RESULTS_DIR"
exec > >(tee "$EVIDENCE_DIR/04-mapreduce-execution.log") 2>&1

echo "=== BUILD MAPREDUCE PROJECT ==="
date --iso-8601=seconds
cd "$PROJECT_DIR"
mvn --batch-mode clean package
JAR="$PROJECT_DIR/target/nyc-taxi-mapreduce-1.0.0.jar"
sha256sum "$JAR"

echo "=== EXECUTE THREE MAPREDUCE JOBS ON YARN ==="
hadoop jar "$JAR" "$INPUT" "$OUTPUT"

echo "=== MAPREDUCE OUTPUTS ==="
hdfs dfs -ls -R "$OUTPUT"

printf 'pickup_hour\ttrip_count,total_distance,total_fare,total_tip,total_revenue,avg_distance,avg_revenue,avg_duration_minutes\n' > "$RESULTS_DIR/hourly.tsv"
hdfs dfs -cat "$OUTPUT/hourly/part-r-*" >> "$RESULTS_DIR/hourly.tsv"

printf 'pickup_zone_id\ttrip_count,total_distance,total_fare,total_tip,total_revenue,avg_distance,avg_revenue,avg_duration_minutes\n' > "$RESULTS_DIR/pickup_zone.tsv"
hdfs dfs -cat "$OUTPUT/pickup-zone/part-r-*" >> "$RESULTS_DIR/pickup_zone.tsv"

printf 'payment_type\ttrip_count,total_distance,total_fare,total_tip,total_revenue,avg_distance,avg_revenue,avg_duration_minutes\n' > "$RESULTS_DIR/payment.tsv"
hdfs dfs -cat "$OUTPUT/payment/part-r-*" >> "$RESULTS_DIR/payment.tsv"

echo "Hourly result:"
cat "$RESULTS_DIR/hourly.tsv"
echo "Top ten pickup zones by trip count:"
(head -n 1 "$RESULTS_DIR/pickup_zone.tsv"; tail -n +2 "$RESULTS_DIR/pickup_zone.tsv" | sort -t $'\t' -k2,2nr | head -n 10)
echo "Payment result:"
cat "$RESULTS_DIR/payment.tsv"

echo "=== YARN APPLICATION HISTORY ==="
yarn application -list -appStates ALL

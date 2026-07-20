#!/usr/bin/env bash
set -euo pipefail
YCSB_PASSWORD="${YCSB_PASSWORD:?Set YCSB_PASSWORD before running}"

export JAVA_HOME=/usr/lib/jvm/java-11-openjdk-amd64
export PATH="$JAVA_HOME/bin:$PATH"
YCSB_HOME="$HOME/ycsb-0.17.0"
PROJECT_DIR="$HOME/data-repeat"
RAW_DIR="$PROJECT_DIR/results/ycsb/raw"
EVIDENCE_DIR="$PROJECT_DIR/evidence"
SUMMARY="$PROJECT_DIR/results/ycsb/benchmark_summary.csv"
mkdir -p "$RAW_DIR"
find "$RAW_DIR" -maxdepth 1 -type f -delete
rm -f "$SUMMARY"
exec > >(tee "$EVIDENCE_DIR/08-ycsb-benchmark.log") 2>&1

RECORDS=50000
OPERATIONS=50000
THREADS=4
REPETITIONS=3

echo '=== CONTROLLED YCSB BENCHMARK ==='
date --iso-8601=seconds
echo "recordcount=$RECORDS operationcount=$OPERATIONS threads=$THREADS repetitions=$REPETITIONS"

# Free resources used by the completed Hadoop analysis. Database services remain
# on the same VM and idle when they are not the system under test.
source /etc/profile.d/hadoop.sh
stop-yarn.sh || true
stop-dfs.sh || true
export JAVA_HOME=/usr/lib/jvm/java-11-openjdk-amd64
export PATH="$JAVA_HOME/bin:$PATH"

reset_mysql() {
  mysql -uycsb -p"$YCSB_PASSWORD" ycsb <<'SQL'
DROP TABLE IF EXISTS usertable;
CREATE TABLE usertable (
  YCSB_KEY VARCHAR(255) PRIMARY KEY,
  FIELD0 TEXT, FIELD1 TEXT, FIELD2 TEXT, FIELD3 TEXT, FIELD4 TEXT,
  FIELD5 TEXT, FIELD6 TEXT, FIELD7 TEXT, FIELD8 TEXT, FIELD9 TEXT
) ENGINE=InnoDB;
SQL
}

reset_mongodb() {
  mongosh 'mongodb://127.0.0.1:27017/ycsb' --quiet --eval 'db.usertable.drop()' >/dev/null
}

run_ycsb() {
  local phase="$1" database="$2" workload="$3" output="$4"
  local binding="$database"
  local properties=()
  if [[ "$database" == 'jdbc' ]]; then
    properties=(
      -p 'db.driver=com.mysql.cj.jdbc.Driver'
      -p 'db.url=jdbc:mysql://127.0.0.1:3306/ycsb?useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=UTC&rewriteBatchedStatements=true'
      -p 'db.user=ycsb'
      -p "db.passwd=$YCSB_PASSWORD"
    )
    if [[ "$phase" == 'load' ]]; then
      properties+=( -p 'db.batchsize=1000' )
    fi
  else
    properties=(-p 'mongodb.url=mongodb://127.0.0.1:27017/ycsb')
  fi
  "$YCSB_HOME/bin/ycsb" "$phase" "$binding" \
    -P "$YCSB_HOME/workloads/workload${workload}" \
    -p "recordcount=$RECORDS" \
    -p "operationcount=$OPERATIONS" \
    -threads "$THREADS" \
    "${properties[@]}" > "$output" 2>&1
}

echo '--- loading one identical 50,000-record baseline per database ---'
reset_mongodb
run_ycsb load mongodb a "$RAW_DIR/mongodb_baseline_load.txt"
reset_mysql
run_ycsb load jdbc a "$RAW_DIR/mysql_baseline_load.txt"

echo '=== BASELINE RECORD COUNTS ==='
mongosh 'mongodb://127.0.0.1:27017/ycsb' --quiet --eval 'print(db.usertable.countDocuments({}))'
mysql -uycsb -p"$YCSB_PASSWORD" -Nse 'SELECT COUNT(*) FROM ycsb.usertable;'

for workload in a b c; do
  for repetition in $(seq 1 "$REPETITIONS"); do
    echo "--- workload=$workload repetition=$repetition database=MongoDB ---"
    run_ycsb run mongodb "$workload" "$RAW_DIR/mongodb_${workload}_r${repetition}_run.txt"

    echo "--- workload=$workload repetition=$repetition database=MySQL ---"
    run_ycsb run jdbc "$workload" "$RAW_DIR/mysql_${workload}_r${repetition}_run.txt"
  done
done

echo 'database,workload,repetition,throughput_ops_sec,read_avg_us,read_p95_us,read_p99_us,update_avg_us,update_p95_us,update_p99_us' > "$SUMMARY"
for file in "$RAW_DIR"/*_run.txt; do
  name=$(basename "$file" _run.txt)
  database=${name%%_*}
  rest=${name#*_}
  workload=${rest%%_*}
  repetition=${rest##*_r}
  metric() {
    local operation="$1" metric_name="$2"
    awk -F', ' -v op="[$operation]" -v metric="$metric_name" '$1==op && $2==metric {print $3}' "$file" | tail -n 1
  }
  throughput=$(metric OVERALL 'Throughput(ops/sec)')
  read_avg=$(metric READ 'AverageLatency(us)')
  read_p95=$(metric READ '95thPercentileLatency(us)')
  read_p99=$(metric READ '99thPercentileLatency(us)')
  update_avg=$(metric UPDATE 'AverageLatency(us)')
  update_p95=$(metric UPDATE '95thPercentileLatency(us)')
  update_p99=$(metric UPDATE '99thPercentileLatency(us)')
  echo "$database,$workload,$repetition,$throughput,$read_avg,$read_p95,$read_p99,$update_avg,$update_p95,$update_p99" >> "$SUMMARY"
done

echo '=== BENCHMARK SUMMARY ==='
cat "$SUMMARY"
echo '=== RECORD COUNT VERIFICATION ==='
mongosh 'mongodb://127.0.0.1:27017/ycsb' --quiet --eval 'print(db.usertable.countDocuments({}))'
mysql -uycsb -p"$YCSB_PASSWORD" -Nse 'SELECT COUNT(*) FROM ycsb.usertable;'
free -h
df -h /

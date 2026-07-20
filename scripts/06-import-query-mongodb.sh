#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$HOME/data-repeat"
CSV_FILE="$PROJECT_DIR/data/processed/yellow_taxi_2025_01.csv"
ZONE_FILE="$PROJECT_DIR/data/raw/taxi_zone_lookup.csv"
EVIDENCE_DIR="$PROJECT_DIR/evidence"
exec > >(tee "$EVIDENCE_DIR/06-mongodb-import-queries.log") 2>&1

echo '=== MONGODB DATA INGESTION ==='
date --iso-8601=seconds
mongosh --quiet --eval 'db.getSiblingDB("nyc_taxi").dropDatabase()'

python3 /tmp/csv_to_ndjson.py "$CSV_FILE" | \
  mongoimport --uri='mongodb://127.0.0.1:27017/nyc_taxi' \
    --collection=trips --type=json --numInsertionWorkers=2

mongoimport --uri='mongodb://127.0.0.1:27017/nyc_taxi' \
  --collection=zones --type=csv --headerline --file="$ZONE_FILE"

echo '=== CREATE INDEXES ==='
mongosh 'mongodb://127.0.0.1:27017/nyc_taxi' --quiet --eval '
  db.trips.createIndex({pu_location_id:1});
  db.trips.createIndex({payment_type:1,total_amount:-1});
  db.trips.createIndex({pickup_datetime:1});
  db.trips.createIndex({pu_location_id:1,trip_distance:-1});
  printjson(db.trips.getIndexes());
'

echo '=== COLLECTION VERIFICATION ==='
mongosh 'mongodb://127.0.0.1:27017/nyc_taxi' --quiet --eval '
  print("trip_documents=" + db.trips.countDocuments({}));
  print("zone_documents=" + db.zones.countDocuments({}));
  printjson(db.trips.stats({scale:1024*1024}));
'

echo '=== NOSQL QUERIES: MATCH/GROUP/SORT ==='
mongosh 'mongodb://127.0.0.1:27017/nyc_taxi' --quiet /tmp/mongodb_queries.js

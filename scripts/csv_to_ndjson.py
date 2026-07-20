#!/usr/bin/env python3
"""Stream normalized taxi CSV as typed NDJSON without creating a second large file."""

import csv
import json
import sys

INT_FIELDS = {"vendor_id", "passenger_count", "pu_location_id", "do_location_id", "payment_type"}
FLOAT_FIELDS = {
    "trip_distance", "fare_amount", "tip_amount", "total_amount",
    "congestion_surcharge", "airport_fee", "cbd_congestion_fee",
}


def convert(name, value):
    if value == "":
        return None
    if name in INT_FIELDS:
        return int(float(value))
    if name in FLOAT_FIELDS:
        return float(value)
    return value


with open(sys.argv[1], newline="", encoding="utf-8") as source:
    for row in csv.DictReader(source):
        document = {name: convert(name, value) for name, value in row.items()}
        print(json.dumps(document, separators=(",", ":"), ensure_ascii=True))

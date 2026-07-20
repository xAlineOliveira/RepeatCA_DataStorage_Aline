#!/usr/bin/env python3
"""Convert official NYC TLC Yellow Taxi Parquet data to analysis-ready CSV."""

import argparse
import csv
from pathlib import Path

import pyarrow.parquet as pq


SOURCE_TO_OUTPUT = {
    "VendorID": "vendor_id",
    "tpep_pickup_datetime": "pickup_datetime",
    "tpep_dropoff_datetime": "dropoff_datetime",
    "passenger_count": "passenger_count",
    "trip_distance": "trip_distance",
    "PULocationID": "pu_location_id",
    "DOLocationID": "do_location_id",
    "payment_type": "payment_type",
    "fare_amount": "fare_amount",
    "tip_amount": "tip_amount",
    "total_amount": "total_amount",
    "congestion_surcharge": "congestion_surcharge",
    "Airport_fee": "airport_fee",
    "cbd_congestion_fee": "cbd_congestion_fee",
}


def clean(value):
    if value is None:
        return ""
    if hasattr(value, "isoformat"):
        return value.isoformat(sep=" ")
    return value


def convert(source: Path, destination: Path, metadata: Path) -> None:
    parquet = pq.ParquetFile(source)
    available = set(parquet.schema_arrow.names)
    selected = [name for name in SOURCE_TO_OUTPUT if name in available]
    output_headers = [SOURCE_TO_OUTPUT[name] for name in selected]
    destination.parent.mkdir(parents=True, exist_ok=True)

    count = 0
    with destination.open("w", newline="", encoding="utf-8") as handle:
        writer = csv.writer(handle, lineterminator="\n")
        writer.writerow(output_headers)
        for batch in parquet.iter_batches(batch_size=100_000, columns=selected):
            columns = batch.to_pydict()
            for row in zip(*(columns[name] for name in selected)):
                writer.writerow(clean(value) for value in row)
                count += 1

    metadata.write_text(
        "\n".join(
            [
                f"source_file={source.name}",
                f"source_rows={parquet.metadata.num_rows}",
                f"source_row_groups={parquet.metadata.num_row_groups}",
                f"output_rows={count}",
                f"output_columns={len(output_headers)}",
                "columns=" + ",".join(output_headers),
            ]
        )
        + "\n",
        encoding="utf-8",
    )
    print(f"Converted {count:,} rows and {len(output_headers)} columns")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("source", type=Path)
    parser.add_argument("destination", type=Path)
    parser.add_argument("metadata", type=Path)
    args = parser.parse_args()
    convert(args.source, args.destination, args.metadata)

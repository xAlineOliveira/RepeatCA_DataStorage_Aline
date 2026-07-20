# NYC Taxi Distributed Data Storage Project

Repeat Continuous Assessment for Data Storage Solutions.

## Overview

This project processes the official NYC TLC January 2025 Yellow Taxi dataset (3,475,226 rows) with Hadoop HDFS and three Java MapReduce jobs, stores and queries the full dataset in MongoDB, and compares MongoDB with MySQL using YCSB workloads A, B and C.

## Verified outcomes

- Hadoop 3.5.0 pseudo-distributed on Ubuntu 24.04
- 283 MB CSV stored in three healthy HDFS blocks
- 3,330,690 valid MapReduce records and 144,536 rejected records
- 3,475,226 MongoDB trip documents and 265 taxi-zone documents
- YCSB: 50,000 records, 50,000 operations, 4 threads, 3 repetitions
- Mean throughput (ops/s): MongoDB A 1676.3, B 1760.8, C 2142.4; MySQL A 255.3, B 1484.0, C 6892.1

## Structure

- `src/` — commented Java MapReduce implementation
- `scripts/` — installation, preparation, ingestion and benchmark automation
- `database/` — MongoDB aggregation queries
- `results/` — verified benchmark summary and charts
- `docs/` — submission documents after identity fields are completed

## Dataset

Download the January 2025 Yellow Taxi Trip Records from the [official NYC TLC page](https://www.nyc.gov/site/tlc/about/tlc-trip-record-data.page). The large source data is intentionally excluded from Git.

## Security

Do not commit passwords or private keys. Replace local credentials with environment variables before public use.

## Reproducibility

Run scripts in numerical order on an Ubuntu VM. See comments inside each script. The benchmark raw design uses an identical 50,000-record baseline per database and excludes load time from measured throughput.

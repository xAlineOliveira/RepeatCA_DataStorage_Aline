# 🚕 NYC Taxi Distributed Data Storage

A distributed data storage and processing project developed for the Data Storage Solutions Repeat Continuous Assessment.

The project processes the official January 2025 NYC Yellow Taxi dataset with Hadoop HDFS and Java MapReduce, stores and queries the complete dataset in MongoDB, and compares MongoDB with MySQL using YCSB workloads A, B and C.

---

## ✨ Features

- Official NYC TLC dataset with 3,475,226 taxi journeys
- Dataset validation and normalisation
- Hadoop pseudo-distributed environment
- HDFS storage across three verified blocks
- Three Java MapReduce analysis jobs
- Custom Hadoop `Writable`, combiner and validation counters
- MongoDB document storage and indexing
- MongoDB filtering, grouping, sorting and lookup queries
- MySQL relational comparison
- YCSB workloads A, B and C
- Three benchmark repetitions per database and workload
- Charts, raw results and execution evidence

---

## 🛠️ Technologies

- Java 17 — project runtime
- Java 11 — Maven compilation target
- Apache Hadoop 3.5.0
- HDFS
- YARN and MapReduce
- MongoDB 4.4
- MySQL 8.0
- YCSB 0.17.0
- Maven
- Python 3
- Ubuntu Server 24.04
- Docker

---

## 📁 Project Structure

```text
RepeatCA_DataStorage_Aline
│
├── database
│   └── mongodb_queries.js
│
├── docs
│   ├── Data_Storage_Solutions_Evidence_Report.docx
│   └── NYC_Taxi_Data_Storage_Academic_Poster.pptx
│
├── evidence
│   ├── Hadoop and HDFS execution logs
│   ├── MapReduce execution logs
│   ├── MongoDB query logs
│   └── YCSB benchmark logs
│
├── results
│   ├── benchmark_summary.csv
│   ├── ycsb_read_latency.png
│   └── ycsb_throughput.png
│
├── scripts
│   ├── environment and Hadoop setup
│   ├── dataset preparation
│   ├── MongoDB and MySQL setup
│   └── YCSB benchmark automation
│
├── src
│   └── main
│       └── java
│           └── ie.cct.datastorage
│               ├── AbstractTaxiMapper.java
│               ├── StatsCombiner.java
│               ├── StatsReducer.java
│               ├── StatsWritable.java
│               ├── TaxiAnalysisDriver.java
│               └── TaxiRecord.java
│
├── .gitignore
├── README.md
└── pom.xml
```

---

## 📊 Dataset

The project uses the official **NYC TLC Yellow Taxi Trip Records for January 2025**.

- Source rows: **3,475,226**
- Normalised columns: **14**
- CSV size: **283 MB**
- Valid MapReduce records: **3,330,690**
- Rejected records: **144,536**
- HDFS status: **HEALTHY**

The large dataset is intentionally excluded from Git. It can be downloaded from the [official NYC TLC Trip Record Data page](https://www.nyc.gov/site/tlc/about/tlc-trip-record-data.page).

---

## ⚙️ MapReduce Jobs

| Job | Analysis |
|-----|----------|
| 1 | Taxi demand by pickup hour |
| 2 | Trip and revenue statistics by pickup zone |
| 3 | Trip and revenue statistics by payment type |

All three YARN applications completed successfully.

---

## 🗄️ MongoDB Queries

The MongoDB implementation contains **3,475,226 trip documents** and **265 taxi-zone documents**.

The query file demonstrates:

- `$match` — equivalent to SQL `WHERE`
- `$group` — equivalent to SQL `GROUP BY`
- `$sort` — equivalent to SQL `ORDER BY`
- Revenue aggregation
- `$lookup` for taxi-zone names

---

## 📈 YCSB Benchmark Results

The benchmark used identical 50,000-record baselines, 50,000 operations, four threads and three repetitions.

| Workload | Access Pattern | MongoDB Mean Ops/s | MySQL Mean Ops/s |
|----------|----------------|-------------------:|-----------------:|
| A | 50% reads / 50% updates | 1,676.3 | 255.3 |
| B | 95% reads / 5% updates | 1,760.8 | 1,484.0 |
| C | 100% reads | 2,142.4 | 6,892.1 |

MongoDB performed best for update-heavy and mixed workloads, while MySQL achieved the highest throughput for read-only key lookup.

---

## 🚀 Building the Project

From IntelliJ IDEA, open the project `pom.xml`, select JDK 17 and run the Maven `clean` and `package` lifecycle tasks.

If Maven is installed in the command line:

```bash
mvn clean package
```

The compiled JAR will be generated inside the `target` directory.

The Ubuntu setup and execution scripts are numbered inside the `scripts` directory. Run them in numerical order. The full source dataset and database passwords are not stored in Git.

---

## ⚠️ Reproducibility Note

The implementation was tested on one Ubuntu virtual machine in Hadoop pseudo-distributed mode. MongoDB ran in a localhost-only Docker container because the virtual CPU did not expose the AVX instruction required by newer MongoDB packages.

IntelliJ may report warnings for transitive dependencies supplied by Hadoop 3.5.0. The tested dependency set is retained to remain consistent with the implementation environment.

---

## 👩‍💻 Author

**Aline Oliveira**

🎓 BSc (Hons) Computing and IT  
🏫 CCT College Dublin  


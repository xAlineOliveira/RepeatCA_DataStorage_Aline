#!/usr/bin/env bash
set -euo pipefail

EVIDENCE_DIR="$HOME/data-repeat/evidence"
mkdir -p "$EVIDENCE_DIR"
exec > >(tee "$EVIDENCE_DIR/05-database-install.log") 2>&1

echo '=== INSTALL MONGODB COMMUNITY 8.0 ==='
curl -fsSL https://pgp.mongodb.com/server-8.0.asc | \
  sudo gpg --batch --yes -o /usr/share/keyrings/mongodb-server-8.0.gpg --dearmor
echo 'deb [ arch=amd64 signed-by=/usr/share/keyrings/mongodb-server-8.0.gpg ] https://repo.mongodb.org/apt/ubuntu noble/mongodb-org/8.0 multiverse' | \
  sudo tee /etc/apt/sources.list.d/mongodb-org-8.0.list

sudo apt-get update
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y mongodb-org mysql-server
sudo systemctl enable --now mongod mysql

echo '=== CREATE LOCAL MYSQL BENCHMARK ACCOUNT ==='
sudo mysql <<'SQL'
CREATE DATABASE IF NOT EXISTS ycsb CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
CREATE USER IF NOT EXISTS 'ycsb'@'localhost' IDENTIFIED BY 'YcsbLab2026!';
ALTER USER 'ycsb'@'localhost' IDENTIFIED BY 'YcsbLab2026!';
GRANT ALL PRIVILEGES ON ycsb.* TO 'ycsb'@'localhost';
FLUSH PRIVILEGES;
SQL

echo '=== DATABASE VERIFICATION ==='
mongod --version | head -n 3
mongosh --quiet --eval 'JSON.stringify(db.runCommand({ping:1}))'
mysql --version
mysqladmin ping
systemctl --no-pager --full status mongod | head -n 12
systemctl --no-pager --full status mysql | head -n 12
sudo ss -lntp | grep -E ':(27017|3306) '

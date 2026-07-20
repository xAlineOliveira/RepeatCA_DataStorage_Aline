#!/usr/bin/env bash
set -euo pipefail

EVIDENCE_DIR="$HOME/data-repeat/evidence"
exec > >(tee "$EVIDENCE_DIR/05b-mongodb-no-avx-fallback.log") 2>&1

echo '=== CPU COMPATIBILITY DIAGNOSIS ==='
lscpu
if grep -qw avx /proc/cpuinfo; then
  echo 'AVX is exposed to the guest.'
else
  echo 'AVX is NOT exposed to the guest; MongoDB 5.0+ cannot execute.'
fi

sudo systemctl disable --now mongod || true
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y docker.io
sudo systemctl enable --now docker

if sudo docker ps -a --format '{{.Names}}' | grep -qx mongodb44; then
  sudo docker rm -f mongodb44
fi
sudo docker volume create mongodb_data
sudo docker run -d \
  --name mongodb44 \
  --restart unless-stopped \
  -p 127.0.0.1:27017:27017 \
  -v mongodb_data:/data/db \
  mongo:4.4

for attempt in $(seq 1 30); do
  if sudo docker exec mongodb44 mongo --quiet --eval 'db.runCommand({ping:1}).ok' | grep -q 1; then
    break
  fi
  sleep 2
done

echo '=== MONGODB 4.4 CONTAINER VERIFICATION ==='
sudo docker ps --filter name=mongodb44
sudo docker exec mongodb44 mongod --version | head -n 4
sudo docker exec mongodb44 mongo --quiet --eval 'JSON.stringify(db.runCommand({ping:1}))'
sudo ss -lntp | grep ':27017 '
echo '=== MYSQL VERIFICATION ==='
sudo mysqladmin ping
sudo mysql -Nse 'SELECT VERSION();'
sudo mysql -Nse "SELECT user,host FROM mysql.user WHERE user='ycsb';"

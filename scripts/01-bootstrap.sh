#!/usr/bin/env bash
set -euo pipefail

EVIDENCE_DIR="$HOME/data-repeat/evidence"
mkdir -p "$EVIDENCE_DIR"
exec > >(tee "$EVIDENCE_DIR/01-bootstrap.log") 2>&1

echo "=== DATA STORAGE SOLUTIONS - ENVIRONMENT BOOTSTRAP ==="
date --iso-8601=seconds
hostnamectl
free -h
df -h /

if ! swapon --show | grep -q /swapfile; then
  sudo fallocate -l 2G /swapfile
  sudo chmod 600 /swapfile
  sudo mkswap /swapfile
  sudo swapon /swapfile
  grep -q '^/swapfile ' /etc/fstab || echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab
fi

sudo apt-get update
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y \
  openjdk-11-jdk-headless \
  maven \
  git \
  curl \
  wget \
  jq \
  unzip \
  ca-certificates \
  gnupg \
  lsb-release \
  build-essential \
  python3-pip \
  python3-venv \
  openssh-client \
  net-tools

echo "=== VERIFIED BASELINE ==="
java -version
javac -version
mvn -version
git --version
python3 --version
free -h
df -h /

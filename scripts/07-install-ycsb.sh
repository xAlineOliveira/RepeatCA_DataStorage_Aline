#!/usr/bin/env bash
set -euo pipefail

YCSB_VERSION="0.17.0"
YCSB_HOME="$HOME/ycsb-${YCSB_VERSION}"
ARCHIVE="ycsb-${YCSB_VERSION}.tar.gz"
URL="https://github.com/brianfrankcooper/YCSB/releases/download/${YCSB_VERSION}/${ARCHIVE}"
EVIDENCE_DIR="$HOME/data-repeat/evidence"
exec > >(tee "$EVIDENCE_DIR/07-ycsb-install.log") 2>&1

echo '=== INSTALL YCSB 0.17.0 ==='
cd /tmp
curl -fL --retry 3 -o "$ARCHIVE" "$URL"
rm -rf "$YCSB_HOME"
tar -xzf "$ARCHIVE" -C "$HOME"

# The YCSB binary does not bundle Oracle's MySQL Connector/J.
curl -fL --retry 3 -o "$YCSB_HOME/jdbc-binding/lib/mysql-connector-j-8.0.33.jar" \
  'https://repo1.maven.org/maven2/com/mysql/mysql-connector-j/8.0.33/mysql-connector-j-8.0.33.jar'

echo '=== YCSB VERIFICATION ==='
export JAVA_HOME=/usr/lib/jvm/java-11-openjdk-amd64
export PATH="$JAVA_HOME/bin:$PATH"
java -version
"$YCSB_HOME/bin/ycsb" -version
test -f "$YCSB_HOME/mongodb-binding/lib/mongodb-binding-0.17.0.jar"
test -f "$YCSB_HOME/jdbc-binding/lib/jdbc-binding-0.17.0.jar"
test -f "$YCSB_HOME/jdbc-binding/lib/mysql-connector-j-8.0.33.jar"
ls -lh "$YCSB_HOME"/mongodb-binding/lib/mongodb-binding-0.17.0.jar \
  "$YCSB_HOME"/jdbc-binding/lib/jdbc-binding-0.17.0.jar \
  "$YCSB_HOME"/jdbc-binding/lib/mysql-connector-j-8.0.33.jar

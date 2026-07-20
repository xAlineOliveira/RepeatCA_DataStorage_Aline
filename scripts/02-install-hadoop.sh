#!/usr/bin/env bash
set -euo pipefail

HADOOP_VERSION="3.5.0"
HADOOP_ARCHIVE="hadoop-${HADOOP_VERSION}.tar.gz"
HADOOP_URL="https://downloads.apache.org/hadoop/common/hadoop-${HADOOP_VERSION}/${HADOOP_ARCHIVE}"
EVIDENCE_DIR="$HOME/data-repeat/evidence"
mkdir -p "$EVIDENCE_DIR"
exec > >(tee "$EVIDENCE_DIR/02-hadoop-install.log") 2>&1

echo "=== APACHE HADOOP PSEUDO-DISTRIBUTED INSTALLATION ==="
date --iso-8601=seconds

sudo DEBIAN_FRONTEND=noninteractive apt-get install -y openjdk-17-jdk-headless

cd /tmp
curl -fLO "$HADOOP_URL"
curl -fLO "${HADOOP_URL}.sha512"
sha512sum -c "${HADOOP_ARCHIVE}.sha512"

sudo rm -rf "/opt/hadoop-${HADOOP_VERSION}"
sudo tar -xzf "$HADOOP_ARCHIVE" -C /opt
sudo ln -sfn "/opt/hadoop-${HADOOP_VERSION}" /opt/hadoop
sudo chown -R admin:admin "/opt/hadoop-${HADOOP_VERSION}"

sudo tee /etc/profile.d/hadoop.sh >/dev/null <<'EOF'
export JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
export HADOOP_HOME=/opt/hadoop
export HADOOP_CONF_DIR=$HADOOP_HOME/etc/hadoop
export PATH=$PATH:$HADOOP_HOME/bin:$HADOOP_HOME/sbin
EOF

export JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
export HADOOP_HOME=/opt/hadoop
export HADOOP_CONF_DIR=$HADOOP_HOME/etc/hadoop
export PATH="$PATH:$HADOOP_HOME/bin:$HADOOP_HOME/sbin"

cat >> "$HADOOP_CONF_DIR/hadoop-env.sh" <<'EOF'
export JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
export HDFS_NAMENODE_USER=admin
export HDFS_DATANODE_USER=admin
export HDFS_SECONDARYNAMENODE_USER=admin
export YARN_RESOURCEMANAGER_USER=admin
export YARN_NODEMANAGER_USER=admin
EOF

cat > "$HADOOP_CONF_DIR/core-site.xml" <<'EOF'
<?xml version="1.0"?>
<?xml-stylesheet type="text/xsl" href="configuration.xsl"?>
<configuration>
  <property>
    <name>fs.defaultFS</name>
    <value>hdfs://localhost:9000</value>
  </property>
  <property>
    <name>hadoop.tmp.dir</name>
    <value>/home/admin/hadoop-data/tmp</value>
  </property>
</configuration>
EOF

cat > "$HADOOP_CONF_DIR/hdfs-site.xml" <<'EOF'
<?xml version="1.0"?>
<?xml-stylesheet type="text/xsl" href="configuration.xsl"?>
<configuration>
  <property>
    <name>dfs.replication</name>
    <value>1</value>
  </property>
  <property>
    <name>dfs.namenode.name.dir</name>
    <value>file:/home/admin/hadoop-data/namenode</value>
  </property>
  <property>
    <name>dfs.datanode.data.dir</name>
    <value>file:/home/admin/hadoop-data/datanode</value>
  </property>
</configuration>
EOF

cp "$HADOOP_CONF_DIR/mapred-site.xml.template" "$HADOOP_CONF_DIR/mapred-site.xml" 2>/dev/null || true
cat > "$HADOOP_CONF_DIR/mapred-site.xml" <<'EOF'
<?xml version="1.0"?>
<?xml-stylesheet type="text/xsl" href="configuration.xsl"?>
<configuration>
  <property>
    <name>mapreduce.framework.name</name>
    <value>yarn</value>
  </property>
  <property>
    <name>mapreduce.application.classpath</name>
    <value>$HADOOP_MAPRED_HOME/share/hadoop/mapreduce/*:$HADOOP_MAPRED_HOME/share/hadoop/mapreduce/lib/*</value>
  </property>
</configuration>
EOF

cat > "$HADOOP_CONF_DIR/yarn-site.xml" <<'EOF'
<?xml version="1.0"?>
<?xml-stylesheet type="text/xsl" href="configuration.xsl"?>
<configuration>
  <property>
    <name>yarn.nodemanager.aux-services</name>
    <value>mapreduce_shuffle</value>
  </property>
  <property>
    <name>yarn.nodemanager.env-whitelist</name>
    <value>JAVA_HOME,HADOOP_COMMON_HOME,HADOOP_HDFS_HOME,HADOOP_CONF_DIR,CLASSPATH_PREPEND_DISTCACHE,HADOOP_YARN_HOME,HADOOP_HOME,PATH,LANG,TZ</value>
  </property>
  <property>
    <name>yarn.nodemanager.resource.memory-mb</name>
    <value>3072</value>
  </property>
  <property>
    <name>yarn.scheduler.maximum-allocation-mb</name>
    <value>2048</value>
  </property>
  <property>
    <name>yarn.nodemanager.vmem-check-enabled</name>
    <value>false</value>
  </property>
</configuration>
EOF

printf 'localhost\n' > "$HADOOP_CONF_DIR/workers"

mkdir -p "$HOME/.ssh" "$HOME/hadoop-data/tmp" "$HOME/data-repeat"
chmod 700 "$HOME/.ssh"
if [[ ! -f "$HOME/.ssh/hadoop_local_ed25519" ]]; then
  ssh-keygen -t ed25519 -N '' -f "$HOME/.ssh/hadoop_local_ed25519" -C 'hadoop-localhost'
fi
grep -qF "$(cat "$HOME/.ssh/hadoop_local_ed25519.pub")" "$HOME/.ssh/authorized_keys" || cat "$HOME/.ssh/hadoop_local_ed25519.pub" >> "$HOME/.ssh/authorized_keys"
chmod 600 "$HOME/.ssh/authorized_keys"
cat > "$HOME/.ssh/config" <<'EOF'
Host localhost ubuntu-server 127.0.0.1
  HostName localhost
  User admin
  IdentityFile ~/.ssh/hadoop_local_ed25519
  StrictHostKeyChecking accept-new
EOF
chmod 600 "$HOME/.ssh/config"
ssh -o BatchMode=yes localhost 'echo LOCALHOST_SSH_OK'

if [[ ! -f "$HOME/hadoop-data/namenode/current/VERSION" ]]; then
  hdfs namenode -format -force -nonInteractive
fi

start-dfs.sh
start-yarn.sh
sleep 5

echo "=== HADOOP VERIFICATION ==="
hadoop version
jps
hdfs dfsadmin -report
yarn node -list
hdfs dfs -mkdir -p /user/admin/input /user/admin/output
hdfs dfs -ls -R /user/admin
curl -fsS http://localhost:9870/jmx?qry=Hadoop:service=NameNode,name=NameNodeStatus | jq '{State:.beans[0].State,HostAndPort:.beans[0].HostAndPort}'

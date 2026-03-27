# KRaft Cluster Management Scripts

After migration, use these scripts to manage the KRaft-only cluster.
Replace `<BASEDIR>` with your Kafka installation directory.

## Table of Contents

1. [start-kraft-cluster.sh](#start-kraft-clustersh)
2. [stop-kraft-cluster.sh](#stop-kraft-clustersh)
3. [status-kraft-cluster.sh](#status-kraft-clustersh)

---

## start-kraft-cluster.sh

Starts controllers first, waits for them to be ready, then starts brokers.

Key behaviors:
- Pre-flight port conflict checks
- Creates data directories if missing
- Starts controllers first (9093, 19093, 29093), waits up to 30s each
- Then starts brokers (9092, 19092, 29092), waits up to 30s each
- Runs `kafka-metadata-quorum.sh describe --status` to verify

Template structure:
```bash
#!/bin/bash
BASEDIR="$(cd "$(dirname "$0")" && pwd)"
CONTROLLER_PORTS=(9093 19093 29093)
BROKER_PORTS=(9092 19092 29092)

# Check for port conflicts
# Start controllers: kafka-server-start.sh -daemon config/controller{1,2,3}.properties
# Wait for controller ports
# Start brokers: kafka-server-start.sh -daemon config/server{1,2,3}.properties
# Wait for broker ports
# Verify with kafka-metadata-quorum.sh
```

---

## stop-kraft-cluster.sh

Stops brokers first, then controllers (reverse order of startup).

Key behaviors:
- Finds processes by port using `lsof`
- Sends SIGTERM first, waits up to 30s
- Falls back to SIGKILL if graceful shutdown fails
- Verifies all ports are freed

Template structure:
```bash
#!/bin/bash
# Stop brokers first (9092, 19092, 29092)
# Wait for broker ports to be free
# Stop controllers (9093, 19093, 29093)
# Wait for controller ports to be free
# Verify all stopped
```

---

## status-kraft-cluster.sh

Shows comprehensive cluster health including quorum status.

Key behaviors:
- Shows controller status (port, node.id, PID, UP/DOWN)
- Shows broker status (port, node.id, PID, UP/DOWN)
- Runs `kafka-metadata-quorum.sh describe --status` and `--replication`
- Shows topic count and under-replicated partition count
- Overall health summary: HEALTHY (6/6), DEGRADED (partial), OFFLINE (0/6)

Template structure:
```bash
#!/bin/bash
CONTROLLER_IDS=(4 5 6)
CONTROLLER_PORTS=(9093 19093 29093)
BROKER_IDS=(1 2 3)
BROKER_PORTS=(9092 19092 29092)

# Check each controller port
# Check each broker port
# Run kafka-metadata-quorum.sh describe --status
# Run kafka-metadata-quorum.sh describe --replication
# Count topics
# Check under-replicated partitions
# Print summary (HEALTHY / DEGRADED / OFFLINE)
```

---

## Process Identification

All scripts use `lsof` to find processes by port:
```bash
# Check if port is listening
lsof -i :PORT -P -sTCP:LISTEN >/dev/null 2>&1

# Get PID on port
lsof -i :PORT -P -sTCP:LISTEN -t 2>/dev/null

# Graceful stop
kill -s TERM $PID

# Force stop (after timeout)
kill -9 $PID
```

This approach is more reliable than `kafka-server-stop.sh` which kills all Kafka processes indiscriminately when running multiple instances on the same machine.

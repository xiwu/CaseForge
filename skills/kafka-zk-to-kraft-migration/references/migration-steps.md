# Detailed Migration Steps

## Step 1: Verify Existing ZK Cluster Health

Check all ZooKeeper and broker ports are listening:

```bash
# ZooKeeper ports (adjust per your cluster)
for port in 2181 12181 22181; do
    lsof -i :$port -P -sTCP:LISTEN >/dev/null 2>&1 && echo "ZK port $port: UP" || echo "ZK port $port: DOWN"
done

# Broker ports
for port in 9092 19092 29092; do
    lsof -i :$port -P -sTCP:LISTEN >/dev/null 2>&1 && echo "Broker port $port: UP" || echo "Broker port $port: DOWN"
done

# Verify broker registration
./bin/zookeeper-shell.sh localhost:2181 <<< "ls /brokers/ids"
# Expected: [1, 2, 3]
```

All nodes must be UP before proceeding.

## Step 2: Retrieve Cluster ID

```bash
./bin/zookeeper-shell.sh localhost:2181 <<< "get /cluster/id"
```

Extract the `"id"` value from the JSON output. This ID must be used when formatting controller storage.

## Step 3: Create Controller Config Files

Create 3 controller config files with migration mode enabled. See `config-templates.md` for templates.

Key properties for migration phase:
- `process.roles=controller`
- `zookeeper.metadata.migration.enable=true`
- `zookeeper.connect=<ZK connection string>`
- `inter.broker.listener.name=PLAINTEXT`
- `listener.security.protocol.map` must include both CONTROLLER:PLAINTEXT AND PLAINTEXT:PLAINTEXT

## Step 4: Format Controller Storage

```bash
# Generate directory UUIDs
DIR_ID1=$(./bin/kafka-storage.sh random-uuid)
DIR_ID2=$(./bin/kafka-storage.sh random-uuid)
DIR_ID3=$(./bin/kafka-storage.sh random-uuid)

# Build initial-controllers string
INITIAL_CONTROLLERS="4@localhost:9093:${DIR_ID1},5@localhost:19093:${DIR_ID2},6@localhost:29093:${DIR_ID3}"

# Create directories
mkdir -p controllerlogs1 controllerlogs2 controllerlogs3

# Format each controller
./bin/kafka-storage.sh format -t <CLUSTER_ID> --initial-controllers "$INITIAL_CONTROLLERS" -c ./config/controller1.properties
./bin/kafka-storage.sh format -t <CLUSTER_ID> --initial-controllers "$INITIAL_CONTROLLERS" -c ./config/controller2.properties
./bin/kafka-storage.sh format -t <CLUSTER_ID> --initial-controllers "$INITIAL_CONTROLLERS" -c ./config/controller3.properties
```

**Important**: The `--initial-controllers` flag is required for Kafka 3.9+ when using `controller.quorum.bootstrap.servers` instead of `controller.quorum.voters`.

## Step 5: Start Controllers

```bash
./bin/kafka-server-start.sh -daemon ./config/controller1.properties
./bin/kafka-server-start.sh -daemon ./config/controller2.properties
./bin/kafka-server-start.sh -daemon ./config/controller3.properties
```

Wait 15-30 seconds, then verify:
```bash
# Check ports
for port in 9093 19093 29093; do
    lsof -i :$port -P -sTCP:LISTEN >/dev/null 2>&1 && echo "Controller port $port: UP" || echo "Controller port $port: DOWN"
done

# Check PRE_MIGRATION state (search BOTH log files)
# NOTE: KRaft QuorumController migration messages often appear in kafkaServer.out
# rather than controller.log, because controller.log may contain entries from the
# ZK-based KafkaController while QuorumController writes to kafkaServer.out.
grep "NONE to PRE_MIGRATION" ./logs/controller.log ./logs/kafkaServer.out
```

All 3 controllers should show PRE_MIGRATION state.

## Step 6: Enable Migration on Brokers (Rolling Restart)

Back up all broker configs first:
```bash
for i in 1 2 3; do
    cp config/server${i}.properties config/server${i}.properties.zk-backup
done
```

Add these properties to each broker config:
```properties
inter.broker.protocol.version=3.9
inter.broker.listener.name=PLAINTEXT
zookeeper.metadata.migration.enable=true
controller.listener.names=CONTROLLER
listener.security.protocol.map=PLAINTEXT:PLAINTEXT,CONTROLLER:PLAINTEXT
controller.quorum.bootstrap.servers=localhost:9093,localhost:19093,localhost:29093
```

Then rolling-restart each broker one at a time:
```bash
# For each broker N (1, 2, 3):
PID=$(lsof -i :<BROKER_PORT> -P -sTCP:LISTEN -t)
kill -s TERM "$PID"
# Wait for port to be free
./bin/kafka-server-start.sh -daemon ./config/server${N}.properties
# Wait for port to be listening
# Wait 10 seconds before next broker
```

## Step 7: Verify Migration Completed

```bash
# Check in kafkaServer.out (KRaft controller logs often go here)
grep -a "Completed migration of metadata from ZooKeeper to KRaft" ./logs/kafkaServer.out
grep -a "DUAL_WRITE" ./logs/kafkaServer.out

# Verify topics still accessible
./bin/kafka-topics.sh --list --bootstrap-server localhost:9092
```

Expected: "Completed migration of metadata from ZooKeeper to KRaft" message and DUAL_WRITE state.

## Step 8: Switch Brokers to Full KRaft Mode (Rolling Restart)

Back up migration-phase configs:
```bash
for i in 1 2 3; do
    cp config/server${i}.properties config/server${i}.properties.migration-backup
done
```

Replace each broker config with final KRaft config (see `config-templates.md`). Key changes:
- Replace `broker.id=N` with `node.id=N`
- Add `process.roles=broker`
- Remove `zookeeper.connect`, `zookeeper.connection.timeout.ms`
- Remove `zookeeper.metadata.migration.enable`
- Remove `inter.broker.protocol.version`
- Keep `controller.quorum.bootstrap.servers` and `controller.listener.names`

Rolling-restart each broker one at a time (same process as Step 6).

## Step 9: Finalize Controllers (Rolling Restart)

Back up controller configs:
```bash
for i in 1 2 3; do
    cp config/controller${i}.properties config/controller${i}.properties.migration-backup
done
```

Replace each controller config with final KRaft config (see `config-templates.md`). Key changes:
- Remove `zookeeper.metadata.migration.enable`
- Remove `zookeeper.connect`
- Remove `inter.broker.listener.name`
- Remove PLAINTEXT from `listener.security.protocol.map` (controllers only need CONTROLLER:PLAINTEXT)

Rolling-restart each controller one at a time.

Verify finalization:
```bash
# Search BOTH log files for POST_MIGRATION state
grep "MIGRATION to POST_MIGRATION" ./logs/controller.log ./logs/kafkaServer.out
```

All controllers should reach POST_MIGRATION state.

## Step 10: Decommission ZooKeeper

```bash
for port in 2181 12181 22181; do
    PID=$(lsof -i :$port -P -sTCP:LISTEN -t)
    [ -n "$PID" ] && kill -s TERM "$PID"
done
```

Keep ZK data directories as backup temporarily.

## Final Verification

```bash
# Metadata quorum health
./bin/kafka-metadata-quorum.sh --bootstrap-server localhost:9092 describe --status
./bin/kafka-metadata-quorum.sh --bootstrap-server localhost:9092 describe --replication

# Topics intact
./bin/kafka-topics.sh --describe --bootstrap-server localhost:9092

# Under-replicated partitions (should be 0)
./bin/kafka-topics.sh --describe --under-replicated-partitions --bootstrap-server localhost:9092
```

Expected:
- 3 controllers as Voters (Leader + 2 Followers), Lag=0
- 3 brokers as Observers, Lag=0
- All topics fully replicated
- Zero under-replicated partitions

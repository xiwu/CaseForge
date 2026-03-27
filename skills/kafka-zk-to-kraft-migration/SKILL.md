---
name: kafka-zk-to-kraft-migration
description: Migrate a Kafka cluster from ZooKeeper mode to KRaft mode following the Red Hat Streams for Apache Kafka 2.9 documentation (Chapter 21). Use this skill whenever the user wants to migrate Kafka from ZooKeeper to KRaft, set up KRaft controllers, perform a zero-downtime Kafka migration, convert a ZK-based Kafka cluster to KRaft, or manage a KRaft-mode Kafka cluster. Also use when the user mentions KRaft migration, dual-write migration, controller quorum setup, or decommissioning ZooKeeper from Kafka.
---

# Kafka ZooKeeper to KRaft Migration

This skill guides the migration of a Kafka cluster from ZooKeeper mode to KRaft (Kafka Raft) mode using dedicated controller nodes. The migration follows a zero-downtime rolling process with dual-write support.

## Prerequisites

- A running ZooKeeper-mode Kafka cluster (typically 3 ZK + 3 Brokers)
- Kafka 3.9+ (Red Hat Streams for Apache Kafka 2.9 or equivalent)
- All brokers must be healthy and fully replicated before starting

## Architecture

### Before Migration
```
ZooKeeper Ensemble (3 nodes) <---> Kafka Brokers (3 nodes, broker.id=1,2,3)
```

### After Migration
```
KRaft Controllers (3 nodes, node.id=4,5,6) <---> Kafka Brokers (3 nodes, node.id=1,2,3)
```

Key design decisions:
- Controllers get **new node.id values** (4, 5, 6) to avoid conflicts with existing broker IDs
- Controllers use **separate ports** (9093, 19093, 29093) from brokers (9092, 19092, 29092)
- Controllers use **separate log directories** (controllerlogs1-3) from brokers (serverlogs1-3)
- Brokers keep their existing data directories throughout migration

## Migration Steps Overview

The migration has 10 steps. Each step must be verified before proceeding to the next.

1. **Verify cluster health** - All ZK and broker nodes must be UP
2. **Retrieve cluster ID** - Get the existing cluster ID from ZooKeeper
3. **Create controller configs** - Create controller properties files with migration mode enabled
4. **Format controller storage** - Format controller log directories with the cluster ID
5. **Start controllers** - Start all controllers, verify PRE_MIGRATION state
6. **Enable migration on brokers** - Rolling restart brokers with migration properties
7. **Verify migration** - Confirm metadata migrated from ZK to KRaft
8. **Switch brokers to KRaft** - Rolling restart brokers with final KRaft config
9. **Finalize controllers** - Rolling restart controllers without ZK references
10. **Decommission ZooKeeper** - Stop ZK instances

For detailed instructions on each step, read `references/migration-steps.md`.

## Config Templates

For controller and broker configuration templates, read `references/config-templates.md`.

## Management Scripts

For post-migration cluster management scripts (start, stop, status), read `references/management-scripts.md`.

## Critical Notes and Gotchas

These are real issues discovered during production migrations. Each one can block the migration if not addressed.

### 1. Controller `listener.security.protocol.map` (Step 3)
The migration-phase controller config sets `inter.broker.listener.name=PLAINTEXT`, which means
`listener.security.protocol.map` **must** include `PLAINTEXT:PLAINTEXT` alongside `CONTROLLER:PLAINTEXT`.
Without it, `kafka-storage.sh format` fails with:
```
ConfigException: Listener with name PLAINTEXT defined in inter.broker.listener.name
not found in listener.security.protocol.map.
```
**Fix**: Use `listener.security.protocol.map=CONTROLLER:PLAINTEXT,PLAINTEXT:PLAINTEXT`

### 2. Format Command Requires `--initial-controllers` (Step 4)
Kafka 3.9+ using `controller.quorum.bootstrap.servers` (instead of `controller.quorum.voters`)
requires the `--initial-controllers` flag when formatting. Without it:
```
Because controller.quorum.voters is not set on this controller, you must specify one of
the following: --standalone, --initial-controllers, or --no-initial-controllers.
```
The format is `id@host:port:directoryId` where directory IDs must be pre-generated:
```bash
DIR_ID=$(./bin/kafka-storage.sh random-uuid)
# Then: --initial-controllers "4@localhost:9093:${DIR_ID},..."
```

### 3. Broker Migration Properties Must Include `inter.broker.listener.name` (Step 6)
When adding migration properties to broker configs, `inter.broker.listener.name=PLAINTEXT`
must be explicitly set alongside the other migration properties. Without it, the broker
may fail to communicate properly with the KRaft controllers.

### 4. Migration Logs Appear in `kafkaServer.out`, Not `controller.log` (Steps 5, 7, 9)
The KRaft QuorumController writes migration state transitions (PRE_MIGRATION, MIGRATION,
DUAL_WRITE, POST_MIGRATION) to `kafkaServer.out`. The `controller.log` in a shared logs
directory often contains entries from the **ZK-based KafkaController** (broker-side), not
the KRaft QuorumController. Always search **both** files:
```bash
grep "MIGRATION" ./logs/controller.log ./logs/kafkaServer.out
```

### Rolling Restarts
- Always restart one node at a time
- Wait 10 seconds between nodes for stability
- Verify the node is UP before moving to the next one
- Back up configs before each modification phase

### Verification Commands
```bash
# Check metadata quorum
kafka-metadata-quorum.sh --bootstrap-server localhost:9092 describe --status
kafka-metadata-quorum.sh --bootstrap-server localhost:9092 describe --replication

# List topics
kafka-topics.sh --list --bootstrap-server localhost:9092

# Check under-replicated partitions
kafka-topics.sh --describe --under-replicated-partitions --bootstrap-server localhost:9092
```

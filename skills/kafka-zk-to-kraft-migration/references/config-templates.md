# Configuration Templates

Replace `<BASEDIR>` with your Kafka installation directory.
Replace `<ZK_CONNECT>` with your ZooKeeper connection string.

## Table of Contents

1. [Controller Config (Migration Phase)](#controller-config-migration-phase)
2. [Controller Config (Final KRaft)](#controller-config-final-kraft)
3. [Broker Config (Migration Phase - additions)](#broker-config-migration-phase)
4. [Broker Config (Final KRaft)](#broker-config-final-kraft)

---

## Controller Config (Migration Phase)

Used in Steps 3-5. Includes ZooKeeper connection for dual-write migration.

### controller1.properties (node.id=4, port 9093)
```properties
process.roles=controller
node.id=4

zookeeper.metadata.migration.enable=true
zookeeper.connect=<ZK_CONNECT>

listeners=CONTROLLER://:9093
controller.listener.names=CONTROLLER
listener.security.protocol.map=CONTROLLER:PLAINTEXT,PLAINTEXT:PLAINTEXT
controller.quorum.bootstrap.servers=localhost:9093,localhost:19093,localhost:29093

inter.broker.listener.name=PLAINTEXT

log.dirs=<BASEDIR>/controllerlogs1
```

### controller2.properties (node.id=5, port 19093)
```properties
process.roles=controller
node.id=5

zookeeper.metadata.migration.enable=true
zookeeper.connect=<ZK_CONNECT>

listeners=CONTROLLER://:19093
controller.listener.names=CONTROLLER
listener.security.protocol.map=CONTROLLER:PLAINTEXT,PLAINTEXT:PLAINTEXT
controller.quorum.bootstrap.servers=localhost:9093,localhost:19093,localhost:29093

inter.broker.listener.name=PLAINTEXT

log.dirs=<BASEDIR>/controllerlogs2
```

### controller3.properties (node.id=6, port 29093)
```properties
process.roles=controller
node.id=6

zookeeper.metadata.migration.enable=true
zookeeper.connect=<ZK_CONNECT>

listeners=CONTROLLER://:29093
controller.listener.names=CONTROLLER
listener.security.protocol.map=CONTROLLER:PLAINTEXT,PLAINTEXT:PLAINTEXT
controller.quorum.bootstrap.servers=localhost:9093,localhost:19093,localhost:29093

inter.broker.listener.name=PLAINTEXT

log.dirs=<BASEDIR>/controllerlogs3
```

**Critical**: The `listener.security.protocol.map` MUST include `PLAINTEXT:PLAINTEXT` alongside `CONTROLLER:PLAINTEXT` because `inter.broker.listener.name=PLAINTEXT` references it. Without this, `kafka-storage.sh format` will fail with `ConfigException: Listener with name PLAINTEXT defined in inter.broker.listener.name not found in listener.security.protocol.map`.

---

## Controller Config (Final KRaft)

Used in Step 9. No ZooKeeper references.

### controller1.properties (final)
```properties
process.roles=controller
node.id=4

listeners=CONTROLLER://:9093
controller.listener.names=CONTROLLER
listener.security.protocol.map=CONTROLLER:PLAINTEXT
controller.quorum.bootstrap.servers=localhost:9093,localhost:19093,localhost:29093

log.dirs=<BASEDIR>/controllerlogs1
```

### controller2.properties (final)
```properties
process.roles=controller
node.id=5

listeners=CONTROLLER://:19093
controller.listener.names=CONTROLLER
listener.security.protocol.map=CONTROLLER:PLAINTEXT
controller.quorum.bootstrap.servers=localhost:9093,localhost:19093,localhost:29093

log.dirs=<BASEDIR>/controllerlogs2
```

### controller3.properties (final)
```properties
process.roles=controller
node.id=6

listeners=CONTROLLER://:29093
controller.listener.names=CONTROLLER
listener.security.protocol.map=CONTROLLER:PLAINTEXT
controller.quorum.bootstrap.servers=localhost:9093,localhost:19093,localhost:29093

log.dirs=<BASEDIR>/controllerlogs3
```

---

## Broker Config (Migration Phase)

Used in Step 6. Append these properties to the existing broker configs.

```properties
# --- Migration to KRaft ---
inter.broker.protocol.version=3.9
inter.broker.listener.name=PLAINTEXT
zookeeper.metadata.migration.enable=true
controller.listener.names=CONTROLLER
listener.security.protocol.map=PLAINTEXT:PLAINTEXT,CONTROLLER:PLAINTEXT
controller.quorum.bootstrap.servers=localhost:9093,localhost:19093,localhost:29093
```

---

## Broker Config (Final KRaft)

Used in Step 8. Complete replacement of broker configs.

### server1.properties (node.id=1, port 9092)
```properties
node.id=1
process.roles=broker

listeners=PLAINTEXT://:9092
advertised.listeners=PLAINTEXT://localhost:9092
inter.broker.listener.name=PLAINTEXT
controller.listener.names=CONTROLLER
listener.security.protocol.map=PLAINTEXT:PLAINTEXT,CONTROLLER:PLAINTEXT
controller.quorum.bootstrap.servers=localhost:9093,localhost:19093,localhost:29093

num.network.threads=3
num.io.threads=8
socket.send.buffer.bytes=102400
socket.receive.buffer.bytes=102400
socket.request.max.bytes=104857600

log.dirs=<BASEDIR>/serverlogs1
num.partitions=3
num.recovery.threads.per.data.dir=1

offsets.topic.replication.factor=3
transaction.state.log.replication.factor=3
transaction.state.log.min.isr=2
default.replication.factor=3
min.insync.replicas=2

log.retention.hours=168
log.retention.check.interval.ms=300000

group.initial.rebalance.delay.ms=0
```

### server2.properties (node.id=2, port 19092)
Same as server1 but:
- `node.id=2`
- `listeners=PLAINTEXT://:19092`
- `advertised.listeners=PLAINTEXT://localhost:19092`
- `log.dirs=<BASEDIR>/serverlogs2`

### server3.properties (node.id=3, port 29092)
Same as server1 but:
- `node.id=3`
- `listeners=PLAINTEXT://:29092`
- `advertised.listeners=PLAINTEXT://localhost:29092`
- `log.dirs=<BASEDIR>/serverlogs3`

---

## Port Mapping Summary

| Component | Client/Broker Port | Controller Port | node.id |
|-----------|-------------------|-----------------|---------|
| Controller 1 | - | 9093 | 4 |
| Controller 2 | - | 19093 | 5 |
| Controller 3 | - | 29093 | 6 |
| Broker 1 | 9092 | - | 1 |
| Broker 2 | 19092 | - | 2 |
| Broker 3 | 29092 | - | 3 |

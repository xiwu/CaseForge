# Kafka / Debezium / Apicurio Support Project

This is a case working directory for Red Hat Streams for Apache Kafka, Debezium, and Apicurio support cases.

## Product Context
- Products: Streams for Apache Kafka (upstream: Apache Kafka), Debezium, Apicurio Registry
- Key configs: server.properties (Kafka), connect-distributed.properties, connector JSON configs
- Key logs: server.log, kafkaServer.out, connect.log, controller.log
- On OCP: Strimzi operator manages Kafka/KafkaConnect/KafkaMirrorMaker2 CRs

## Common Error Patterns
- LEADER_NOT_AVAILABLE: new topic or leader election in progress
- NOT_ENOUGH_REPLICAS: min.insync.replicas not met
- OFFSET_OUT_OF_RANGE: consumer offset no longer available (check retention)
- ConnectException in Debezium: source DB connection lost, slot issues
- SchemaRegistryException: Apicurio compatibility check failure

## Key Areas to Check
- Kafka: replication factor, min.insync.replicas, log retention, JVM heap
- Debezium: connector status, WAL/binlog position, slot replication, heartbeat
- Apicurio: compatibility rules, serializer/deserializer config
- ZK to KRaft migration: see kafka-zk-to-kraft-migration skill

## Case Directory Structure
Each case: `<case-number>/attachments/` + `notes.md` + `comment-draft.md`

## Workflow
1. Customer files go in `attachments/`
2. Use `/casework` to analyze logs and draft comment
3. Track progress in `notes.md`

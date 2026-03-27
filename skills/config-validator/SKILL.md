---
name: config-validator
description: Validate configuration files for Artemis, Kafka, Debezium, Apicurio, or Camel against known pitfalls and best practices. Use this skill when the user wants to check a config file, validate settings, find config issues, or review a customer's configuration. Also use when the user mentions config check, config review, validate broker.xml, or check server.properties.
user_invocable: true
---

# Config Validator

Validate product configuration files against known pitfalls and best practices. Arguments: $ARGUMENTS

## Workflow

1. **Read the config file(s)** — Read the config files provided by the user or found in the case directory
2. **Identify the product** — Determine which product the config belongs to
3. **Run checks** — Apply the product-specific validation rules below
4. **Report findings** — List issues found with severity and recommended fixes

## Output Format

For each finding:
```
[CRITICAL|WARNING|INFO] <setting or section>
  Current: <current value or "not set">
  Issue: <what's wrong>
  Fix: <recommended value or change>
  Ref: <link to documentation>
```

## Artemis (broker.xml) Checks

### Critical
- `global-max-size` not set → defaults to half of JVM heap, verify this is intended
- `address-setting match` using `#` wildcard without `.` delimiter → won't match as expected
- Mirror `broker-connections` pointing to wrong host/port
- `max-size-bytes` or `max-size-messages` set to -1 on mirror addresses → unbounded paging risk
- HA policy misconfigured (e.g., live-backup without shared-store or replication config)
- `acceptor` binding to localhost in container → not reachable from outside

### Warning
- JVM heap (`-Xmx`) on DR different from Primary in mirroring setup
- `address-full-policy=DROP` or `FAIL` on production queues
- `message-count-scan-period` set to 0 (disables message count updates)
- Missing `dead-letter-address` or `expiry-address` in address-settings
- `journal-type` not set to ASYNCIO on Linux (performance impact)

### Info
- `persistence-enabled=false` (acceptable for dev, not for production)
- Default `page-size-bytes` of 10MB may be too small for high-throughput
- `security-enabled=false` in production

## Kafka (server.properties) Checks

### Critical
- `min.insync.replicas` >= `replication.factor` → producers with acks=all will always fail
- `log.dirs` pointing to non-existent or same directory as OS
- `listeners` binding to localhost in container
- `inter.broker.listener.name` not matching any listener in `listener.security.protocol.map`

### Warning
- `default.replication.factor=1` in production (no redundancy)
- `log.retention.hours` too low (data loss risk) or too high (disk pressure)
- `num.partitions=1` default (limits parallelism)
- `offsets.topic.replication.factor=1` in multi-broker cluster
- Missing `metric.reporters` for monitoring

### Info
- `auto.create.topics.enable=true` (can cause topic sprawl)
- `delete.topic.enable=false` (topics can't be deleted)

## Debezium (connector JSON) Checks

### Critical
- Missing `database.hostname` or `database.port`
- `slot.name` reused across connectors (PostgreSQL slot conflict)
- `plugin.name` not matching database setup (pgoutput vs decoderbufs)

### Warning
- Missing `heartbeat.interval.ms` (can cause WAL bloat on PostgreSQL)
- `snapshot.mode=initial` on large databases without considering impact
- Missing `signal.data.collection` (can't send signals to connector)
- `max.batch.size` or `max.queue.size` at defaults for high-throughput sources

### Info
- `tombstones.on.delete=false` (compacted topics won't remove deletes)
- `decimal.handling.mode` not set (defaults may cause precision issues)

## Apicurio (application.properties / env vars) Checks

### Critical
- Storage backend misconfigured (SQL URL invalid, Kafka bootstrap missing)
- `REGISTRY_AUTH_ENABLED=true` without Keycloak URL configured

### Warning
- No compatibility rule set (global or per-artifact)
- `REGISTRY_LOG_LEVEL` not set (defaults may hide errors)
- Missing liveness/readiness probe config for OCP deployments

### Info
- In-memory storage used in production (data loss on restart)
- CORS not configured for browser-based clients

## Camel (application.properties / application.yml) Checks

### Warning
- Missing error handler or dead letter channel on routes
- `camel.springboot.main-run-controller=false` (app exits immediately)
- Thread pool sizes at defaults for high-concurrency routes
- Missing health check endpoint for OCP deployments

### Info
- `camel.component.*.lazy-start-producer=false` (eager connection on startup)
- DEBUG logging enabled in production

## Cross-reference with Logs

When both config files and logs are available:
- Verify config values are actually applied at runtime (check startup log for effective settings)
- Compare configured vs. runtime values (e.g., Artemis `maxSize` in paging log vs. `max-size-messages` in broker.xml)
- Check for config parse warnings in startup logs

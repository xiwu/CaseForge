---
name: log-parser
description: Parse and analyze product-specific log files for Artemis, Kafka, Debezium, Apicurio, or Camel. Use this skill when the user wants to parse logs, find errors in logs, analyze log patterns, or extract key events from log files. Also use when the user mentions log analysis, parse logs, error extraction, or log timeline.
user_invocable: true
---

# Log Parser

Parse product-specific log files and extract key events, errors, and patterns. Arguments: $ARGUMENTS

## Workflow

1. **Read log files** — Read all log files in the specified directory or current case directory
2. **Identify the product** — Detect which product generated the logs based on log format and content
3. **Extract key events** — Find errors, warnings, state transitions, and notable events
4. **Build timeline** — Organize findings chronologically
5. **Summarize** — Present findings grouped by severity and category

## Output Format

```
## Log Analysis: [filename]
- Product: [detected product and version]
- Time range: [first timestamp] to [last timestamp]
- Total errors: [count] | Warnings: [count]

### Critical Events
[timestamp] [event description]
  [log line]

### Error Summary (grouped by type)
| Error | Count | First seen | Last seen |
|-------|-------|------------|-----------|
| [error type] | [N] | [time] | [time] |

### Timeline
- [time range] — [what happened]
- [time range] — [what happened]

### Recommendations
- [actionable suggestion based on findings]
```

## Product-Specific Log Patterns

### Artemis
**Log files**: `artemis.log`, `audit.log`
**Log format**: `yyyy-MM-dd HH:mm:ss,SSS LEVEL [logger] AMQxxxxxx: message`

Key error codes:
| Code | Meaning | Action |
|------|---------|--------|
| AMQ222038 | Starting paging | Check global-max-size, address-setting max-size |
| AMQ222039 | Stopping paging | Paging resolved, note duration |
| AMQ224037 | Critical IO error | Check disk space, permissions |
| AMQ229014 | Connection closed | Client disconnect, check network |
| AMQ222167 | Bridge stopping | Mirror/cluster connection lost |
| AMQ224097 | Disk full | Immediate action needed |
| AMQ222061 | Message expired | Check expiry-address config |
| AMQ221007 | Server started | Broker startup, note version |
| AMQ221001 | Server shutdown | Broker stop, check if graceful |
| AMQ222188 | Slow consumer | Consumer can't keep up, check prefetch |

Key patterns to detect:
- Paging cycles (AMQ222038 → AMQ222039): duration and frequency
- Mirror connection flapping (AMQ222167 repeated)
- OOM indicators: `java.lang.OutOfMemoryError` or GC pressure
- Split-brain in HA: both nodes claiming live

### Kafka
**Log files**: `server.log`, `kafkaServer.out`, `controller.log`, `state-change.log`
**Log format**: `[yyyy-MM-dd HH:mm:ss,SSS] LEVEL [logger] message (kafka.server.xxx)`

Key patterns:
| Pattern | Meaning | Action |
|---------|---------|--------|
| `LEADER_NOT_AVAILABLE` | Partition leader missing | Check broker health |
| `NOT_ENOUGH_REPLICAS` | ISR below min.insync.replicas | Check broker connectivity |
| `UnknownTopicOrPartition` | Topic doesn't exist | Check auto.create.topics |
| `GroupCoordinatorNotAvailable` | Consumer group issues | Check offsets topic |
| `RequestTimedOut` | Broker overloaded or network | Check load and network |
| `LogDirFailure` | Disk issue on log directory | Check disk health |
| `ControllerMovedException` | Controller failover | Check cluster stability |
| `ISR shrink/expand` | Replica falling behind/catching up | Monitor replication lag |

KRaft-specific:
| Pattern | Meaning |
|---------|---------|
| `PRE_MIGRATION` | KRaft controllers ready, waiting for brokers |
| `DUAL_WRITE` | Migration in progress, writing to both ZK and KRaft |
| `POST_MIGRATION` | Migration complete |
| `Completed migration of metadata` | ZK to KRaft migration done |

### Debezium
**Log files**: `connect.log`, connector-specific logs
**Log format**: `[yyyy-MM-dd HH:mm:ss,SSS] LEVEL [connector-name|task-N] message`

Key patterns:
| Pattern | Meaning | Action |
|---------|---------|--------|
| `Snapshot completed` | Initial snapshot done | Normal operation |
| `Streaming is starting` | Switched to CDC mode | Normal |
| `No maximum LSN recorded` | PostgreSQL WAL issue | Check replication slot |
| `Connection to database lost` | Source DB unreachable | Check DB connectivity |
| `Replication slot .* is active` | Slot conflict | Another process using slot |
| `WAL logs are not available` | WAL retention too low | Increase wal_keep_size |
| `Encountered change event for table .* which is not included` | Table filter mismatch | Check include/exclude list |
| `ERROR WorkerSinkTask` | Sink connector failure | Check target system |

### Apicurio
**Log files**: Quarkus application log
**Log format**: `yyyy-MM-dd HH:mm:ss,SSS LEVEL [io.apicurio.xxx] message`

Key patterns:
| Pattern | Meaning | Action |
|---------|---------|--------|
| `RuleViolationException` | Schema compatibility violation | Check compatibility rules |
| `ArtifactNotFoundException` | Missing artifact | Check artifact ID/group |
| `StorageException` | Backend storage error | Check DB/Kafka connectivity |
| `RegistryException` | General registry error | Check full stack trace |

### Camel
**Log files**: Application log (Quarkus or Spring Boot format)
**Log format**: varies by runtime

Key patterns:
| Pattern | Meaning | Action |
|---------|---------|--------|
| `NoSuchEndpointException` | Missing component | Check dependencies in pom.xml |
| `DirectConsumerNotAvailableException` | Direct endpoint not ready | Check route startup order |
| `RedeliveryExhausted` | Max retries exceeded | Check error handler config |
| `FailedToStartRoute` | Route won't start | Check endpoint URI and config |
| `Exchange failed` | Message processing error | Check exception in exchange |

### OpenShift / Kubernetes
When analyzing OCP/K8s logs (from `oc logs`, events, or must-gather):

Key patterns:
| Pattern | Meaning | Action |
|---------|---------|--------|
| `CrashLoopBackOff` | Pod repeatedly crashing | Check container logs |
| `OOMKilled` | Container exceeded memory limit | Increase memory limit |
| `Evicted` | Node pressure | Check node resources |
| `ImagePullBackOff` | Can't pull container image | Check image reference and pull secret |
| `Readiness probe failed` | App not ready | Check health endpoint |
| `PersistentVolumeClaim not bound` | Storage issue | Check PV availability |

## Analysis Guidelines

- Count error occurrences to show severity — "5 occurrences" vs "500 occurrences" changes the urgency
- Note error transitions — e.g., DNS errors changing to timeout errors indicates different failure phase
- Identify the chronological progression of the issue
- Distinguish between transient errors (self-resolve) and persistent errors (lasting hours)
- Always note the time range covered and product version if visible
- Compare metrics across time periods to show degradation
- Cross-reference with config files when available (use /config-validator)

# Artemis / AMQ Broker Support Project

This is a case working directory for Red Hat AMQ Broker (Apache Artemis) support cases.

## Product Context
- Product: Red Hat AMQ Broker (upstream: Apache ActiveMQ Artemis)
- Key configs: broker.xml, bootstrap.xml, artemis.profile (JVM args)
- Key logs: artemis.log, audit.log
- On OCP: AMQ Broker Operator manages ActiveMQArtemis CRs

## Common Error Codes
- AMQ222038: Starting paging on address (check global-max-size, address-setting max-size-bytes)
- AMQ222039: Stopping paging on address
- AMQ224037: Critical IO error (disk full or permissions)
- AMQ229014: Closed connection (client disconnect or network issue)
- AMQ222167: Bridge is stopping (mirror connection lost)

## Key Areas to Check
- JVM heap (-Xmx) vs global-max-size (should be ~50% of heap)
- address-setting wildcard matching (exact name vs # wildcard)
- Mirror broker-connections config (AMQP connection URI, mirror element)
- HA policy (live-backup vs shared-store vs replication)
- Acceptor/connector protocol settings

## Case Directory Structure
Each case: `<case-number>/attachments/` + `notes.md` + `comment-draft.md`

## Workflow
1. Customer files go in `attachments/`
2. Use `/casework` to analyze logs and draft comment
3. Track progress in `notes.md`

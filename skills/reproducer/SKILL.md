---
name: reproducer
description: Set up a local reproducer environment for a support case. Use this skill when the user wants to reproduce a customer issue, create a test environment, set up a local cluster, or build a reproducer. Also use when the user mentions reproducer, test setup, local env, docker-compose for testing, or simulate an issue.
user_invocable: true
---

# Reproducer Setup

Set up a local environment to reproduce a customer issue. Arguments: $ARGUMENTS

## Workflow

1. **Understand the issue** — Read `notes.md` or the user's description to understand what needs to be reproduced
2. **Select the base template** — Copy the appropriate reproducer template from the product's `templates/reproducer/` directory
3. **Customize the environment** — Modify configs to match the customer's setup (versions, topology, settings)
4. **Create test scripts** — Write scripts to trigger the issue (produce messages, create connectors, send requests)
5. **Document the steps** — Add a `README.md` in the reproducer directory explaining how to run it

## Product Templates

Templates are in `~/work/cases/<product>/templates/reproducer/`:

- **artemis**: 2-broker mirroring (docker-compose + broker XMLs)
- **kafka**: 3-broker Kafka + Debezium + PostgreSQL (docker-compose + connector JSON)
- **apicurio**: Apicurio Registry + PostgreSQL (docker-compose)
- **camel**: Quarkus or Spring Boot project skeleton (pom.xml + Route.java)

## Customization Guidelines

### Artemis
- Match the customer's Artemis/AMQ version in the docker image tag
- Replicate their address-settings, broker-connections, and HA policy
- Set JVM heap (-Xmx) and global-max-size to match their environment
- For OCP cases, consider using the AMQ Broker Operator with a CR instead of docker-compose

### Kafka
- Match broker count, replication factor, and partition count
- For Debezium: match connector class, source DB type, and key connector properties
- For consumer issues: create test producers and consumers with matching group/offset settings
- For KRaft mode: adjust docker-compose to remove ZooKeeper and use KRaft controllers

### Apicurio
- Match storage backend (SQL vs Kafkasql)
- Configure compatibility rules to match customer's setup
- Set up client serializers/deserializers if testing client-side issues

### Camel
- Match runtime (Quarkus vs Spring Boot) and Camel version
- Add the same Camel components as the customer's route
- Replicate the route definition (Java DSL / XML / YAML)
- For Camel K: use the kamel CLI instead of docker-compose

## Output

The reproducer directory should contain:
- `docker-compose.yml` or project files ready to run
- Customized config files matching the customer's environment
- `test.sh` or equivalent script to trigger the issue
- `README.md` with setup and run instructions

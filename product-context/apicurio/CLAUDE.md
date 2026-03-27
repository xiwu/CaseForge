# Apicurio Registry / Studio Support Project

This is a case working directory for Red Hat build of Apicurio Registry and Apicurio Studio support cases.

## Product Context
- Products: Apicurio Registry (schema registry), Apicurio Studio (API design)
- Storage backends: SQL (PostgreSQL), Kafkasql (Kafka + embedded H2), in-memory
- Key configs: application.properties, env vars (REGISTRY_*)
- Key logs: application server log (Quarkus-based)
- On OCP: deployed via Operator or direct deployment

## Common Error Patterns
- RuleViolationException: schema compatibility check failed (BACKWARD, FORWARD, FULL)
- ArtifactNotFoundException: artifact ID or group not found in registry
- StorageException: database connection issues or Kafka storage errors
- SerializationException on client side: wrong serializer config or registry URL
- DownloadException: content download failed (large schemas, timeouts)

## Key Areas to Check
- Storage backend config and health (DB connection pool, Kafka topic)
- Compatibility rules (global vs per-artifact, rule type)
- Client config: schema.registry.url, apicurio.registry.url, serializer/deserializer classes
- Auth/RBAC config if Keycloak is in use
- Import/export issues (large registries, migration between versions)
- Content canonicalization (Avro, Protobuf, JSON Schema, OpenAPI)

## Case Directory Structure
Each case: `<case-number>/attachments/` + `notes.md` + `comment-draft.md`

## Workflow
1. Customer files go in `attachments/`
2. Use `/casework` to analyze logs and draft comment
3. Track progress in `notes.md`

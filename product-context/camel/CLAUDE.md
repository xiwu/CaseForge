# Camel / Fuse Support Project

This is a case working directory for Red Hat build of Apache Camel and Fuse support cases.

## Product Context
- Products: Red Hat build of Apache Camel (Quarkus & Spring Boot), Red Hat Fuse
- Runtimes: Camel on Quarkus, Camel on Spring Boot, Fuse on Karaf (legacy)
- Route definitions: Java DSL, XML DSL, YAML DSL
- On OCP: Camel K operator for serverless integration

## Common Error Patterns
- NoSuchEndpointException: component not on classpath or URI typo
- DirectConsumerNotAvailableException: direct endpoint not started yet
- RedeliveryExhausted: error handler gave up after max retries
- TypeConversionException: body/header type mismatch in route
- HTTP 4xx/5xx in REST or HTTP components: endpoint issues

## Key Areas to Check
- Component dependencies in pom.xml (missing starters)
- Route error handling (onException, errorHandler, deadLetterChannel)
- Thread pool / concurrency settings (especially with seda/direct-vm)
- Data format / type converter configuration
- Quarkus native build issues (reflection config, GraalVM limitations)
- Spring Boot auto-configuration conflicts

## Case Directory Structure
Each case: `<case-number>/attachments/` + `notes.md` + `comment-draft.md`

## Workflow
1. Customer files go in `attachments/`
2. Use `/casework` to analyze logs and draft comment
3. Track progress in `notes.md`

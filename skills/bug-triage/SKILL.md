---
name: bug-triage
description: Investigate whether an issue is a known bug by searching upstream JIRAs, GitHub issues, and documentation. Use this skill when the user wants to check for known bugs, search JIRA, find upstream issues, or determine if an issue needs a new bug report. Also use when the user mentions bug search, JIRA search, known issue, upstream bug, or regression.
user_invocable: true
---

# Bug Triage

Investigate whether an issue is a known bug or needs a new bug report. Arguments: $ARGUMENTS

## Workflow

1. **Understand the issue** — Read case notes or the user's description to identify the error message, behavior, and affected version
2. **Search for known issues** — Search upstream JIRAs and GitHub issues using the approach below
3. **Analyze findings** — Determine if any match describes the same issue
4. **Report results** — Summarize findings with links and recommendations

## Search Strategy

Search in this order, stopping when a match is found:

### Step 1: Error message search
- Web search the exact error message or error code (e.g., `AMQ222038`, `LEADER_NOT_AVAILABLE`)
- Include the product name in the search: `"AMQ222038" site:issues.apache.org` or `"AMQ222038" JIRA`

### Step 2: JIRA project search
Use the appropriate upstream JIRA:
- **Artemis**: `site:issues.apache.org/jira/browse/ARTEMIS` or Apache JIRA project ARTEMIS
- **Kafka**: `site:issues.apache.org/jira/browse/KAFKA` or Apache JIRA project KAFKA
- **Debezium**: `site:issues.redhat.com/browse/DBZ` or `site:github.com/debezium/debezium/issues`
- **Apicurio**: `site:github.com/Apicurio/apicurio-registry/issues`
- **Camel**: `site:issues.apache.org/jira/browse/CAMEL` or Apache JIRA project CAMEL
- **Red Hat**: `site:issues.redhat.com/browse/ENTMQBR` (AMQ Broker) or `ENTMQST` (Streams)

### Step 3: Source code search
- If no JIRA found, search the upstream source code for the error message or relevant method
- Check git blame/log for recent changes in that area
- Check if behavior changed between versions (regression)

### Step 4: Documentation check
- Search Red Hat documentation and upstream docs for the behavior
- Determine if it's "working as designed" vs. actual bug

## Output Format

```
## Bug Triage: [brief issue description]

### Search Results
- [JIRA/Issue link] — [title] — [status: Open/Resolved/Won't Fix] — [affected versions]
- ...

### Assessment
- [ ] Known bug with fix available (version X.Y.Z)
- [ ] Known bug, not yet fixed
- [ ] Not a bug — expected behavior (link to docs)
- [ ] New bug — needs report

### Recommendation
[What to tell the customer: upgrade to version X, apply workaround Y, or file a new bug]

### If new bug report needed:
- Suggested JIRA project: [project]
- Suggested summary: [one-line title]
- Affected version: [version]
- Steps to reproduce: [from case investigation]
```

## Guidelines

- Always include direct links to JIRAs or GitHub issues
- Note the fix version if the bug is resolved — this tells the customer which version to upgrade to
- If it's a regression, identify which commit or version introduced it
- If multiple JIRAs relate to the issue, list all of them with relevance notes
- Check if a Red Hat backport exists (ENTMQBR, ENTMQST JIRAs) separate from upstream

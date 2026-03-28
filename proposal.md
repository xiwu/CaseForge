# CaseForge -- Hackathon Proposal

**Team Name/Alias:** CaseForge
**Team Members:** Xiaohui Wu, Zhuo Tan, Fei Yang
**Team Lead / Primary Contact:** Xiaohui Wu -- xiwu@redhat.com
**Agent/Solution Name:** CaseForge -- AI-Powered Support Case Engineering Agent

---

## Problem Statement

GSS engineers spend **2-4 hours per case** on mechanical tasks -- log scanning, config cross-referencing, JIRA searching -- rather than engineering judgment. Product-specific knowledge (error codes, config pitfalls, migration gotchas) lives in individual engineers' heads and is lost during role transitions. KCS articles are frequently skipped due to time pressure, so solutions are not captured for reuse.

## Current Workflow & Pain Points

1. Manually create case directory, download attachments from portal, extract and organize files
2. Parse logs in a text editor -- requires memorizing dozens of product-specific error codes
3. Validate configs against documentation and pitfalls from memory -- error-prone, easy to miss subtle issues
4. Search scattered upstream trackers (Apache JIRA, GitHub, Red Hat JIRA) for known bugs
5. Cross-reference findings, draft customer comment, optionally write KCS (often skipped)
6. If bug confirmed, manually write JIRA description; if needed, build reproducer from scratch
7. Reactively check portal for new comments -- updates can sit unnoticed for hours

**Core problems:** Time-intensive, expertise-dependent, knowledge-siloed, reactive.

## Proposed Agentic AI Solution

CaseForge is built on **Claude Code** with **7 custom skills** and **2 commands** that chain into an end-to-end pipeline:

| Stage | Skill/Command | What It Does |
|---|---|---|
| 1. Init & Download | `/case-init` | Creates case dir, auto-downloads attachments from portal, extracts archives, triggers analysis |
| 2. Log Analysis | `log-parser` | Parses logs with encoded error code knowledge across 6 products (Artemis, Kafka, Debezium, Apicurio, Camel, OpenShift). Outputs structured timeline |
| 3. Config Validation | `config-validator` | Checks configs against 20+ known pitfalls per product, rated CRITICAL/WARNING/INFO |
| 4. Bug Triage | `bug-triage` | 4-step search: error msg -> JIRA -> source code -> docs. Returns matches with fix versions |
| 5. Response Draft | `casework` | Synthesizes all findings into a professional customer comment with log evidence and actionable suggestions |
| 6. Knowledge Capture | `/kcs` | Drafts KCS articles in Red Hat standard format from resolved case context |
| 7. Reproducer | `reproducer` | Generates docker-compose + configs + test scripts matching customer's topology |
| 8. JIRA/RFE Filing | `bug-triage` + `reproducer` | Generates complete JIRA descriptions with steps to reproduce, stack traces, and workarounds |
| 9. Case Monitoring | `case-monitor` + `/loop` | Polls portal every 10 min for new comments/attachments, auto-downloads and triggers casework |

**Additional:** `kafka-zk-to-kraft-migration` skill encodes a complete 10-step ZK-to-KRaft migration runbook with config templates and production-tested gotchas.

**Team Sharing:** Skills are plain markdown files shared via Git. Each engineer contributes product expertise; the whole team benefits. New members clone the repo and immediately access collective knowledge.

## Tools Used

Claude Code (Anthropic Claude), Custom Skills/Commands framework, Docker Compose, Bash, Web Search/Fetch (Apache JIRA, GitHub, Red Hat JIRA), Red Hat support portal API, upstream source repos, offline Red Hat documentation cache.

## Expected Impact

| Metric | Before | After | Improvement |
|---|---|---|---|
| Time to first draft comment | 2-4 hours | 15-30 min | **75-85% reduction** |
| KCS articles / month | 2-3 | 8-12 | **3-5x increase** |
| Reproducer setup | 30-60 min | 5 min | **80-90% reduction** |
| JIRA/RFE filing | 30-60 min | 5-10 min | **80% reduction** |
| Case update response | Hours (manual check) | Minutes (auto-detect) | **Near-real-time** |
| New engineer onboarding | Months | Immediate (encoded knowledge) | **Dramatically faster** |

**~10-15 hours saved per week** per engineer, with compounding value as the knowledge base grows.

## Architecture Diagram

```mermaid
flowchart TD
    A["Customer Case Number"] --> B["/case-init\nAuto-download attachments\nExtract & organize"]
    B --> C["log-parser\nStructured timeline + error summary\n(Artemis | Kafka | Debezium | Apicurio | Camel | OCP)"]
    C --> D["config-validator\nCRITICAL / WARNING / INFO findings\n20+ checks per product"]
    D --> E["bug-triage\n4-step search: error msg → JIRA → source → docs"]
    E --> F["casework\nProfessional customer comment draft\nNumbered findings + log evidence"]

    F --> G["/kcs\nKCS Article"]
    F --> H["reproducer\nLocal environment\ndocker-compose + configs"]
    F --> I["JIRA/RFE Filing\nBug report with\nsteps to reproduce"]
    F --> J["zk-to-kraft\nMigration runbook\nconfig templates + gotchas"]

    K["case-monitor + /loop 10m\nContinuous portal polling"] -.->|new comments\nnew attachments| B

    L["Team Skill Sharing via Git"] -.->|shared expertise| C
    L -.->|shared expertise| D
    L -.->|shared expertise| E
    L -.->|shared expertise| F

    style A fill:#e74c3c,color:#fff
    style B fill:#3498db,color:#fff
    style C fill:#2ecc71,color:#fff
    style D fill:#2ecc71,color:#fff
    style E fill:#2ecc71,color:#fff
    style F fill:#2ecc71,color:#fff
    style G fill:#f39c12,color:#fff
    style H fill:#f39c12,color:#fff
    style I fill:#f39c12,color:#fff
    style J fill:#f39c12,color:#fff
    style K fill:#9b59b6,color:#fff
    style L fill:#1abc9c,color:#fff
```

## Link to Demo

[To be provided]

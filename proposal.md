# CaseForge -- Hackathon Proposal

**Team Name/Alias:** CaseForge

**Team Members:** [Xiaohui Wu], [Zhuo Tan], [Fei Yang]

**Team Lead / Primary Contact:** [Xiaohui Wu] -- [xiwu@redhat.com]

**Agent/Solution Name:** CaseForge -- AI-Powered Support Case Engineering Agent

---

## Problem Statement

Red Hat Global Support Services engineers handle complex support cases across Many products, like RHEL, OCP, EAP, AMQ Broker (Artemis), Streams for Apache Kafka, Debezium, Apicurio Registry, and Apache Camel. Each case requires a repeatable but expertise-heavy workflow: parsing product-specific logs (each with unique error code vocabularies), validating configurations against known pitfalls, searching upstream JIRAs and GitHub for known bugs, drafting professional customer-facing responses, and capturing solutions as reusable KCS articles.

A single case investigation typically requires **2-4 hours of senior engineer time**, much of which is spent on mechanical tasks -- log scanning, config cross-referencing, JIRA searching -- rather than the core engineering judgment that actually resolves the issue. Meanwhile, the deep product knowledge needed to do this work effectively (which Artemis error codes indicate paging vs. disk failure, which Kafka configuration combinations cause ISR shrinkage, which Debezium connector properties prevent WAL bloat) **lives primarily in individual engineers' heads** and is lost when they move to other roles.

---

## Current Workflow

1. Receive case assignment; manually create a working directory for the case
2. Download customer attachments (logs, configs, must-gather bundles) from the support portal
3. Extract archives, identify which files are relevant among dozens of uploaded files
4. Open log files in a text editor, search for ERROR/WARN patterns, manually build a timeline of events
5. Open configuration files, check settings against product documentation and known pitfalls from memory
6. Search upstream JIRA projects (Apache ARTEMIS, KAFKA, Debezium DBZ) and Red Hat JIRA for known issues matching the symptoms
7. Cross-reference findings across multiple log files and configs to identify root cause
8. Draft a customer-facing case comment following Red Hat GSS style guidelines
9. After resolution, optionally write a KCS article (often skipped due to time pressure)
10. If needed, build a local reproducer environment from scratch to verify the fix
11. If a product bug is confirmed, manually write a JIRA description with environment details, steps to reproduce, expected vs. actual results, stack traces, and workarounds -- then file it upstream as a bug report or RFE

---

## Current Workflow Pain Points

- **Time-intensive log analysis**: Parsing product-specific logs requires memorizing dozens of error codes and their meanings (e.g., AMQ222038 = paging start, AMQ224037 = critical IO error). A single Artemis log file can contain thousands of entries; identifying the 5-10 that matter requires pattern recognition that takes years to develop.

- **Configuration validation is error-prone**: Subtle misconfigurations (e.g., Artemis wildcard `#` without `.` delimiter, Kafka `min.insync.replicas >= replication.factor`) cause production outages but are easy to miss during manual review. Each product has its own set of non-obvious pitfalls.

- **Bug search is scattered across multiple systems**: Known issues live across Apache JIRA (ARTEMIS, KAFKA, CAMEL projects), GitHub (Debezium, Apicurio), and Red Hat JIRA (ENTMQBR, ENTMQST). Searching all sources for every case is tedious but necessary to avoid duplicate investigation.

- **Knowledge loss**: Solutions to complex cases live in case comments that are hard to search. KCS articles are the formal knowledge capture mechanism but are frequently skipped due to time pressure, meaning the next engineer who encounters the same issue starts from scratch.

- **Reproducer setup is repetitive**: Building docker-compose environments with the right product versions, config files, and test scripts is mechanical work that follows the same patterns per product, yet takes 30-60 minutes each time.

- **Inconsistent response quality**: Without standardized templates and encoded product expertise, response quality varies by engineer experience level.

- **Manual attachment download**: Engineers must navigate the support portal, find the right case, download attachments one by one, and organize them into the correct local directory. This is repetitive busywork that interrupts the investigation flow.

- **Reactive case monitoring**: Engineers must manually check the support portal for new customer comments or attachments. Updates can sit unnoticed for hours, increasing response time. There is no automated notification-to-analysis pipeline -- even after noticing an update, the engineer must repeat the full analysis cycle manually.

- **JIRA/RFE filing is tedious and often delayed**: When a product bug is confirmed during case investigation, writing a proper JIRA description requires assembling environment details, exact reproduction steps, expected vs. actual results, stack traces, and workarounds into a structured format. This is time-consuming and often deferred, delaying the fix reaching upstream.

- **Knowledge silos across the team**: Each engineer builds their own mental model of error codes, config pitfalls, and troubleshooting patterns. There is no easy way to share this expertise with teammates, so the team's collective knowledge is fragmented rather than compounding.

---

## Proposed Agentic AI Solution

CaseForge is an agentic AI system built on **Claude Code** that transforms support case investigation from a manual, expertise-dependent process into a structured, AI-augmented pipeline. It consists of **7 custom skills** and **2 custom commands** that chain together as an end-to-end workflow:

### Stage 1 -- Case Initialization & Attachment Download (`/case-init` command)
Creates a structured case directory with metadata templates, **automatically downloads customer attachments** (logs, configs, must-gather bundles) from the Red Hat support portal, extracts archives, organizes files by type, and triggers initial analysis. This eliminates the manual steps of navigating the portal, downloading files, and organizing them into the correct directory -- the engineer simply provides the case number and product, and CaseForge handles the rest.

### Stage 2 -- Log Analysis (`log-parser` skill)
Parses product-specific logs using an encoded knowledge base of error codes and patterns across 6 products (Artemis, Kafka, Debezium, Apicurio, Camel, OpenShift). Outputs a structured timeline with error counts, severity grouping, and chronological event progression. The skill knows, for example, that AMQ222038 followed by AMQ222039 represents a paging cycle and reports its duration, or that Kafka ISR shrinkage events must be correlated across all broker logs to determine the true incident timeline.

### Stage 3 -- Configuration Validation (`config-validator` skill)
Checks customer configurations (broker.xml, server.properties, connector JSON, application.properties) against a curated database of known pitfalls rated by severity (CRITICAL / WARNING / INFO). Includes **20+ checks per product** covering issues that cause production outages. Cross-references config values against runtime logs when both are available.

### Stage 4 -- Bug Triage (`bug-triage` skill)
Executes a **4-step search strategy** -- error message search, JIRA project search, source code search, documentation check -- across all relevant upstream and Red Hat issue trackers. Returns matched issues with fix versions and upgrade recommendations.

### Stage 5 -- Response Drafting (`casework` skill)
Synthesizes findings from all previous stages into a professional customer-facing case comment. Includes numbered findings with log evidence, specific actionable suggestions with exact configuration values, and targeted follow-up questions. Follows an established, consistent communication style.

### Stage 6 -- Knowledge Capture (`kcs-writer` skill + `/kcs` command)
Drafts KCS articles in Red Hat standard format (Title, Issue, Environment, Resolution, Root Cause, Diagnostic Steps) directly from the resolved case context. This closes the knowledge loop that is currently broken by time pressure -- every resolved case can now produce a knowledge article with minimal extra effort.

### Stage 7 -- Reproducer Generation (`reproducer` skill)
Generates ready-to-run local environments (docker-compose + customized configs + test scripts + README) from product-specific templates, tailored to match the customer's exact topology and versions. Supports Artemis mirroring, Kafka+Debezium+PostgreSQL, Apicurio Registry, and Camel (Quarkus/Spring Boot).

### Stage 8 -- JIRA / RFE Filing (`bug-triage` + `reproducer` skills)
When a product bug is confirmed during investigation, CaseForge generates a complete, ready-to-file JIRA description including: title, environment details, exact steps to reproduce, expected vs. actual results, full stack traces, and documented workarounds. This was proven on real case 04389788, where CaseForge reproduced an Apicurio Registry 3.1.6 MySQL import bug locally using the `reproducer` skill, confirmed the root cause (missing SQL parameter binding), and generated a structured JIRA description -- all within a single session. This closes the loop from customer issue to upstream bug report, ensuring product defects reach engineering teams faster.

### Stage 9 -- Case Monitoring (`case-monitor` skill + `/loop`)
Continuously monitors active cases for new customer comments and attachments. Designed as a **skill + `/loop` combination**:

- **`case-monitor` skill** performs a single monitoring pass:
  1. Queries the Red Hat support portal API for all tracked cases
  2. Compares update timestamps against a local state file to detect new comments or new attachments since the last check
  3. If new attachments are found: automatically downloads, extracts, and organizes them into the case directory
  4. If new comments are found: saves them to case notes and highlights key information (customer questions, new symptoms, environment changes)
  5. Auto-triggers `casework` to analyze the new content and draft an updated response
  6. Updates the state file with the latest timestamps

- **`/loop 10m /case-monitor`** invokes the skill on a recurring interval (e.g., every 10 minutes), providing near-real-time monitoring without building a separate daemon or service

This transforms case management from a reactive "check the portal manually" pattern into a proactive flow where the engineer is automatically notified of updates with a draft response ready to review.

### Specialized: Migration Runbook (`kafka-zk-to-kraft-migration` skill)
A complete 10-step ZooKeeper-to-KRaft migration guide with config templates, management scripts, and 4 documented "gotchas" discovered during real production migrations -- demonstrating how deep domain expertise can be encoded as an executable skill.

### Team Skill Sharing
CaseForge skills are designed to be **shared across the team**. Each skill is a standalone SKILL.md file that encodes domain expertise in a portable, version-controllable format. Team members can:
- **Share skills via Git** -- skills are plain markdown files that can be committed to a shared repository, enabling the entire team to benefit from any individual's encoded knowledge
- **Contribute product-specific expertise** -- each engineer can author or refine skills for their specialty area (e.g., one engineer deepens Artemis knowledge, another adds Kafka patterns), and the whole team gets the combined expertise
- **Onboard instantly** -- new team members clone the shared skill repository and immediately have access to the collective knowledge of the team, dramatically reducing ramp-up time
- **Customize per product team** -- teams supporting different product families can maintain their own skill sets while sharing common skills (casework, bug-triage) across the organization

### Supporting Infrastructure
- **Product CLAUDE.md files** with error codes, common pitfalls, and case workflow conventions per product
- **Offline documentation cache** (`download-rh-docs.sh`) for air-gapped or latency-sensitive environments
- **Upstream source repositories** cloned locally for code-level investigation during bug triage
- **Shared skill repository** for team-wide distribution of skills and commands

---

## Tools Used

| Tool / Technology | Purpose |
|---|---|
| **Claude Code (Anthropic Claude)** | AI platform powering all skills and commands |
| **Custom Skills Framework** | 7 SKILL.md files defining structured workflows with product-specific knowledge bases |
| **Custom Commands Framework** | 2 command definitions for case initialization and KCS authoring |
| **Bash scripting** | Case directory management, documentation caching, reproducer orchestration |
| **Docker Compose** | Reproducer environment templates (Artemis, Kafka+Debezium, Apicurio, Camel) |
| **Web Search / WebFetch** | Bug search across Apache JIRA, GitHub Issues, Red Hat JIRA |
| **Upstream source repos** | Apache Artemis, Kafka, Camel, Debezium cloned for code-level investigation |
| **Claude Code `/loop`** | Recurring skill invocation for continuous case monitoring |
| **Red Hat support portal API** | Automated case attachment download and update detection |
| **Red Hat documentation** | Offline-cached product docs with cross-reference link rewriting |

---

## Expected Impact

| Metric | Before CaseForge | With CaseForge | Improvement |
|---|---|---|---|
| Time from attachment to first draft comment | 2-4 hours | 15-30 minutes | **75-85% reduction** |
| Configuration issues missed per case | 1-2 (human oversight) | Near zero (systematic checks) | Fewer customer back-and-forth cycles |
| KCS articles written per month | 2-3 (skipped due to time pressure) | 8-12 (automated draft from every resolved case) | **3-5x increase** in knowledge capture |
| Reproducer setup time | 30-60 minutes | 5 minutes (template + customization) | **80-90% reduction** |
| Known-bug identification | Manual search, sometimes missed | Systematic 4-step search | Faster escalation, fewer duplicate investigations |
| JIRA/RFE filing time | 30-60 min to write description + reproduce | 5-10 min (auto-generated from case context + reproducer) | **80% reduction**, more bugs filed upstream |
| Onboarding time for new engineers | Months to learn error codes and pitfalls | Immediate access to encoded knowledge | Accelerated ramp-up |
| Response consistency | Variable by engineer experience | Standardized structure and style | Uniform customer experience |
| Team knowledge sharing | Siloed in individuals' heads | Shared skill repo, all engineers benefit | **Compounding team expertise** |
| Case setup (init + download) | 5-10 min (portal navigation + manual download) | Automated with `/case-init` | **Near-zero manual effort** |
| Case update response time | Hours (manual portal checking) | Minutes (`/loop` auto-detects + drafts response) | **Proactive, near-real-time** |

**Estimated overall: ~10-15 hours saved per week** for a single engineer handling 5-8 cases, with compounding value as the knowledge base grows through KCS capture.

---

## Architecture Diagram / Workflow Diagram

```
                    CaseForge -- Agentic Support Case Pipeline
                    ==========================================

  Customer Case Number
       |
       v
  +-----------------------+     +-----------------------------------------------+
  |  /case-init           |---->|  Auto-download attachments from portal        |
  |  (command)            |     |  Extract archives, organize by type           |
  +-----------------------+     |  <product>/<case-number>/                     |
       |                        |    attachments/  notes.md  comment-draft.md   |
       |                        +-----------------------------------------------+
       | auto-triggers
       v
  +-----------------------+     +-----------------------------------------------+
  |  log-parser           |---->|  Structured Timeline + Error Summary          |
  |  (skill)              |     |  Product-specific error code knowledge:       |
  +-----------------------+     |  Artemis | Kafka | Debezium | Apicurio |     |
       |                        |  Camel | OpenShift                            |
       v                        +-----------------------------------------------+
  +-----------------------+     +-----------------------------------------------+
  |  config-validator     |---->|  CRITICAL / WARNING / INFO findings           |
  |  (skill)              |     |  20+ checks per product, severity-rated       |
  +-----------------------+     +-----------------------------------------------+
       |
       v
  +-----------------------+     +-----------------------------------------------+
  |  bug-triage           |---->|  Known issue search results + fix versions    |
  |  (skill)              |     |  4-step: error msg -> JIRA -> source -> docs  |
  +-----------------------+     +-----------------------------------------------+
       |
       v
  +-----------------------+     +-----------------------------------------------+
  |  casework             |---->|  Professional customer-facing case comment    |
  |  (skill)              |     |  Numbered findings, log evidence,             |
  +-----------------------+     |  specific suggestions, follow-up questions    |
       |                        +-----------------------------------------------+
       |
       +----------+--------------------+--------------------------+
       |          |                    |                          |
       v          v                    v                          v
  +----------+  +------------------+  +------------------+  +------------------------+
  |  /kcs    |  |  reproducer      |  |  JIRA/RFE Filing |  |  zk-to-kraft-migration |
  | (command)|  |  (skill)         |  |  (bug-triage +   |  |  (skill)               |
  +----------+  +------------------+  |   reproducer)    |  +------------------------+
       |          |                    |                          |
       v          v                    v                          v
  KCS Article   docker-compose +     JIRA description          10-step migration
  (Red Hat      configs + test.sh +  (env, steps, expected/    runbook with config
   standard)    README.md/local env    actual, workaround)       templates & gotchas

  =====================================================================
  Supporting Infrastructure
  =====================================================================
  | Product CLAUDE.md  | download-rh-docs.sh | Upstream source repos  |
  | (error codes,      | (offline doc cache)  | (code-level bug search)|
  |  config pitfalls)  |                      |                        |
  =====================================================================

  =====================================================================
  Continuous Monitoring (/loop 10m)
  =====================================================================
  |  case-monitor skill                                                |
  |  Portal API ---> new comment/attachment? ---> download & organize  |
  |                                          ---> auto-trigger casework|
  |  State file tracks last-seen timestamps per case                   |
  =====================================================================

  =====================================================================
  Team Skill Sharing (via Git)
  =====================================================================
  | Engineer A          | Engineer B          | Engineer C             |
  | (Artemis skills)    | (Kafka skills)      | (Camel skills)         |
  |         \           |        |            |         /              |
  |          +------> Shared Skill Repo <----+                        |
  |                  (all team members benefit)                       |
  =====================================================================
```

---

## Link to Demo

[To be provided -- recommended demo script below]

**Recommended 5-Minute Demo Script:**

1. **(0:00-0:30)** Show the problem: open a raw tarball of customer logs and configs -- emphasize the volume and complexity (dozens of files, thousands of log lines)
2. **(0:30-1:30)** Run `/case-init kafka <case-number>` -- show the directory structure created, attachments extracted and organized automatically
3. **(1:30-2:30)** Trigger `log-parser` -- show the structured timeline appearing, highlight how it correlates events across ZooKeeper logs, broker-0, broker-1, broker-2 and identifies the true incident timeline
4. **(2:30-3:15)** Trigger `config-validator` -- show it flagging critical issues (e.g., unsuitable storage backend, GC logging disabled, min.insync.replicas=1)
5. **(3:15-4:00)** Show the final `casework` output -- the complete, professional customer comment with numbered findings, log evidence, and specific recommendations
6. **(4:00-4:30)** Run `/kcs` to generate a KCS article from the case -- show the knowledge capture that normally gets skipped
7. **(4:30-5:00)** Close with the key message: what took 3 hours manually is now a 15-minute pipeline, powered by encoded domain expertise that any engineer can leverage immediately

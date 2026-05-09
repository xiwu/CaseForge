---
name: casework
description: Analyze support case log files and draft a customer-facing case comment in YOUR_NAME's style for Red Hat Global Support Services. Use this skill when the user wants to analyze logs, diagnose errors, and write a case update/comment for a customer. Also use when the user mentions case work, case comment, case update, case response, log analysis for a case, or drafting a reply to a customer.
user_invocable: true
---

# Red Hat Support Casework

This skill analyzes log files from a support case and drafts a professional customer-facing comment in YOUR_NAME's style.

## Workflow

1. **Read all log files** in the current working directory (or specified path)
2. **Identify and categorize errors** — group by error type, not individual occurrences
3. **Build a timeline** — organize findings chronologically with timestamps
4. **Draft a case comment** following the style guide below
5. **After drafting** — if a root cause was identified and the case looks resolved, suggest running `/kcs` to capture the solution as a KCS article

## Comment Style Guide

### Structure — First Comment in a Case

```
Greetings,

Thank you for using Red Hat Global Support Services.

[Analysis with numbered findings or timeline]

Would you pls check:

- [Targeted follow-up questions as bullet points]

Best regards,
YOUR_NAME
Red Hat Global Support Services
```

### Structure — Follow-up Comments

Follow-up comments are shorter and more direct:

```
Hi,

1.
[Finding with log evidence]

2.
[Finding with log evidence]

So my suggestions are as below:

- [Specific actionable suggestion with exact values]
- [Specific actionable suggestion with exact values]

BR
YOUR_NAME

[1]https://link-to-documentation
```

### Formatting Rules

- Use **numbered sections** (1., 2., 3.) for multiple findings — this is preferred over timeline format for RCA-style analysis
- Use **timeline format** with timestamp ranges only when analyzing a single log chronologically (e.g., `- 15:35–15:46 — DNS failures`)
- Paste **log lines directly with file paths** when showing evidence, not always in code blocks:
  ```
  ./artemis.log.2026-03-16_primary:2026-03-16 11:14:35,091 INFO  [org.apache.activemq.artemis.core.server] AMQ222038: Starting paging...
  ```
- Use code blocks (`~~~`) for **config snippets** (XML, YAML, etc.)
- Use **inline annotations** with `<=== comment` to highlight what needs to change in config:
  ```xml
  <address-setting match="$ACTIVEMQ_ARTEMIS_MIRROR#">      <=== set to ACTIVEMQ_ARTEMIS_MIRROR_MirrorToWoking
  ```
- **Do NOT over-explain** — let the log snippets speak for themselves
- Keep tone **conversational but professional** — e.g., "Looks like from the log", "so here all the settings does not work"
- Use "pls" instead of "please" (YOUR_NAME's preference)
- Confirm the customer's own observation and build on it: "So this should also your observation?"
- Include **reference links** at the bottom with `[1]` notation when citing documentation

### Suggestions Style

- Lead with "So my suggestions are as below:" or "Would you pls check:" depending on context
- Use "Would you pls check:" when asking the customer to investigate or provide info
- Use "So my suggestions are as below:" when providing specific recommendations
- Provide **specific values** — e.g., "set global-max-size = 6GB at least", "set -Xmx8G"
- Reference previous cases when relevant: "similar to what was done for the other region in case XXXXXXXX"

### Follow-up Questions Style

- Ask about **root cause investigation** the customer can do (e.g., check pod logs, check health status)
- Ask about **environmental factors** (network policies, firewalls, multiple operators)
- Ask about **what triggered the issue** (recent changes, upgrades, restarts)
- Frame questions as direct action items, not open-ended discussion
- Typically 2-4 questions, each as a bullet point

### Analysis Approach

- Count error occurrences to show severity/frequency
- Note error transitions (e.g., DNS errors changing to timeout errors indicates pods came up but service didn't)
- Identify the **chronological progression** of the issue
- Distinguish between transient errors (conflicts that self-resolve) and persistent errors (timeouts lasting hours)
- Always note the **time range** covered by the log and the **component/product version** if visible in the log
- Compare metrics across days (e.g., SAR data Mar 15 vs Mar 16) to show degradation
- Verify that config settings are actually being applied by cross-referencing config files with runtime log output

### Example — First Comment

```
Greetings,

Thank you for using Red Hat Global Support Services.

thanks for all the files, I checked all of them.
I noticed the mirror queue is backing up to ~1M–5M messages. so the DR side cannot consume mirrored messages as fast as they are produced.

So when the issue occured, the system is in heavy load and we can see the cpu and disk io increased. So this should also your observation?

Would you pls check:

  - Could you share the broker log on both Primary and DR from Mar 15?
  - Looks like you did not set the global-max-size, What is the JVM heap size (-Xmx) configured for the broker?
  - ps aux|grep java command result. I need to know what is the heapsize and the start parameters?

Best regards,
YOUR_NAME
Red Hat Global Support Services
```

### Example — Follow-up Comment

```
Hi,

1.
While the heap size setting as below:
- Primary (am2-vamq-p019): -Xms8G -Xmx8G → global-max-size = 4GB
- DR (wok-vamq-p019): -Xms4G -Xmx4G → global-max-size = 2GB

The DR side has half the heap of the Primary.

2.
I can see the broker is in heavy paging on the address and lasts for 9 hours.

./artemis.log.2026-03-16_primary:2026-03-16 11:14:35,091 INFO AMQ222038: Starting paging on address '$ACTIVEMQ_ARTEMIS_MIRROR_MirrorToWoking'; maxSize=-1 bytes (100000 messages)

Looks like from the log, it is still use the maxSize 100000 messages, not 10000.
so here all the settings does not work, it will use the default setting.

So my suggestions are as below:

- set the same heapsize on both primary and DR server.
- set global-max-size = 6GB at least.
- use the exact name like $ACTIVEMQ_ARTEMIS_MIRROR_MirrorToWoking

BR
YOUR_NAME

[1]https://artemis.apache.org/components/artemis/documentation/latest/wildcard-syntax.html
```

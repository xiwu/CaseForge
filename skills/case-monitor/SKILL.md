---
name: case-monitor
description: Monitor active support cases for new comments and attachments, auto-download updates, and trigger casework analysis. Use this skill when the user wants to check for case updates, monitor cases, watch for new comments, or poll the support portal. Also use when the user mentions case monitoring, case updates, new comments, new attachments, or case polling. Designed to be invoked via /loop for continuous monitoring.
user_invocable: true
---

# Case Monitor

Monitor active support cases for new customer comments and attachments. When updates are detected, automatically download new files and trigger casework analysis. Arguments: $ARGUMENTS

## Workflow

1. **Load tracking state** -- Read the state file at `~/.claude/case-monitor-state.json`. If it doesn't exist, create it with an empty cases object.

2. **Determine which cases to monitor** -- Use one of:
   - If `$ARGUMENTS` contains specific case numbers, monitor only those
   - If `$ARGUMENTS` is empty, scan all case directories under `~/work/cases/` (artemis/*, kafka/*, camel/*) and extract case numbers from directory names (format: `<case-number>-*` or plain `<case-number>`)

3. **Check each case for updates** -- For each tracked case:
   a. Query the Red Hat support portal API for the case:
      ```
      curl -s -u "$RH_SSO_USER:$RH_SSO_PASS" \
        "https://api.access.redhat.com/support/v1/cases/<case-number>" \
        -H "Accept: application/json"
      ```
   b. Extract the `lastModifiedDate` from the response
   c. Compare against the stored timestamp in the state file
   d. If the case is new (not in state file) or `lastModifiedDate` is newer than stored:
      - Mark this case as **updated**

4. **Process updated cases** -- For each case with updates:

   a. **Check for new comments:**
      ```
      curl -s -u "$RH_SSO_USER:$RH_SSO_PASS" \
        "https://api.access.redhat.com/support/v1/cases/<case-number>/comments" \
        -H "Accept: application/json"
      ```
      - Compare comment timestamps against the stored `lastCheckedComments` timestamp
      - Save new comments to `<case-dir>/new-comments-<date>.md` with:
        - Author, timestamp, and comment text for each new comment
      - Summarize new comments briefly in the output

   b. **Check for new attachments:**
      ```
      curl -s -u "$RH_SSO_USER:$RH_SSO_PASS" \
        "https://api.access.redhat.com/support/v1/cases/<case-number>/attachments" \
        -H "Accept: application/json"
      ```
      - Compare attachment list against stored `knownAttachments` array
      - Download new attachments to `<case-dir>/attachments/`:
        ```
        curl -s -u "$RH_SSO_USER:$RH_SSO_PASS" \
          "https://api.access.redhat.com/support/v1/cases/<case-number>/attachments/<attachment-uuid>" \
          -o "<case-dir>/attachments/<filename>"
        ```
      - Extract any archives (.tar.gz, .zip, .gz)
      - List new attachments in the output

   c. **Trigger casework analysis** if new logs or configs were downloaded:
      - Run `/casework` in the case directory to analyze new content and draft an updated response

5. **Update tracking state** -- Write updated timestamps and attachment lists back to `~/.claude/case-monitor-state.json`

6. **Report summary** -- Output a brief status report

## State File Format

`~/.claude/case-monitor-state.json`:
```json
{
  "cases": {
    "04406960": {
      "product": "artemis",
      "caseDir": "/Users/wuxiaohui/work/cases/artemis/04406960",
      "lastModifiedDate": "2026-03-25T10:30:00Z",
      "lastCheckedComments": "2026-03-25T10:30:00Z",
      "knownAttachments": ["file1.tar.gz", "file2.log"]
    }
  },
  "lastRun": "2026-03-25T10:45:00Z"
}
```

## Output Format

```
=== CaseForge Monitor Report ===
Time: 2026-03-25 10:45:00 UTC
Cases checked: 5

UPDATED:
  [artemis] Case 04406960 -- 2 new comments, 1 new attachment
    - Comment by customer (10:30): "We restarted the broker and..."
    - New attachment: must-gather-20260325.tar.gz (downloaded + extracted)
    - >> Casework analysis triggered, draft saved to comment-draft.md

  [kafka] Case 04406708 -- 1 new comment
    - Comment by customer (09:15): "We moved to RBD storage as suggested..."
    - No new attachments

NO CHANGES:
  [camel] Case 04406004
  [artemis] Case 04408119

Next check in 10 minutes.
===
```

## Authentication

The skill requires Red Hat SSO credentials set as environment variables:
- `RH_SSO_USER` -- Red Hat SSO username (Kerberos ID)
- `RH_SSO_PASS` -- Red Hat SSO password or API token

If credentials are not set, prompt the user to configure them:
```
export RH_SSO_USER="your-kerberos-id"
export RH_SSO_PASS="your-password"
```

## Usage Examples

### One-time check
```
/case-monitor
/case-monitor 04406960 04406708
```

### Continuous monitoring (recommended)
```
/loop 10m /case-monitor
```

## Error Handling

- If the portal API is unreachable, report the error and skip to the next case (do not fail the entire run)
- If credentials are expired or invalid (401), report clearly and stop
- If a case number is not found (404), warn and remove from tracking
- If attachment download fails, log the error and continue with other cases

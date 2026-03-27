Write a KCS (Knowledge Centered Service) Solution document in markdown format.

## Mode

If the user provides a description: use it as the basis for the KCS document.

If no description is provided (no arguments): analyze the current conversation context, identify issues that were investigated and resolved, and suggest which ones could be written as KCS documents. Let the user pick, then write it.

## Instructions

Follow the KCS Solutions Content Standard v3.0 format. The document must include these sections:

### Required Sections

1. **Title** — The main symptom and main environment factor (product), expressed as a statement. Should be short and concise. Do NOT put product name in square brackets.

2. **Issue** — Describe the problem in the customer's words and perspective. Include:
   - What they are trying to do and what is not working
   - Error messages or stack traces inside code blocks (```)
   - Each description should comprise a single logical thought
   - Do NOT duplicate the Title

3. **Environment** — List the products and versions relevant to the problem. One product per line, using bullet points. Use the full official product name (e.g., "Red Hat build of Apicurio Registry 3.x", NOT "Apicurio Registry" or "RedHat Apicurio").

4. **Resolution** — Clear steps to resolve the issue:
   - Use numbered steps for sequential actions
   - Use bullet points for non-sequential actions
   - Include commands/config in code blocks
   - Include verification steps
   - If the fix is a workaround, label it as such
   - Link to relevant documentation when helpful

### Optional Sections

5. **Root Cause** — The underlying cause of the issue. Only one root cause per solution. May include a link to a relevant Jira or Bugzilla.

## Style Rules

- Use code blocks (~~~) for commands, logs, YAML, and error messages
- Do NOT use personal pronouns like "I"
- Be concise — include only information needed to solve the issue
- The output file should be saved in `~/work/cases/kcs/`

## Reference

Use existing KCS docs in `./ref/` as format examples. The KCS Solutions Content Standard v3.0 PDF is also in this directory.

## User Input

$ARGUMENTS

Ask clarifying questions if the issue description is not clear enough to write a complete KCS document.

---
name: case-init
description: Initialize a new support case directory and optionally analyze attachments
user_invocable: true
---

# Case Init

Initialize a new case working directory. Arguments: $ARGUMENTS

## Steps

1. Parse the arguments. Expect `<product> <case-number>` where product is one of: artemis, kafka, camel.
2. Run the init script: `~/work/cases/case-init.sh <product> <case-number>`
3. Check if there are any files already in the `attachments/` directory.
4. If there are files in attachments/:
   - Extract any archives (.tar.gz, .zip, .gz) into the case directory
   - Organize log files and config files
   - Run `/casework` to analyze the logs and draft a case comment
5. If no files yet, tell the user the case directory is ready and they can drop files into `attachments/`.

#!/bin/bash
# case-init.sh - Initialize a new support case directory
# Usage: case-init.sh <product> <case-number>
#   product: artemis | kafka | camel

set -euo pipefail

CASES_DIR="$(cd "$(dirname "$0")" && pwd)"

usage() {
    echo "Usage: $0 <product> <case-number>"
    echo "  product: artemis | kafka | camel | apicurio"
    echo "  example: $0 artemis 04325808"
    exit 1
}

[[ $# -ne 2 ]] && usage

PRODUCT="$1"
CASE_NUM="$2"

case "$PRODUCT" in
    artemis|kafka|camel|apicurio) ;;
    *) echo "Error: invalid product '$PRODUCT'. Must be: artemis, kafka, camel, or apicurio"; exit 1 ;;
esac

CASE_DIR="${CASES_DIR}/${PRODUCT}/${CASE_NUM}"

if [[ -d "$CASE_DIR" ]]; then
    echo "Case directory already exists: $CASE_DIR"
    exit 1
fi

mkdir -p "${CASE_DIR}/attachments"

# Copy notes template
TEMPLATE="${CASES_DIR}/${PRODUCT}/templates/notes-template.md"
if [[ -f "$TEMPLATE" ]]; then
    sed "s/<CASE_NUMBER>/${CASE_NUM}/g" "$TEMPLATE" > "${CASE_DIR}/notes.md"
else
    echo "Warning: notes template not found at $TEMPLATE"
fi

# Create empty comment draft
touch "${CASE_DIR}/comment-draft.md"

echo "Case initialized: $CASE_DIR"
echo "  attachments/    - drop customer files here"
echo "  notes.md        - case tracking notes"
echo "  comment-draft.md - draft case comment"

#!/bin/bash
# Download all Red Hat product documentation for a given product and version.
#
# Usage:
#   ./download-rh-docs.sh --list                               # list available products
#   ./download-rh-docs.sh --list <search>                      # search products by keyword
#   ./download-rh-docs.sh <product_slug>                       # auto-detect latest version
#   ./download-rh-docs.sh <product_slug> <version>             # specific version
#   ./download-rh-docs.sh <product_slug> <version> <output_dir> # custom output dir
#
# Examples:
#   ./download-rh-docs.sh --list
#   ./download-rh-docs.sh --list kafka
#   ./download-rh-docs.sh red_hat_amq_broker
#   ./download-rh-docs.sh red_hat_amq_broker 7.13
#   ./download-rh-docs.sh red_hat_amq_broker 7.13 ./my-docs
#
# The script:
#   1. Fetches the product index page to find the latest version (if not specified)
#   2. Fetches the version page to discover all available docs
#   3. Downloads each doc as single-page HTML (parallel)
#   4. Generates a manifest file listing all downloaded docs

set -euo pipefail

UA="Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36"
DOCS_BASE="https://docs.redhat.com/en/documentation"

# --- Product listing mode ---
if [[ "${1:-}" == "--list" ]]; then
    SEARCH="${2:-}"
    echo "Fetching product list from docs.redhat.com ..."
    PRODUCTS=$(curl -sL --max-time 60 -H "User-Agent: ${UA}" "${DOCS_BASE}/" \
        | grep -oE '/en/documentation/[a-z_]+' \
        | sed 's|/en/documentation/||' \
        | sort -u \
        | grep -v '^red_hat_$')

    if [[ -n "${SEARCH}" ]]; then
        echo ""
        echo "Products matching '${SEARCH}':"
        echo "-----------------------------"
        echo "${PRODUCTS}" | grep -i "${SEARCH}" | while read -r slug; do
            echo "  ${slug}"
        done
    else
        echo ""
        echo "Available products:"
        echo "-------------------"
        echo "${PRODUCTS}" | while read -r slug; do
            echo "  ${slug}"
        done
    fi

    COUNT=$(echo "${PRODUCTS}" | { if [[ -n "${SEARCH}" ]]; then grep -ic "${SEARCH}" || true; else wc -l | tr -d ' '; fi; })
    echo ""
    echo "${COUNT} product(s) found."
    echo ""
    echo "Usage: $0 <product_slug> [version] [output_dir]"
    exit 0
fi

# --- Download mode ---
PRODUCT_SLUG="${1:?Usage: $0 <product_slug> [version] [output_dir]  (or $0 --list)}"
BASE_URL="${DOCS_BASE}/${PRODUCT_SLUG}"

# --- Step 1: Determine version ---
if [[ -n "${2:-}" && "${2}" != "latest" ]]; then
    VERSION="$2"
    echo "Using specified version: ${VERSION}"
else
    echo "Detecting latest version for ${PRODUCT_SLUG}..."
    INDEX_HTML=$(curl -sL --max-time 120 -H "User-Agent: ${UA}" "${BASE_URL}")

    # Extract version numbers from links like /en/documentation/product_slug/7.13/html/...
    VERSION=$(echo "${INDEX_HTML}" \
        | grep -oE "/${PRODUCT_SLUG}/[0-9][0-9.]*" \
        | sed "s|/${PRODUCT_SLUG}/||" \
        | sort -Vru \
        | head -1)

    if [[ -z "${VERSION}" ]]; then
        echo "ERROR: Could not detect version. Check product slug: ${PRODUCT_SLUG}"
        echo "       URL tried: ${BASE_URL}"
        echo "       Run '$0 --list' to see available products."
        exit 1
    fi
    echo "Latest version detected: ${VERSION}"
fi

VERSION_URL="${BASE_URL}/${VERSION}"

# --- Step 2: Determine output directory ---
# Convert product slug to a friendlier directory name (e.g. red_hat_amq_broker -> amq-broker)
PRODUCT_SHORT=$(echo "${PRODUCT_SLUG}" | sed 's/^red_hat_//; s/^build_of_//; s/_/-/g')
DEFAULT_DIR="./${PRODUCT_SHORT}-${VERSION}"
OUTPUT_DIR="${3:-${DEFAULT_DIR}}"
mkdir -p "${OUTPUT_DIR}"
echo "Output directory: ${OUTPUT_DIR}"

# --- Step 3: Discover all docs for this version ---
echo "Fetching doc list from ${VERSION_URL} ..."
VERSION_HTML=$(curl -sL --max-time 120 -H "User-Agent: ${UA}" "${VERSION_URL}")

# Extract doc paths: /en/documentation/product/version/html/doc_name
DOC_NAMES=$(echo "${VERSION_HTML}" \
    | grep -oE "/${PRODUCT_SLUG}/${VERSION}/html/[a-z0-9_]+" \
    | sed "s|.*/${VERSION}/html/||" \
    | sort -u)

if [[ -z "${DOC_NAMES}" ]]; then
    echo "ERROR: No docs found for ${PRODUCT_SLUG} version ${VERSION}"
    echo "       URL tried: ${VERSION_URL}"
    exit 1
fi

DOC_COUNT=$(echo "${DOC_NAMES}" | wc -l | tr -d ' ')
echo "Found ${DOC_COUNT} docs:"
echo "${DOC_NAMES}" | sed 's/^/  - /'
echo ""

# --- Step 4: Download each doc as single-page HTML ---
MAX_PARALLEL=5
MANIFEST="${OUTPUT_DIR}/manifest.txt"
echo "# Red Hat ${PRODUCT_SLUG} ${VERSION} Documentation" > "${MANIFEST}"
echo "# Downloaded: $(date -u '+%Y-%m-%d %H:%M:%S UTC')" >> "${MANIFEST}"
echo "#" >> "${MANIFEST}"

FILENAMES=()
URLS=()
RUNNING=0

for DOC_NAME in ${DOC_NAMES}; do
    # Convert underscores to hyphens for filename
    FILENAME=$(echo "${DOC_NAME}" | tr '_' '-').html
    DOC_URL="${BASE_URL}/${VERSION}/html-single/${DOC_NAME}/index"

    FILENAMES+=("${FILENAME}")
    URLS+=("${DOC_URL}")

    echo "  Downloading: ${DOC_NAME} -> ${FILENAME}"
    curl -sL --max-time 180 -H "User-Agent: ${UA}" "${DOC_URL}" \
        -o "${OUTPUT_DIR}/${FILENAME}" &
    RUNNING=$((RUNNING + 1))

    # Throttle: wait for current batch before starting next
    if [[ ${RUNNING} -ge ${MAX_PARALLEL} ]]; then
        wait
        RUNNING=0
    fi
done

# Wait for final batch
wait

# Check results and retry failures
echo ""
FAILED=0
for i in "${!FILENAMES[@]}"; do
    FILEPATH="${OUTPUT_DIR}/${FILENAMES[$i]}"

    if [[ ! -f "${FILEPATH}" ]]; then
        echo "  FAILED: ${FILENAMES[$i]} (not downloaded)"
        echo "FAILED: ${FILENAMES[$i]}  ${URLS[$i]}" >> "${MANIFEST}"
        FAILED=$((FAILED + 1))
        continue
    fi

    SIZE=$(wc -c < "${FILEPATH}" | tr -d ' ')
    SIZE_KB=$((SIZE / 1024))

    # Retry if download seems incomplete (< 50KB)
    if [[ ${SIZE} -lt 51200 ]]; then
        echo "  Retrying: ${FILENAMES[$i]} (only ${SIZE_KB}KB)..."
        curl -sL --max-time 180 -H "User-Agent: ${UA}" "${URLS[$i]}" \
            -o "${FILEPATH}"
        SIZE=$(wc -c < "${FILEPATH}" | tr -d ' ')
        SIZE_KB=$((SIZE / 1024))

        if [[ ${SIZE} -lt 51200 ]]; then
            echo "  FAILED: ${FILENAMES[$i]} (still only ${SIZE_KB}KB after retry)"
            echo "FAILED: ${FILENAMES[$i]}  ${SIZE_KB}KB  ${URLS[$i]}" >> "${MANIFEST}"
            FAILED=$((FAILED + 1))
            continue
        fi
    fi

    echo "${FILENAMES[$i]}  ${SIZE_KB}KB  ${URLS[$i]}" >> "${MANIFEST}"
done

echo ""
echo "=== Download Summary ==="
echo "Product: ${PRODUCT_SLUG} ${VERSION}"
echo "Location: ${OUTPUT_DIR}"
ls -lh "${OUTPUT_DIR}/"
echo ""

if [[ ${FAILED} -gt 0 ]]; then
    echo "WARNING: ${FAILED} download(s) failed. Check manifest.txt for details."
    exit 1
else
    echo "All ${DOC_COUNT} docs downloaded successfully."
fi

# --- Step 5: Build offline-browsable tree with rewritten links ---
DOCS_ROOT="${DOCS_ROOT:-/Users/wuxiaohui/work/cases/docs-root}"
TREE_DIR="${DOCS_ROOT}/en/documentation/${PRODUCT_SLUG}/${VERSION}/html-single"
echo ""
echo "Building offline doc tree in ${DOCS_ROOT} ..."
mkdir -p "${TREE_DIR}"

DOC_NAMES_ARRAY=()
for DOC_NAME in ${DOC_NAMES}; do
    DOC_NAMES_ARRAY+=("${DOC_NAME}")
    FILENAME=$(echo "${DOC_NAME}" | tr '_' '-').html
    mkdir -p "${TREE_DIR}/${DOC_NAME}"
    cp "${OUTPUT_DIR}/${FILENAME}" "${TREE_DIR}/${DOC_NAME}/index.html"
done

# Rewrite cross-doc links to local relative paths
find "${TREE_DIR}" -name "index.html" -type f | while read -r f; do
    # access.redhat.com links: .../html-single/doc_name/index#anchor or .../doc_name#anchor
    sed -i '' \
        "s|https://access\.redhat\.com/documentation/en-us/${PRODUCT_SLUG}/${VERSION}/html-single/\([a-z0-9_]*\)/index\(#[^\"]*\)|../\1/index.html\2|g;
         s|https://access\.redhat\.com/documentation/en-us/${PRODUCT_SLUG}/${VERSION}/html-single/\([a-z0-9_]*\)/\(#[^\"]*\)|../\1/index.html\2|g;
         s|https://access\.redhat\.com/documentation/en-us/${PRODUCT_SLUG}/${VERSION}/html-single/\([a-z0-9_]*\)\(#[^\"]*\)|../\1/index.html\2|g;
         s|https://access\.redhat\.com/documentation/en-us/${PRODUCT_SLUG}/${VERSION}/html-single/\([a-z0-9_]*\)/index|../\1/index.html|g;
         s|https://access\.redhat\.com/documentation/en-us/${PRODUCT_SLUG}/${VERSION}/html-single/\([a-z0-9_]*\)/|../\1/index.html|g" "$f"
    # docs.redhat.com links
    sed -i '' \
        "s|https://docs\.redhat\.com/en/documentation/${PRODUCT_SLUG}/${VERSION}/html-single/\([a-z0-9_]*\)/index\(#[^\"]*\)|../\1/index.html\2|g;
         s|https://docs\.redhat\.com/en/documentation/${PRODUCT_SLUG}/${VERSION}/html-single/\([a-z0-9_]*\)/index|../\1/index.html|g;
         s|https://docs\.redhat\.com/en/documentation/${PRODUCT_SLUG}/${VERSION}/html-single/\([a-z0-9_]*\)/\(#[^\"]*\)|../\1/index.html\2|g;
         s|https://docs\.redhat\.com/en/documentation/${PRODUCT_SLUG}/${VERSION}/html-single/\([a-z0-9_]*\)\(#[^\"]*\)|../\1/index.html\2|g;
         s|https://docs\.redhat\.com/en/documentation/${PRODUCT_SLUG}/${VERSION}/html-single/\([a-z0-9_]*\)/|../\1/index.html|g" "$f"
    # Breadcrumb absolute paths
    sed -i '' \
        "s|href=\"/en/documentation/${PRODUCT_SLUG}/${VERSION}/\"|href=\"../../index.html\"|g;
         s|href=\"/en/documentation/${PRODUCT_SLUG}/\"|href=\"../../../index.html\"|g;
         s|href=\"/documentation/${PRODUCT_SLUG}/${VERSION}/\"|href=\"../../index.html\"|g;
         s|href=\"/documentation/${PRODUCT_SLUG}/\"|href=\"../../../index.html\"|g" "$f"
done

# Generate version index page
# Title-case: use awk since macOS sed lacks \u support
PRODUCT_DISPLAY=$(echo "${PRODUCT_SLUG}" | tr '_' ' ' | awk '{for(i=1;i<=NF;i++) $i=toupper(substr($i,1,1)) substr($i,2)}1' | sed 's/Of /of /g; s/For /for /g; s/ on / on /g; s/Amq/AMQ/g; s/Rhel/RHEL/g; s/Cxf/CXF/g; s/Jms/JMS/g; s/Api /API /g; s/Jdbc/JDBC/g; s/Openshift/OpenShift/g; s/Jboss/JBoss/g; s/Crd/CRD/g')
INDEX_FILE="${DOCS_ROOT}/en/documentation/${PRODUCT_SLUG}/${VERSION}/index.html"
cat > "${INDEX_FILE}" <<INDEXEOF
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>${PRODUCT_DISPLAY} ${VERSION} Documentation</title>
<style>
  body { font-family: RedHatDisplay, 'Red Hat Display', 'Helvetica Neue', Arial, sans-serif; max-width: 800px; margin: 2rem auto; padding: 0 1rem; color: #151515; }
  h1 { color: #e00; font-size: 1.8rem; border-bottom: 2px solid #e00; padding-bottom: 0.5rem; }
  ul { list-style: none; padding: 0; }
  li { margin: 0.8rem 0; }
  a { color: #06c; text-decoration: none; font-size: 1.1rem; }
  a:hover { text-decoration: underline; }
  .meta { color: #6a6e73; font-size: 0.9rem; margin-top: 2rem; }
</style>
</head>
<body>
<h1>${PRODUCT_DISPLAY} ${VERSION}</h1>
<p>Local offline documentation</p>
<ul>
INDEXEOF

for DOC_NAME in "${DOC_NAMES_ARRAY[@]}"; do
    DOC_DISPLAY=$(echo "${DOC_NAME}" | tr '_' ' ' | awk '{for(i=1;i<=NF;i++) $i=toupper(substr($i,1,1)) substr($i,2)}1' | sed 's/ Of / of /g; s/ For / for /g; s/ On / on /g; s/ And / and /g; s/ With / with /g; s/ The / the /g; s/ By / by /g; s/ In / in /g; s/ To / to /g; s/ A / a /g; s/Amq/AMQ/g; s/Rhel/RHEL/g; s/Cxf/CXF/g; s/Jms/JMS/g; s/Api /API /g; s/Jdbc/JDBC/g; s/Openshift/OpenShift/g; s/Jboss/JBoss/g; s/Crd/CRD/g')
    echo "  <li><a href=\"html-single/${DOC_NAME}/index.html\">${DOC_DISPLAY}</a></li>" >> "${INDEX_FILE}"
done

cat >> "${INDEX_FILE}" <<INDEXEOF
</ul>
<p class="meta">Downloaded from <a href="https://docs.redhat.com/en/documentation/${PRODUCT_SLUG}/${VERSION}">docs.redhat.com</a></p>
</body>
</html>
INDEXEOF

echo "Offline doc tree ready."
echo ""
echo "Open in browser:"
echo "  file://${INDEX_FILE}"

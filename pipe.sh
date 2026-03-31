#!/bin/bash
set -e

# Required variables
FIXSENSE_API_KEY="${FIXSENSE_API_KEY:?'FIXSENSE_API_KEY is required'}"
RESULTS_PATH="${RESULTS_PATH:-**/*.xml}"
API_URL="${API_URL:-https://fix-sense.com/api/v1/analyze}"

echo "🔍 FixSense: Searching for test results matching '${RESULTS_PATH}'..."

# Find test result files
FILES=$(find . -path "./${RESULTS_PATH}" -o -name "*.xml" -o -name "*.trx" 2>/dev/null | head -20)

if [ -z "$FILES" ]; then
  echo "ℹ️  No test result files found. Skipping analysis."
  exit 0
fi

FILE_COUNT=$(echo "$FILES" | wc -l | tr -d ' ')
echo "📄 Found ${FILE_COUNT} test result file(s)"

# Parse failures from XML/TRX files
for FILE in $FILES; do
  if [[ "$FILE" == *.trx ]]; then
    # Parse TRX (Visual Studio Test Results)
    FAIL_COUNT=$(grep -c 'outcome="Failed"' "$FILE" 2>/dev/null || echo "0")
  else
    # Parse JUnit XML
    FAIL_COUNT=$(grep -c '<failure\|<error' "$FILE" 2>/dev/null || echo "0")
  fi

  if [ "$FAIL_COUNT" -gt "0" ]; then
    echo "  ❌ ${FILE}: ${FAIL_COUNT} failure(s)"
  fi
done

# Collect all file contents and send to FixSense API
echo ""
echo "📡 Sending results to FixSense for analysis..."

# Build JSON payload with file contents
PAYLOAD=$(jq -n \
  --arg repo "${BITBUCKET_REPO_FULL_NAME:-unknown}" \
  --arg runId "${BITBUCKET_BUILD_NUMBER:-0}" \
  --arg prNumber "${BITBUCKET_PR_ID:-}" \
  '{
    repo: $repo,
    runId: $runId,
    prNumber: (if $prNumber != "" then ($prNumber | tonumber) else null end),
    rawFiles: []
  }')

# Add file contents to payload
for FILE in $FILES; do
  CONTENT=$(base64 < "$FILE")
  FILENAME=$(basename "$FILE")
  PAYLOAD=$(echo "$PAYLOAD" | jq \
    --arg name "$FILENAME" \
    --arg content "$CONTENT" \
    '.rawFiles += [{ name: $name, content: $content }]')
done

RESPONSE=$(curl -sS -w "\n%{http_code}" -X POST "$API_URL" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${FIXSENSE_API_KEY}" \
  -d "$PAYLOAD")

HTTP_CODE=$(echo "$RESPONSE" | tail -1)
BODY=$(echo "$RESPONSE" | sed '$d')

if [ "$HTTP_CODE" -ge 200 ] && [ "$HTTP_CODE" -lt 300 ]; then
  ANALYZED=$(echo "$BODY" | jq -r '.analyzed // empty')
  echo "✅ FixSense: ${ANALYZED:-0} failure(s) sent for analysis"
  echo "📊 Dashboard: https://fix-sense.com/dashboard"
else
  echo "⚠️  FixSense API error (${HTTP_CODE}): $(echo "$BODY" | head -c 200)"
fi

exit 0

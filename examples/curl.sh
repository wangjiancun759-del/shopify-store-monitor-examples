#!/usr/bin/env bash
# Run Shopify & WooCommerce Store Monitor and print one line per change.
# Usage: APIFY_TOKEN=... ./curl.sh
# Needs: curl. jq is optional (used only to format the output).
set -euo pipefail
: "${APIFY_TOKEN:?Set APIFY_TOKEN (Apify Console > Settings > API & Integrations)}"

ACTOR="duongtuanvu1111~shopify-store-monitor"

# Starts a run, waits for it to finish (up to 300 s) and returns the dataset items as JSON.
# mode "changes": the first run returns every product read as "new", later runs only changes
# (direct API runs share one memory per store).
curl -sS --fail-with-body -X POST \
  "https://api.apify.com/v2/acts/${ACTOR}/run-sync-get-dataset-items" \
  -H "Authorization: Bearer ${APIFY_TOKEN}" \
  -H "Content-Type: application/json" \
  -d '{
        "stores": ["https://www.allbirds.com", "https://woocommerce.com"],
        "mode": "changes",
        "changeTypes": [],
        "maxProductsPerStore": 10,
        "outputLevel": "product"
      }' \
  | if command -v jq >/dev/null; then
      jq -r '.[] | if .status == "ok"
        then "\(.store)\t\(.changeType)\t\(.previousPrice // "-") -> \(.price) \(.currency // "")\t\(.title)\t\(.url)"
        else "ERROR\t\(.store)\t\(.error)" end'
    else
      cat
    fi

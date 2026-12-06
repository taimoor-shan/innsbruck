#!/usr/bin/env bash
# Purge Cloudflare's cache after a deploy.
#
# Environment:
#   CF_ZONE_ID      the zone's ID (Cloudflare dashboard > Overview)
#   CF_API_TOKEN    API token with the Zone > Cache Purge permission
#   CF_PURGE_HOSTS  optional, space-separated host names: purge only these
#                   (e.g. a staging subdomain) instead of the whole zone
set -euo pipefail

: "${CF_ZONE_ID:?set CF_ZONE_ID}" "${CF_API_TOKEN:?set CF_API_TOKEN}"

if [ -n "${CF_PURGE_HOSTS:-}" ]; then
    body=$(python3 -I -c 'import json,sys; print(json.dumps({"hosts": sys.argv[1].split()}))' "$CF_PURGE_HOSTS")
    what="hosts: $CF_PURGE_HOSTS"
else
    body='{"purge_everything":true}'
    what="everything in the zone"
fi

response=$(curl -sS -X POST "https://api.cloudflare.com/client/v4/zones/$CF_ZONE_ID/purge_cache" \
    -H "Authorization: Bearer $CF_API_TOKEN" \
    -H "Content-Type: application/json" \
    --data "$body")

if printf '%s' "$response" | python3 -I -c 'import json,sys; sys.exit(0 if json.load(sys.stdin).get("success") else 1)'; then
    echo "Cloudflare cache purged ($what)."
else
    echo "Cloudflare purge failed: $response" >&2
    exit 1
fi

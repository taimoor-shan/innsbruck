#!/usr/bin/env bash
# Check that the site serves the CSS this deploy uploaded.
#
# Usage: deploy/smoke-test.sh <site-url> <package-dir>
#
# Fails unless the home page answers 200, links the app CSS named in the
# package's Vite manifest, and that CSS file answers 200.
set -euo pipefail

SITE=${1:?usage: deploy/smoke-test.sh <site-url> <package-dir>}
SITE=${SITE%/}
PKG=${2:?usage: deploy/smoke-test.sh <site-url> <package-dir>}
UA="Mozilla/5.0 (compatible; deploy-smoke-test)"

css=$(python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1]))["resources/css/app.css"]["file"])' \
    "$PKG/themes/tailpress/dist/.vite/manifest.json")
echo "Expecting dist/$css on $SITE/"

ATTEMPTS=${SMOKE_ATTEMPTS:-6}
DELAY=${SMOKE_DELAY:-10}
for attempt in $(seq "$ATTEMPTS"); do
    html=$(curl -sS -L -A "$UA" --max-time 30 -w '\n%{http_code}' "$SITE/?deploy-check=$(date +%s)") || html=$'\n000'
    status=${html##*$'\n'}
    # A pattern match, not printf | grep -q: grep stops reading at the first
    # match, printf then fails writing the rest of a large page, and pipefail
    # turns that into a failed check.
    if [ "$status" = 200 ] && [[ $html == *"dist/$css"* ]]; then
        css_status=$(curl -sS -o /dev/null -A "$UA" --max-time 30 -w '%{http_code}' \
            "$SITE/wp-content/themes/tailpress/dist/$css") || css_status=000
        if [ "$css_status" = 200 ]; then
            echo "OK: home page links dist/$css and it loads."
            exit 0
        fi
        echo "Attempt $attempt: CSS answered $css_status"
    else
        echo "Attempt $attempt: home page answered $status$([ "$status" = 200 ] && echo ', but without the new CSS')"
    fi
    if [ "$attempt" -lt "$ATTEMPTS" ]; then sleep "$DELAY"; fi
done

echo "Smoke test failed: the site isn't serving dist/$css." >&2
exit 1

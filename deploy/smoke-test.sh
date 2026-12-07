#!/usr/bin/env bash
# Check that the site serves the CSS this deploy uploaded.
#
# Usage: deploy/smoke-test.sh <site-url> <package-dir>
#
# Fails unless the home page answers 200, links the app CSS named in the
# package's Vite manifest, and that CSS file answers 200. Each failed attempt
# also says how long the home page took and whether a plain file (the theme's
# style.css) still loads: if it does, PHP or WordPress is the problem; if it
# doesn't either, the server or the network is.
set -euo pipefail

SITE=${1:?usage: deploy/smoke-test.sh <site-url> <package-dir>}
SITE=${SITE%/}
PKG=${2:?usage: deploy/smoke-test.sh <site-url> <package-dir>}
UA="Mozilla/5.0 (compatible; deploy-smoke-test)"

css=$(python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1]))["resources/css/app.css"]["file"])' \
    "$PKG/themes/tailpress/dist/.vite/manifest.json")
echo "Expecting dist/$css on $SITE/"

# get <url> [curl options...]: prints the body (unless -o is given), then a
# last line "<status> <seconds>". curl prints that line even when it times out.
# result <output of get>: that last line.
get() {
    local url=$1; shift
    curl -sS -L -A "$UA" --max-time 30 -w '\n%{http_code} %{time_total}' "$@" "$url" || true
}
result() { printf '%s' "${1##*$'\n'}"; }
summary() { # summary <"status seconds">: "200 in 1.6s"
    local status=${1%% *} seconds=${1##* }
    [[ $status =~ ^[0-9]{3}$ ]] || status=000
    [[ $seconds =~ ^[0-9.]+$ ]] || seconds=0
    printf '%s in %.1fs' "$status" "$seconds"
}

ATTEMPTS=${SMOKE_ATTEMPTS:-6}
DELAY=${SMOKE_DELAY:-10}
for attempt in $(seq "$ATTEMPTS"); do
    html=$(get "$SITE/?deploy-check=$(date +%s)")
    home=$(result "$html")
    status=${home%% *}
    # A pattern match, not printf | grep -q: grep stops reading at the first
    # match, printf then fails writing the rest of a large page, and pipefail
    # turns that into a failed check.
    if [ "$status" = 200 ] && [[ $html == *"dist/$css"* ]]; then
        css_result=$(result "$(get "$SITE/wp-content/themes/tailpress/dist/$css" -o /dev/null)")
        if [ "${css_result%% *}" = 200 ]; then
            echo "OK: home page links dist/$css and it loads (home page $(summary "$home"))."
            exit 0
        fi
        echo "Attempt $attempt: home page OK, but the CSS answered $(summary "$css_result")"
    else
        plain=$(result "$(get "$SITE/wp-content/themes/tailpress/style.css?deploy-check=$(date +%s)" -o /dev/null)")
        echo "Attempt $attempt: home page answered $(summary "$home")$([ "$status" = 200 ] && echo ', but without the new CSS');" \
            "the theme's style.css answered $(summary "$plain")"
    fi
    if [ "$attempt" -lt "$ATTEMPTS" ]; then sleep "$DELAY"; fi
done

echo "Smoke test failed: the site isn't serving dist/$css." >&2
echo "If style.css loaded and the home page didn't, PHP or WordPress is failing; if neither loaded, the server or the network is." >&2
exit 1

#!/usr/bin/env bash
# Copy the deploy-only file set into a folder laid out like wp-content:
#
#   <out>/themes/tailpress/   theme files the server needs, with dist/ and vendor/
#   <out>/plugins/ica-*/      our own plugins
#
# Usage: deploy/package.sh <out-dir>
# Run after `composer install --no-dev` and `npm run build` in themes/tailpress.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
OUT=${1:?usage: deploy/package.sh <out-dir>}
THEME="$ROOT/themes/tailpress"

die() { echo "package: $*" >&2; exit 1; }

[ -f "$THEME/dist/.vite/manifest.json" ] || die "no dist/.vite/manifest.json: run npm ci && npm run build in themes/tailpress"
[ -f "$THEME/vendor/autoload_packages.php" ] || die "no vendor/: run composer install --no-dev in themes/tailpress"

rm -rf "$OUT"
mkdir -p "$OUT/themes/tailpress" "$OUT/plugins"

rsync -a \
    --exclude-from="$ROOT/deploy/exclude-common.txt" \
    --exclude-from="$ROOT/deploy/exclude-theme.txt" \
    "$THEME/" "$OUT/themes/tailpress/"

for dir in "$ROOT"/plugins/ica-*/; do
    [ -d "$dir" ] || continue
    name=$(basename "$dir")
    rsync -a --exclude-from="$ROOT/deploy/exclude-common.txt" "$dir" "$OUT/plugins/$name/"
done

# Second guard: nothing secret or local may be in the package, whatever the lists say.
forbidden=$(find "$OUT" \( -name 'wp-config*.php' -o -name '.env' -o -name '.env.*' -o -name '*.sql' \
    -o -name 'sftp.json' -o -name '.git' -o -name 'node_modules' -o -name '.DS_Store' \) -print)
[ -z "$forbidden" ] || die "refusing to package these files:"$'\n'"$forbidden"

# Every file the manifest points at must be in the package.
python3 -I - "$OUT/themes/tailpress" <<'PY' || die "dist/ doesn't match its manifest"
import json, os, sys
root = sys.argv[1]
manifest = json.load(open(os.path.join(root, "dist/.vite/manifest.json")))
missing = [e["file"] for e in manifest.values() if not os.path.isfile(os.path.join(root, "dist", e["file"]))]
if not manifest or missing:
    print("missing:", missing, file=sys.stderr)
    sys.exit(1)
PY

for required in style.css functions.php index.php; do
    [ -f "$OUT/themes/tailpress/$required" ] || die "theme file $required is missing"
done

echo "Packaged into $OUT:"
for dir in "$OUT"/themes/tailpress "$OUT"/plugins/*; do
    printf '  %-28s %5s files\n' "${dir#"$OUT"/}" "$(find "$dir" -type f | wc -l | tr -d ' ')"
done

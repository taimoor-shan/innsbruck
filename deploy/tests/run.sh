#!/usr/bin/env bash
# Tests for package.sh and deploy.sh. No server needed: deploy.sh runs
# against a fake wp-content folder through lftp's file:// backend.
#
# Run from anywhere after building the theme (composer install + npm run build
# in themes/tailpress):  deploy/tests/run.sh
set -euo pipefail

REPO=$(cd "$(dirname "$0")/../.." && pwd)
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
fails=0

pass() { printf '  ok    %s\n' "$1"; }
fail() { printf '  FAIL  %s\n' "$1"; fails=$((fails + 1)); }
check() { # check "description" command...
    local desc=$1; shift
    if "$@" >/dev/null 2>&1; then pass "$desc"; else fail "$desc"; fi
}
absent() { [ ! -e "$1" ]; }

# A copy of the repo with junk planted where people have left it before.
FIX="$WORK/repo"
mkdir -p "$FIX/plugins" "$FIX/themes"
cp -R "$REPO/deploy" "$FIX/deploy"
rsync -a --exclude node_modules --exclude .kilo --exclude /wp-config.php "$REPO/themes/tailpress/" "$FIX/themes/tailpress/"
cp -R "$REPO"/plugins/ica-* "$FIX/plugins/"
T="$FIX/themes/tailpress"
mkdir -p "$T/.git" "$T/node_modules/vite" "$T/.claude" "$T/.vscode" "$T/inc/old" "$T/graphify-out"
echo 'ref: refs/heads/main' > "$T/.git/HEAD"
echo 'module.exports = 1' > "$T/node_modules/vite/index.js"
echo "<?php define('DB_PASSWORD', 'x');" > "$T/wp-config.php"
echo "<?php define('DB_PASSWORD', 'x');" > "$T/inc/old/wp-config-backup.php"
echo '{"password": "x"}' > "$T/.vscode/sftp.json"
echo 'SECRET=x' > "$T/.env"
echo '{}' > "$T/.claude/settings.local.json"
echo 'dump' > "$T/backup.sql"
echo 'x' > "$T/.DS_Store"
echo 'x' > "$T/debug.log"
echo '{}' > "$T/graphify-out/graph.json"
echo 'x' > "$FIX/plugins/ica-seo/.DS_Store"

echo "package.sh"
PKG="$WORK/site"
if "$FIX/deploy/package.sh" "$PKG" > "$WORK/package.log" 2>&1; then pass "packages the fixture"; else fail "packages the fixture"; cat "$WORK/package.log"; fi
P="$PKG/themes/tailpress"
for f in style.css functions.php index.php page.php header.php footer.php theme.json screenshot.png \
         template-parts/components/hero.php inc/customizer.php src/Pagination.php \
         dist/.vite/manifest.json vendor/autoload_packages.php; do
    check "keeps $f" test -f "$P/$f"
done
for p in ica-compliance/ica-compliance.php ica-seo/ica-seo.php ica-schema/ica-schema.php ica-schema/inc-schema.php; do
    check "keeps plugins/$p" test -f "$PKG/plugins/$p"
done
for f in wp-config.php inc/old/wp-config-backup.php .vscode .env .claude .git node_modules backup.sql \
         .DS_Store debug.log graphify-out resources docs CLAUDE.md README.MD package.json \
         package-lock.json composer.json composer.lock vite.config.mjs app.tsx Tirol-region.html \
         safelist.txt .gitignore .agent .cursor .codegraph; do
    check "drops $f" absent "$P/$f"
done
check "drops plugins/ica-seo/.DS_Store" absent "$PKG/plugins/ica-seo/.DS_Store"
check "every file in the Vite manifest is packaged" python3 -I - "$P" <<'PY'
import json, os, sys
root = sys.argv[1]
manifest = json.load(open(os.path.join(root, "dist/.vite/manifest.json")))
missing = [e["file"] for e in manifest.values() if not os.path.isfile(os.path.join(root, "dist", e["file"]))]
sys.exit(1 if missing or not manifest else 0)
PY
mv "$T/dist" "$WORK/dist-aside"
if "$FIX/deploy/package.sh" "$WORK/site-nodist" >/dev/null 2>&1; then fail "refuses to package without a build"; else pass "refuses to package without a build"; fi
mv "$WORK/dist-aside" "$T/dist"

echo "deploy.sh"
SERVER="$WORK/server/wp-content"
mkdir -p "$SERVER/themes/tailpress/.git" "$SERVER/themes/tailpress/node_modules/vite" \
         "$SERVER/themes/tailpress/dist/assets" "$SERVER/themes/tailpress/dist/.vite" \
         "$SERVER/themes/tailpress/vendor/old" "$SERVER/themes/twentytwentyfive" \
         "$SERVER/plugins/ica-seo" "$SERVER/plugins/akismet" "$SERVER/uploads/2026/11"
S="$SERVER/themes/tailpress"
echo 'old' > "$S/.git/config"
echo 'old' > "$S/node_modules/vite/index.js"
echo "<?php define('DB_PASSWORD', 'x');" > "$S/wp-config.php"
echo 'old' > "$S/CLAUDE.md"
echo 'old' > "$S/header.php"
echo 'body{}' > "$S/dist/assets/app.css"
echo '{}' > "$S/dist/.vite/manifest.json"
echo '<?php' > "$S/vendor/old/legacy.php"
echo 'old' > "$SERVER/plugins/ica-seo/retired.php"
echo '<?php' > "$SERVER/plugins/akismet/akismet.php"
echo 'theme' > "$SERVER/themes/twentytwentyfive/style.css"
echo 'jpeg' > "$SERVER/uploads/2026/11/photo.jpg"
snapshot() { (cd "$WORK/server" && find . -type f -exec shasum {} + | sort -k2); }
before=$(snapshot)

export LFTP_URL="file://$WORK/server" REMOTE_WP_CONTENT="$SERVER"
if DRY_RUN=1 "$FIX/deploy/deploy.sh" "$PKG" > "$WORK/dry.log" 2>&1; then pass "dry run succeeds"; else fail "dry run succeeds"; cat "$WORK/dry.log"; fi
check "dry run changes nothing" test "$before" = "$(snapshot)"
check "dry run lists the junk it would delete" grep -q 'node_modules' "$WORK/dry.log"
check "dry run lists the theme wp-config.php copy" grep -q 'wp-config.php' "$WORK/dry.log"

if DRY_RUN=0 "$FIX/deploy/deploy.sh" "$PKG" > "$WORK/real.log" 2>&1; then pass "deploy succeeds"; else fail "deploy succeeds"; cat "$WORK/real.log"; fi
check "theme on the server matches the package exactly" diff -r "$P" "$S"
check "plugins on the server match the package" diff -r "$PKG/plugins/ica-seo" "$SERVER/plugins/ica-seo"
check "ica-schema uploaded" diff -r "$PKG/plugins/ica-schema" "$SERVER/plugins/ica-schema"
check "junk deleted from the theme" absent "$S/node_modules"
check ".git deleted from the theme" absent "$S/.git"
check "wp-config.php copy deleted" absent "$S/wp-config.php"
check "old fixed-name CSS pruned" absent "$S/dist/assets/app.css"
check "stale vendor file removed" absent "$S/vendor/old/legacy.php"
check "retired plugin file removed" absent "$SERVER/plugins/ica-seo/retired.php"
check "third-party plugin untouched" test "$(cat "$SERVER/plugins/akismet/akismet.php")" = '<?php'
check "other themes untouched" test -f "$SERVER/themes/twentytwentyfive/style.css"
check "uploads untouched" test -f "$SERVER/uploads/2026/11/photo.jpg"
# A real run reports a replaced file as "Removing old file" before uploading it
# again. The summary must count only what is gone: 7 in this fixture (vendor/old,
# .git, CLAUDE.md, node_modules, wp-config.php, app.css, retired.php).
removed_list() { awk '/^Removed from the server/{f=1;next} f&&/^  /{print} f&&!/^  /{exit}' "$1"; }
check "real run counts only deleted files" grep -qx 'Removed from the server: 7' "$WORK/real.log"
check "replaced files aren't listed as removed" test -z "$(removed_list "$WORK/real.log" | grep -E 'header\.php|manifest\.json')"

if DRY_RUN=0 "$FIX/deploy/deploy.sh" "$PKG" > "$WORK/again.log" 2>&1; then pass "second deploy succeeds"; else fail "second deploy succeeds"; cat "$WORK/again.log"; fi
check "second deploy leaves the same result" diff -r "$P" "$S"

# A REMOTE_WP_CONTENT that isn't a wp-content folder as this account sees it
# (such as a path a hosting panel shows, which the SFTP server reads
# differently) must stop the run before anything is uploaded, and show what
# the account sees instead.
WRONG="$WORK/server/clickandbuilds/Site/wp-content"
before=$(snapshot)
for mode in 1 0; do
    if REMOTE_WP_CONTENT="$WRONG" DRY_RUN=$mode "$FIX/deploy/deploy.sh" "$PKG" > "$WORK/wrong-$mode.log" 2>&1; then
        fail "refuses a path without themes/ and plugins/ (DRY_RUN=$mode)"
    else
        pass "refuses a path without themes/ and plugins/ (DRY_RUN=$mode)"
    fi
done
check "creates nothing at the wrong path" absent "$WORK/server/clickandbuilds"
check "leaves the server unchanged" test "$before" = "$(snapshot)"
check "lists what the account sees where it logs in" grep -q '^  wp-content' "$WORK/wrong-1.log"
check "names the setting to fix" grep -q 'set REMOTE_WP_CONTENT' "$WORK/wrong-1.log"
check "explains paths from the login folder" grep -q 'without a leading slash' "$WORK/wrong-1.log"

# A path without a leading slash starts from the folder the account logs in to.
# IONOS SFTP needs this form: clickandbuilds/<site>/wp-content.
before=$(snapshot)
if REMOTE_WP_CONTENT=wp-content DRY_RUN=1 "$FIX/deploy/deploy.sh" "$PKG" > "$WORK/relative.log" 2>&1; then
    pass "accepts a path relative to the login folder"
else
    fail "accepts a path relative to the login folder"; cat "$WORK/relative.log"
fi
check "finds the deployed theme through it" grep -q 'Removed from the server (dry run: would be): 0' "$WORK/relative.log"
check "uploads nothing new through it" grep -q 'Files uploaded (dry run: would be): 0' "$WORK/relative.log"
check "relative dry run changes nothing" test "$before" = "$(snapshot)"

if env -u REMOTE_WP_CONTENT DRY_RUN=1 "$FIX/deploy/deploy.sh" "$PKG" >/dev/null 2>&1; then
    fail "refuses to run without REMOTE_WP_CONTENT"
else
    pass "refuses to run without REMOTE_WP_CONTENT"
fi

echo "smoke-test.sh"
# A small web server stands in for the live site. Its home page is large and
# links the new CSS near the top, like the real one, so a check that stops
# reading at the first match still has to pass.
WWW="$WORK/www"
css=$(python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1]))["resources/css/app.css"]["file"])' "$P/dist/.vite/manifest.json")
mkdir -p "$WWW/wp-content/themes/tailpress/dist/$(dirname "$css")"
home_page() { # home_page <css path under dist/ to link>
    { printf '<!doctype html><link rel="stylesheet" href="/wp-content/themes/tailpress/dist/%s">\n' "$1"
      head -c 1000000 /dev/zero | tr '\0' x; echo; } > "$WWW/index.html"
}
python3 -I -c '
import functools, http.server, sys
handler = functools.partial(http.server.SimpleHTTPRequestHandler, directory=sys.argv[1])
server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), handler)
print(server.server_address[1], flush=True)
server.serve_forever()
' "$WWW" > "$WORK/www.port" 2>/dev/null &
WWW_PID=$!
trap 'kill "$WWW_PID" 2>/dev/null || true; rm -rf "$WORK"' EXIT
for _ in $(seq 50); do [ -s "$WORK/www.port" ] && break; sleep 0.1; done
SITE="http://127.0.0.1:$(head -n1 "$WORK/www.port")"
smoke() { SMOKE_ATTEMPTS=1 SMOKE_DELAY=0 "$FIX/deploy/smoke-test.sh" "$SITE" "$PKG" > "$WORK/smoke.log" 2>&1; }

echo 'body{}' > "$WWW/wp-content/themes/tailpress/dist/$css"
home_page "$css"
if smoke; then pass "passes when the home page links the new CSS"; else fail "passes when the home page links the new CSS"; cat "$WORK/smoke.log"; fi
home_page assets/app.css
if smoke; then fail "fails when the home page links the old CSS"; else pass "fails when the home page links the old CSS"; fi
home_page "$css"
rm "$WWW/wp-content/themes/tailpress/dist/$css"
if smoke; then fail "fails when the new CSS file is missing"; else pass "fails when the new CSS file is missing"; fi
kill "$WWW_PID" 2>/dev/null || true

echo "sftp.example.json"
check "its ignore list covers every deploy exclusion" python3 -I - "$REPO/deploy" <<'PY'
import json, os, sys
d = sys.argv[1]
ignore = set(json.load(open(os.path.join(d, "sftp.example.json")))["ignore"])
patterns = set()
for name in ("exclude-common.txt", "exclude-theme.txt"):
    for line in open(os.path.join(d, name)):
        line = line.strip()
        if line and not line.startswith("#"):
            patterns.add(line.strip("/"))
missing = sorted(patterns - ignore)
if missing:
    print("missing from sftp.example.json:", missing, file=sys.stderr)
sys.exit(1 if missing else 0)
PY

echo
if [ "$fails" -eq 0 ]; then echo "All deploy tests passed."; else echo "$fails deploy test(s) failed."; exit 1; fi

#!/usr/bin/env bash
# Tests for the deploy scripts. No server needed: deploy.sh runs against a fake
# wp-content folder through lftp's file:// backend, and over SFTP through
# OpenSSH's sftp-server when this machine has one.
#
# Run from anywhere after building the theme (composer install + npm run build
# in themes/tailpress):  deploy/tests/run.sh
set -euo pipefail

REPO=$(cd "$(dirname "$0")/../.." && pwd)
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
fails=0
# deploy.sh reports to GitHub Actions through this file; keep the tests' reports here.
export GITHUB_OUTPUT="$WORK/github-output"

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
# Each deployed folder also gets .deploy-manifest, the list of what was deployed.
same() { diff -r -x .deploy-manifest "$@"; }
check "theme on the server matches the package exactly" same "$P" "$S"
check "plugins on the server match the package" same "$PKG/plugins/ica-seo" "$SERVER/plugins/ica-seo"
check "ica-schema uploaded" same "$PKG/plugins/ica-schema" "$SERVER/plugins/ica-schema"
# The list: one line per file, "<time> <sha256> <path in the folder>".
listed() { # listed <package folder> <server folder>: the server's list names every file with its fingerprint
    python3 -I - "$1" "$2/.deploy-manifest" <<'PY'
import hashlib, os, sys
root, listing = sys.argv[1], sys.argv[2]
want = {}
for folder, _, files in os.walk(root):
    for name in files:
        path = os.path.join(folder, name)
        want[os.path.relpath(path, root)] = hashlib.sha256(open(path, "rb").read()).hexdigest()
got = {}
for line in open(listing, encoding="utf-8"):
    t, digest, path = line.rstrip("\n").split(" ", 2)
    got[path] = digest
sys.exit(0 if got == want else 1)
PY
}
check "keeps a list of the theme files it deployed, on the server" listed "$P" "$S"
for p in ica-compliance ica-schema ica-seo; do
    check "keeps a list for plugins/$p too" listed "$PKG/plugins/$p" "$SERVER/plugins/$p"
done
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
check "second deploy leaves the same result" same "$P" "$S"
check "second deploy uploads nothing" grep -qx 'Files uploaded: 0' "$WORK/again.log"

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

echo "deploy.sh uploads only what changed"
# Each package is made the way CI gets one, every file with a new time, and
# goes to a second fake server: only what changed since the last deploy there
# should be uploaded.
fresh() { # fresh <dir>: package the fixture, then give every file a new time
    "$FIX/deploy/package.sh" "$1" > /dev/null
    find "$1" -type f -exec touch {} +
}
D2="$WORK/server2/wp-content"
mkdir -p "$D2/themes" "$D2/plugins"
deploy2() { # deploy2 <package> <log>
    : > "$GITHUB_OUTPUT"
    LFTP_URL="file://$WORK/server2" REMOTE_WP_CONTENT="$D2" DRY_RUN=0 "$FIX/deploy/deploy.sh" "$1" > "$2" 2>&1
}
fresh "$WORK/c1"
if deploy2 "$WORK/c1" "$WORK/c1.log"; then pass "first deploy to an empty server succeeds"; else fail "first deploy to an empty server succeeds"; cat "$WORK/c1.log"; fi
check "the theme on the server matches the package" same "$WORK/c1/themes/tailpress" "$D2/themes/tailpress"
fresh "$WORK/c2"
deploy2 "$WORK/c2" "$WORK/c2.log" || true
check "a new package of the same code uploads nothing" grep -qx 'Files uploaded: 0' "$WORK/c2.log"
check "with nothing uploaded, Cloudflare isn't purged" grep -qx 'purge=false' "$GITHUB_OUTPUT"
echo '<?php // changed' >> "$T/header.php"
fresh "$WORK/c3"
deploy2 "$WORK/c3" "$WORK/c3.log" || true
check "a changed template is the only file uploaded" grep -qx 'Files uploaded: 1' "$WORK/c3.log"
check "the server has the new template" cmp "$WORK/c3/themes/tailpress/header.php" "$D2/themes/tailpress/header.php"
check "a PHP change needs no Cloudflare purge" grep -qx 'purge=false' "$GITHUB_OUTPUT"
mkdir -p "$T/assets/img"
echo '<svg xmlns="http://www.w3.org/2000/svg"/>' > "$T/assets/img/deploy-test.svg"
fresh "$WORK/c4"
deploy2 "$WORK/c4" "$WORK/c4.log" || true
check "a new image is uploaded" cmp "$WORK/c4/themes/tailpress/assets/img/deploy-test.svg" "$D2/themes/tailpress/assets/img/deploy-test.svg"
check "a file Cloudflare caches by a fixed URL needs a purge" grep -qx 'purge=true' "$GITHUB_OUTPUT"
rm "$T/assets/img/deploy-test.svg"
fresh "$WORK/c5"
deploy2 "$WORK/c5" "$WORK/c5.log" || true
check "a removed image is deleted from the server" absent "$D2/themes/tailpress/assets/img/deploy-test.svg"
check "a removed image needs a purge too" grep -qx 'purge=true' "$GITHUB_OUTPUT"
# DEPLOY_ALL=1 puts the server back in step with the package after files there
# were changed by hand.
fresh "$WORK/c5a"
DEPLOY_ALL=1 deploy2 "$WORK/c5a" "$WORK/all.log" || true
all=$(find "$WORK/c5a/themes" "$WORK/c5a/plugins" -type f | wc -l | tr -d ' ')
check "DEPLOY_ALL=1 uploads every file ($all)" grep -qx "Files uploaded: $all" "$WORK/all.log"
# A damaged list must not stop a deploy: that folder's files all go up again.
printf '\xc2\xb2 %s x\nnot a list line\n' "$(printf '%064d' 0)" > "$D2/plugins/ica-seo/.deploy-manifest"
fresh "$WORK/c5b"
if deploy2 "$WORK/c5b" "$WORK/damaged.log"; then pass "a damaged list doesn't stop the deploy"; else fail "a damaged list doesn't stop the deploy"; cat "$WORK/damaged.log"; fi
check "a damaged list re-uploads only that folder" grep -qx "Files uploaded: $(find "$WORK/c5b/plugins/ica-seo" -type f | wc -l | tr -d ' ')" "$WORK/damaged.log"

echo "deploy.sh over SFTP"
SFTP_SERVER=""
for p in /usr/libexec/sftp-server /usr/lib/openssh/sftp-server /usr/libexec/openssh/sftp-server; do
    if [ -x "$p" ]; then SFTP_SERVER=$p; break; fi
done
if [ -z "$SFTP_SERVER" ]; then
    echo "  skip  no OpenSSH sftp-server on this machine"
else
    # OpenSSH's sftp-server runs through lftp's connect program in place of ssh
    # and logs every request, so the test sees how a file gets replaced.
    SROOT="$WORK/sftp-root"
    mkdir -p "$SROOT"
    cp -Rp "$D2" "$SROOT/wp-content"
    printf '#!/bin/sh\ncd "%s" && exec "%s" -e -l DEBUG3 2>>"%s"\n' "$SROOT" "$SFTP_SERVER" "$WORK/sftp.log" > "$WORK/fake-ssh"
    chmod +x "$WORK/fake-ssh"
    deploy_sftp() { # deploy_sftp <package> <log>
        LFTP_URL=sftp://localhost LFTP_CONNECT_PROGRAM="$WORK/fake-ssh" REMOTE_WP_CONTENT=wp-content DRY_RUN=0 \
            "$FIX/deploy/deploy.sh" "$1" > "$2" 2>&1
    }
    echo '<?php // changed over sftp' >> "$T/header.php"
    fresh "$WORK/c6" || true
    if deploy_sftp "$WORK/c6" "$WORK/c6.log"; then pass "deploys over SFTP"; else fail "deploys over SFTP"; cat "$WORK/c6.log"; fi
    check "over SFTP too, only the changed file is uploaded" grep -qx 'Files uploaded: 1' "$WORK/c6.log"
    check "the server has the new template" cmp "$WORK/c6/themes/tailpress/header.php" "$SROOT/wp-content/themes/tailpress/header.php"
    # The old file may only go once the new copy is complete, and the new copy
    # takes its place right after: a page load never finds it missing for longer.
    check "the new copy is uploaded in full before it replaces the old file" python3 -I - "$WORK/sftp.log" <<'PY'
import re, sys
names = {"/themes/tailpress/header.php": "file", "/themes/tailpress/.in.header.php": "temp"}
def kind(path):
    return next((k for suffix, k in names.items() if path.endswith(suffix)), None)
ops = []
for line in open(sys.argv[1]):
    m = re.search(r'\b(open|close|remove name|rename old) "([^"]+)"(?: new "([^"]+)")?', line)
    if m and kind(m.group(2)):
        ops.append((m.group(1), kind(m.group(2))) + ((kind(m.group(3)),) if m.group(3) else ()))
expected = [("open", "temp"), ("close", "temp"), ("remove name", "file"), ("rename old", "temp", "file")]
if ops != expected:
    print("got", ops, file=sys.stderr)
sys.exit(0 if ops == expected else 1)
PY
    check "no temporary upload files are left behind" test -z "$(find "$SROOT" -name '.in.*')"
    fresh "$WORK/c7" || true
    deploy_sftp "$WORK/c7" "$WORK/c7.log" || true
    check "the next deploy over SFTP uploads nothing" grep -qx 'Files uploaded: 0' "$WORK/c7.log"
    # The last deploy's times can be ahead of this machine's clock (another
    # runner's clock, or deploys in quick succession). A changed file must
    # still end up newer than the server's copy: over SFTP, lftp compares only
    # sizes when the local copy is older, and this change keeps the size.
    python3 -I - "$SROOT/wp-content" <<'PY2'
import os, sys
for folder, _, files in os.walk(sys.argv[1]):
    if ".deploy-manifest" not in files:
        continue
    listing = os.path.join(folder, ".deploy-manifest")
    lines = []
    for line in open(listing):
        parts = line.rstrip("\n").split(" ", 2)
        if len(parts) != 3 or not parts[0].isascii() or not parts[0].isdigit():
            continue
        t, digest, path = int(parts[0]) + 3600, parts[1], parts[2]
        os.utime(os.path.join(folder, path), (t, t))
        lines.append(f"{t} {digest} {path}\n")
    open(listing, "w").writelines(lines)
PY2
    python3 -I -c '
import sys
text = open(sys.argv[1]).read()
open(sys.argv[1], "w").write(text.replace("changed over sftp", "changed OVER sftp"))' "$T/header.php"
    fresh "$WORK/c7b" || true
    deploy_sftp "$WORK/c7b" "$WORK/c7b.log" || true
    check "a change that keeps the size is uploaded, even if the last deploy's clock ran ahead" \
        grep -q 'changed OVER sftp' "$SROOT/wp-content/themes/tailpress/header.php"
    check "and it is the only file uploaded" grep -qx 'Files uploaded: 1' "$WORK/c7b.log"
    # A server last deployed by an older deploy.sh: no lists of what was
    # deployed, and every file carries the time it was uploaded, newer than
    # anything in the package. lftp then compares only sizes over SFTP, so a
    # file whose new version kept its size must still be uploaded.
    find "$SROOT" -name .deploy-manifest -exec rm {} +
    python3 -I -c '
import os, sys, time
t = int(time.time()) - 60
for folder, _, files in os.walk(sys.argv[1]):
    for name in files:
        os.utime(os.path.join(folder, name), (t, t))' "$SROOT/wp-content"
    python3 -I -c '
import sys
text = open(sys.argv[1]).read()
open(sys.argv[1], "w").write(text.replace("changed OVER sftp", "CHANGED OVER SFTP"))' "$T/header.php"
    fresh "$WORK/c8" || true
    deploy_sftp "$WORK/c8" "$WORK/c8.log" || true
    check "after older deploys, a file that changed but kept its size is uploaded" \
        grep -q 'CHANGED OVER SFTP' "$SROOT/wp-content/themes/tailpress/header.php"
fi

echo "smoke-test.sh"
# A small web server stands in for the live site. Its home page is large and
# links the new CSS near the top, like the real one, so a check that stops
# reading at the first match still has to pass. A HOME_STATUS file in its root
# makes the home page fail with that status while static files still load.
WWW="$WORK/www"
css=$(python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1]))["resources/css/app.css"]["file"])' "$P/dist/.vite/manifest.json")
mkdir -p "$WWW/wp-content/themes/tailpress/dist/$(dirname "$css")"
echo '/* Theme Name: test */' > "$WWW/wp-content/themes/tailpress/style.css"
home_page() { # home_page <css path under dist/ to link>
    { printf '<!doctype html><link rel="stylesheet" href="/wp-content/themes/tailpress/dist/%s">\n' "$1"
      head -c 1000000 /dev/zero | tr '\0' x; echo; } > "$WWW/index.html"
}
python3 -I -c '
import functools, http.server, os, sys
root = sys.argv[1]
class Handler(http.server.SimpleHTTPRequestHandler):
    def do_GET(self):
        status = os.path.join(root, "HOME_STATUS")
        if self.path.split("?")[0] == "/" and os.path.exists(status):
            self.send_response(int(open(status).read()))
            self.send_header("Content-Length", "0")
            self.end_headers()
            return
        super().do_GET()
    def log_message(self, *args):
        pass
server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(Handler, directory=root))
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
echo 500 > "$WWW/HOME_STATUS"
if smoke; then fail "fails when the home page answers 500"; else pass "fails when the home page answers 500"; fi
check "says how long the home page took" grep -qE 'home page answered 500 in [0-9]+\.[0-9]s' "$WORK/smoke.log"
check "says whether a static file still loads, to tell PHP trouble from server trouble" \
    grep -qE 'style\.css answered 200 in [0-9]+\.[0-9]s' "$WORK/smoke.log"
rm "$WWW/HOME_STATUS"
rm "$WWW/wp-content/themes/tailpress/dist/$css"
if smoke; then fail "fails when the new CSS file is missing"; else pass "fails when the new CSS file is missing"; fi
kill "$WWW_PID" 2>/dev/null || true
wait "$WWW_PID" 2>/dev/null || true # without this, bash reports the kill on stderr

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

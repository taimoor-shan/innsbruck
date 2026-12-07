#!/usr/bin/env bash
# Upload a package made by deploy/package.sh to a WordPress server over SFTP.
#
# Usage: deploy/deploy.sh <package-dir>
#
# The theme folder and each ica-* plugin folder on the server end up identical
# to the package: changed files are uploaded, files that aren't in the package
# are deleted (old builds, .git, node_modules, stray wp-config copies...).
# Nothing else in wp-content is touched.
#
# Only files that changed since the last deploy are uploaded. Each of those
# folders gets a list, .deploy-manifest, of the files deployed into it with
# their SHA-256 and the time the server's copy was given. A file whose content
# matches the list gets that time again, so lftp sees nothing to do; any other
# file gets a newer time, so lftp uploads it. The list is written after the
# folder's files are all up. Without a list (first deploy, DEPLOY_ALL=1) every
# file goes up. A file changed by hand on the server isn't noticed unless its
# size changed; DEPLOY_ALL=1 puts everything back.
#
# The site keeps working while files change. Each file is uploaded under a
# temporary name (.in.<name>) and then takes the old file's place, so a page
# load can't find it half-written. SFTP can't rename onto an existing file, so
# the old one is removed just before the rename: a request that lands in that
# instant can still miss it, but not for the length of an upload. The order
# matters too: vendor first, then the new hashed assets, then templates and
# the manifest that points at the new assets, then old assets are pruned.
#
# After a real run, it says whether Cloudflare needs a purge: only when a
# changed file is one Cloudflare caches under a fixed URL (images, fonts,
# style.css...). PHP output isn't cached there, and changed CSS/JS in dist/
# get new names. On GitHub Actions this is the step output purge=true|false.
#
# Environment:
#   REMOTE_WP_CONTENT  wp-content path as the SFTP account sees it (required).
#                      Without a leading slash it starts from the login folder;
#                      on IONOS: clickandbuilds/<site>/wp-content
#   SFTP_HOST, SFTP_USER, SFTP_PORT (default 22)
#   SFTP_PRIVATE_KEY   private key (preferred) ... or SFTP_PASSWORD
#   SFTP_KNOWN_HOSTS   known_hosts line(s) for the server; when empty the key is
#                      fetched with ssh-keyscan and printed so it can be pinned
#   DRY_RUN=1          print what would change and change nothing (default)
#   DEPLOY_ALL=1       upload every file, not only the ones that changed
#   LFTP_URL           target URL instead of sftp://host (tests use file://)
#   LFTP_CONNECT_PROGRAM  with an sftp:// LFTP_URL, what lftp runs instead of
#                      ssh (tests run OpenSSH's sftp-server through it)
set -euo pipefail

PKG=$(cd "${1:?usage: deploy/deploy.sh <package-dir>}" && pwd)
REMOTE=${REMOTE_WP_CONTENT:?set REMOTE_WP_CONTENT to the wp-content path on the server}
REMOTE=${REMOTE%/}
DRY_RUN=${DRY_RUN:-1}
PORT=${SFTP_PORT:-22}

die() { echo "deploy: $*" >&2; exit 1; }
[ -f "$PKG/themes/tailpress/dist/.vite/manifest.json" ] || die "$PKG is not a package from deploy/package.sh"
case "$PKG$REMOTE${SFTP_USER:-}" in *'"'*) die "paths and user names may not contain double quotes" ;; esac

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
unset LFTP_PASSWORD
SSH=""
OPEN=""

if [ -n "${LFTP_URL:-}" ]; then
    URL=$LFTP_URL
    SSH=${LFTP_CONNECT_PROGRAM:-}
else
    : "${SFTP_HOST:?set SFTP_HOST}" "${SFTP_USER:?set SFTP_USER}"
    URL="sftp://$SFTP_HOST"
    KNOWN="$TMP/known_hosts"
    if [ -n "${SFTP_KNOWN_HOSTS:-}" ]; then
        printf '%s\n' "$SFTP_KNOWN_HOSTS" > "$KNOWN"
    else
        ssh-keyscan -p "$PORT" "$SFTP_HOST" > "$KNOWN" 2>/dev/null || true
        [ -s "$KNOWN" ] || die "could not read the host key of $SFTP_HOST:$PORT"
        echo "::warning::The server's host key isn't pinned. To pin it, save these lines as the SFTP_KNOWN_HOSTS variable:"
        cat "$KNOWN"
        ssh-keygen -lf "$KNOWN" || true
    fi
    SSH="ssh -a -x -o StrictHostKeyChecking=yes -o UserKnownHostsFile=$KNOWN -o ServerAliveInterval=15"
    if [ -n "${SFTP_PRIVATE_KEY:-}" ]; then
        printf '%s\n' "$SFTP_PRIVATE_KEY" > "$TMP/key"
        chmod 600 "$TMP/key"
        SSH="$SSH -o BatchMode=yes -o IdentitiesOnly=yes -i $TMP/key"
        OPEN="-u \"$SFTP_USER,\" -p $PORT"
    elif [ -n "${SFTP_PASSWORD:-}" ]; then
        export LFTP_PASSWORD=$SFTP_PASSWORD
        SSH="$SSH -o PubkeyAuthentication=no"
        OPEN="--env-password -u \"$SFTP_USER\" -p $PORT"
    else
        die "set SFTP_PRIVATE_KEY or SFTP_PASSWORD"
    fi
fi

# Settings and connection shared by every lftp session.
header() { # header [cmd:fail-exit value, default yes]
    echo "set cmd:fail-exit ${1:-yes}"
    echo "set net:max-retries 3"
    echo "set net:reconnect-interval-base 5"
    echo "set net:timeout 30"
    # Upload to .in.<name>, then swap it in for the old file. Without this, lftp
    # deletes the old file first, and page loads during the upload find none.
    echo "set xfer:use-temp-file yes"
    if [ -n "$SSH" ]; then echo "set sftp:connect-program \"$SSH\""; fi
    echo "open $OPEN \"$URL\""
}

# Before changing anything, check that REMOTE is a wp-content folder for this
# account. Paths a hosting panel shows can mean something else over SFTP (on
# IONOS neither of the paths it shows works), and mirroring to a path that
# doesn't exist would upload a second copy there.
{ header; echo "cls -1d \"$REMOTE/themes\" \"$REMOTE/plugins\""; } > "$TMP/check.lftp"
if ! lftp -f "$TMP/check.lftp" > "$TMP/check.log" 2>&1; then
    echo "deploy: no themes/ and plugins/ folders under $REMOTE for this account:" >&2
    sed 's/^/  /' "$TMP/check.log" >&2
    echo "deploy: this is where the account logs in, and what it sees there:" >&2
    { header no; echo "pwd"; echo "cls -1"; } > "$TMP/look.lftp"
    lftp -f "$TMP/look.lftp" 2>&1 | sed 's/^/  /' >&2 || true
    die "set REMOTE_WP_CONTENT to the wp-content path as this account sees it. A path without a leading slash starts from the login folder listed above (on IONOS: clickandbuilds/<site>/wp-content)"
fi

if [ "$DRY_RUN" = 1 ]; then
    DRY="--dry-run"
    echo "DRY RUN: nothing on the server will change."
else
    DRY=""
fi
MIRROR="mirror --reverse --no-perms --parallel=4 --verbose=1 $DRY"
L="$PKG/themes/tailpress"
R="$REMOTE/themes/tailpress"
LIST=".deploy-manifest"

# Fetch the list each folder got at the last deploy. A folder without one
# (first deploy, or the fetch failed) gets every file uploaded.
ROOTS=(themes/tailpress)
for dir in "$PKG"/plugins/*/; do
    if [ -d "$dir" ]; then ROOTS+=("plugins/$(basename "$dir")"); fi
done
mkdir -p "$TMP/deployed" "$TMP/new"
{
    header no
    for root in "${ROOTS[@]}"; do
        echo "get \"$REMOTE/$root/$LIST\" -o \"$TMP/deployed/${root//\//__}\""
    done
} > "$TMP/fetch.lftp"
lftp -f "$TMP/fetch.lftp" > "$TMP/fetch.log" 2>&1 || true

# Give each file in the package the time that makes lftp upload exactly the
# changed ones, and write the new lists. Over SFTP, lftp compares only sizes
# when the local copy is older than the server's, so a changed file has to be
# newer than anything on the server, not just different.
python3 -I - "$PKG" "$TMP" "${DEPLOY_ALL:-0}" "${ROOTS[@]}" <<'PY'
import hashlib, os, re, sys, time

pkg, tmp, upload_all, roots = sys.argv[1], sys.argv[2], sys.argv[3] == "1", sys.argv[4:]
now = int(time.time())

def read_list(path):
    """{path in the folder: (time, sha256)} from the list a deploy left on the server.
    Lines that don't parse, and times more than a day ahead, are skipped: those
    files count as changed."""
    entries = {}
    try:
        with open(path, encoding="utf-8") as f:
            for line in f:
                m = re.fullmatch(r"([0-9]{1,12}) ([0-9a-f]{64}) (.+)", line.rstrip("\n"))
                if m and int(m.group(1)) <= now + 86400:
                    entries[m.group(3)] = (int(m.group(1)), m.group(2))
    except (OSError, UnicodeDecodeError):
        pass
    return entries

def sha256(path):
    digest = hashlib.sha256()
    with open(path, "rb") as f:
        for block in iter(lambda: f.read(1 << 20), b""):
            digest.update(block)
    return digest.hexdigest()

deployed = {root: read_list(os.path.join(tmp, "deployed", root.replace("/", "__"))) for root in roots}
newer = max([now] + [t + 1 for entries in deployed.values() for t, _ in entries.values()])
if upload_all:
    print("DEPLOY_ALL=1: every file counts as changed.")
for root in roots:
    base, old = os.path.join(pkg, root), deployed[root]
    lines, changed, same = [], 0, 0
    for folder, dirs, files in os.walk(base):
        dirs.sort()
        for name in sorted(files):
            path = os.path.join(folder, name)
            if os.path.islink(path):
                continue
            rel = os.path.relpath(path, base)
            digest = sha256(path)
            last_time, last_digest = old.get(rel, (None, None))
            if last_digest == digest and not upload_all:
                t, same = last_time, same + 1
            else:
                t, changed = newer, changed + 1
            os.utime(path, (t, t))
            if "\n" not in rel:
                lines.append(f"{t} {digest} {rel}\n")
    with open(os.path.join(tmp, "new", root.replace("/", "__")), "w", encoding="utf-8") as f:
        f.writelines(lines)
    if old:
        print(f"{root}: {changed} changed or new since the last deploy, {same} unchanged")
    else:
        print(f"{root}: no list from a previous deploy, so every file counts as changed ({changed})")
PY

# A line in the log before each folder: "Step: <folder under wp-content> (note)".
# The summary below reads the folder from it.
step() { echo "echo \"Step: $1\""; }

{
    header
    # 1. PHP dependencies, so new classes exist before templates use them
    step "themes/tailpress/vendor"
    echo "$MIRROR --delete \"$L/vendor\" \"$R/vendor\""
    # 2. new hashed CSS/JS next to the old ones; pages keep loading the old ones
    step "themes/tailpress/dist/assets (new assets)"
    echo "$MIRROR \"$L/dist/assets\" \"$R/dist/assets\""
    # 3. templates and the manifest: pages switch to the new assets. Deletes
    #    everything in the theme folder that isn't in the package.
    step "themes/tailpress (theme)"
    echo "$MIRROR --delete --exclude-glob vendor/ --exclude-glob dist/assets/ --exclude-glob $LIST \"$L\" \"$R\""
    # 4. prune the old assets
    step "themes/tailpress/dist/assets (old assets)"
    echo "$MIRROR --delete \"$L/dist/assets\" \"$R/dist/assets\""
    # The theme is done: record what it now holds. A failed step above stops
    # the script first, and the next deploy uploads the theme's changes again.
    if [ -z "$DRY" ]; then echo "put \"$TMP/new/themes__tailpress\" -o \"$R/$LIST\""; fi
    # 5. our plugins, one folder each; other plugins are never touched
    for dir in "$PKG"/plugins/*/; do
        [ -d "$dir" ] || continue
        name=$(basename "$dir")
        step "plugins/$name"
        echo "$MIRROR --delete --exclude-glob $LIST \"$PKG/plugins/$name\" \"$REMOTE/plugins/$name\""
        if [ -z "$DRY" ]; then echo "put \"$TMP/new/plugins__$name\" -o \"$REMOTE/plugins/$name/$LIST\""; fi
    done
} > "$TMP/script.lftp"

echo "Deploying $PKG to $REMOTE"
lftp -f "$TMP/script.lftp" 2>&1 | tee "$TMP/lftp.log"

# A dry run prints the commands it would run. A real run reports what it did:
# "Transferring file" per upload, "Removing old file" per deletion. lftp can
# also report a replaced file as removed before uploading it again, so only a
# removal with no upload of the same name in the same step is a deletion.
if [ -n "$DRY" ]; then
    uploads=$(grep -c -E "^(put|get) " "$TMP/lftp.log" || true)
    removals=$(grep -E "^rm " "$TMP/lftp.log" || true)
else
    # One line per change, "+ <path>" uploaded or "- <path>" deleted, from wp-content.
    changes=$(awk -v q="'" '
        function flush(i) {
            for (i = 1; i <= k; i++) {
                if (sent[name[i]] > 0) { sent[name[i]]-- } else { print "- " folder name[i] }
            }
            k = 0
            split("", sent)
        }
        function quoted(s) { sub(/^[^`]*`/, "", s); sub(q "$", "", s); return s }
        /^Step: / { flush(); folder = $0; sub(/^Step: /, "", folder); sub(/ \(.*$/, "", folder); folder = folder "/" }
        /^Transferring file `/ { n = quoted($0); sent[n]++; print "+ " folder n }
        /^Removing old (file|directory) `/ { name[++k] = quoted($0) }
        END { flush() }
    ' "$TMP/lftp.log")
    uploads=$(printf '%s\n' "$changes" | grep -c '^+ ' || true)
    removals=$(printf '%s\n' "$changes" | sed -n 's/^- //p')
    # Cloudflare caches files by URL. PHP output isn't cached there, and the CSS
    # and JS in dist/ get new names when they change; anything else that changed
    # (images, fonts, style.css...) is still cached under its old content.
    cached=$(printf '%s\n' "$changes" | sed -n 's/^[-+] //p' | grep -vE '\.php$|^themes/tailpress/(dist|vendor)/' || true)
fi
echo
echo "Files uploaded${DRY:+ (dry run: would be)}: $uploads"
echo "Removed from the server${DRY:+ (dry run: would be)}: $(printf '%s' "$removals" | grep -c . || true)"
if [ -n "$removals" ]; then printf '%s\n' "$removals" | sed 's/^/  /'; fi
if [ -z "$DRY" ]; then
    if [ -n "$cached" ]; then
        purge=true
        echo "Cloudflare needs a purge: these changed files are cached under fixed URLs:"
        printf '%s\n' "$cached" | sed 's/^/  /'
    else
        purge=false
        echo "Cloudflare needs no purge: nothing it caches under a fixed URL changed."
    fi
    if [ -n "${GITHUB_OUTPUT:-}" ]; then echo "purge=$purge" >> "$GITHUB_OUTPUT"; fi
fi

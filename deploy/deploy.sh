#!/usr/bin/env bash
# Upload a package made by deploy/package.sh to a WordPress server over SFTP.
#
# Usage: deploy/deploy.sh <package-dir>
#
# The theme folder and each ica-* plugin folder on the server end up identical
# to the package: changed files are uploaded, files that aren't in the package
# are deleted (old builds, .git, node_modules, stray wp-config copies...).
# Nothing else in wp-content is touched. The order keeps the site working
# while files change: vendor first, then the new hashed assets, then templates
# and the manifest that points at the new assets, then old assets are pruned.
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
#   LFTP_URL           target URL instead of sftp://host (tests use file://)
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

step() { echo "echo \"Step: $1\""; } # a line in the log before each folder

{
    header
    # 1. PHP dependencies, so new classes exist before templates use them
    step vendor
    echo "$MIRROR --delete \"$L/vendor\" \"$R/vendor\""
    # 2. new hashed CSS/JS next to the old ones; pages keep loading the old ones
    step "new assets"
    echo "$MIRROR \"$L/dist/assets\" \"$R/dist/assets\""
    # 3. templates and the manifest: pages switch to the new assets. Deletes
    #    everything in the theme folder that isn't in the package.
    step theme
    echo "$MIRROR --delete --exclude-glob vendor/ --exclude-glob dist/assets/ \"$L\" \"$R\""
    # 4. prune the old assets
    step "old assets"
    echo "$MIRROR --delete \"$L/dist/assets\" \"$R/dist/assets\""
    # 5. our plugins, one folder each; other plugins are never touched
    for dir in "$PKG"/plugins/*/; do
        [ -d "$dir" ] || continue
        name=$(basename "$dir")
        step "plugins/$name"
        echo "$MIRROR --delete \"$PKG/plugins/$name\" \"$REMOTE/plugins/$name\""
    done
} > "$TMP/script.lftp"

echo "Deploying $PKG to $REMOTE"
lftp -f "$TMP/script.lftp" 2>&1 | tee "$TMP/lftp.log"

# A dry run prints the commands it would run. A real run reports what it did,
# and shows a replaced file as "Removing old file" before uploading it again:
# only a removal with no upload of the same name in the same step is a deletion.
if [ -n "$DRY" ]; then
    uploads=$(grep -c -E "^(put|get) " "$TMP/lftp.log" || true)
    removals=$(grep -E "^rm " "$TMP/lftp.log" || true)
else
    uploads=$(grep -c "^Transferring file" "$TMP/lftp.log" || true)
    removals=$(awk '
        function flush(i) {
            for (i = 1; i <= k; i++) {
                if (sent[name[i]] > 0) { sent[name[i]]-- } else { print line[i] }
            }
            k = 0
            split("", sent)
        }
        /^Step: / { flush() }
        /^Transferring file `/ { n = $0; sub(/^Transferring file `/, "", n); sent[n]++ }
        /^Removing old (file|directory) `/ {
            line[++k] = $0; n = $0; sub(/^Removing old (file|directory) `/, "", n); name[k] = n
        }
        END { flush() }
    ' "$TMP/lftp.log")
fi
echo
echo "Files uploaded${DRY:+ (dry run: would be)}: $uploads"
echo "Removed from the server${DRY:+ (dry run: would be)}: $(printf '%s' "$removals" | grep -c . || true)"
if [ -n "$removals" ]; then printf '%s\n' "$removals" | sed 's/^/  /'; fi

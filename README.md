# Innsbruck City Apartments: theme and plugins

Code for https://innsbruck-cityapartments.com. The repo root is `wp-content`,
but git tracks only our own code:

| Path | What it is |
| --- | --- |
| `themes/tailpress/` | The theme (TailPress, Tailwind CSS 4, Vite) |
| `plugins/ica-*/` | Our plugins: `ica-compliance`, `ica-seo`, `ica-schema` |
| `deploy/` | Scripts that package and upload the site |
| `.github/workflows/deploy.yml` | Build, test and deploy |

WordPress core, uploads, backups and third-party plugins stay out of git
(`.gitignore` is a whitelist). Content (pages, posts, SEO fields, settings)
lives in the WordPress database and is edited in WordPress, not here.
`.vscode/sftp.json` and `wp-config.php` can never be committed.

## Working rule

Code changes go through this repo and CI: branch, pull request, `staging`,
then `main`. Production only gets content, SEO and settings changes, made in
WordPress. Nobody edits theme or plugin files on the server.

## Local setup

In the `wp-content` folder of a local WordPress site:

```bash
git init
git remote add origin https://github.com/taimoor-shan/innsbruck.git
git fetch origin
git checkout -f main
```

Then build the theme:

```bash
cd themes/tailpress
composer install
npm ci
npm run build    # or npm run dev for hot reload
```

Activate the three `ica-*` plugins in WordPress to match production.

The old branches (`master`, `blog`, `rebranding` and the others from before
this layout) keep the theme at the repo root. Don't check them out in a
`wp-content` folder: git would scatter theme files into `wp-content`.

## Branches and deploys

| Event | What happens |
| --- | --- |
| Pull request | Build and tests only |
| Push to `staging` | Deploy to the staging site |
| Push to `main` | Deploy to production |
| Actions > Build and deploy > Run workflow | Deploy any branch to staging, or `main` to production; dry run is on by default. Tick "Upload every file" after files on the server were changed by hand |

A deploy:

1. runs `composer install --no-dev`, `npm ci` and `npm run build`
   (`dist/` is built in CI and never committed);
2. packages the deploy-only file set (`deploy/package.sh`; what's left out is
   listed in `deploy/exclude-common.txt` and `deploy/exclude-theme.txt`);
3. uploads the files that changed since the last deploy over SFTP
   (`deploy/deploy.sh`): vendor first, then the new hashed CSS/JS, then
   templates and the manifest, then old assets are removed. Each file goes up
   under a temporary name and then replaces the old one, so a page load never
   finds it half-written. The theme folder and each `ica-*` plugin folder on
   the server end up identical to the package; anything else in them is
   deleted. Nothing else in `wp-content` is touched;
4. purges the Cloudflare cache, only when a changed file is one Cloudflare
   keeps under a fixed URL (images, fonts, `style.css`...). PHP pages aren't
   cached there, and changed CSS/JS get new file names;
5. checks that the home page links the new CSS and that it loads. When it
   doesn't, the log shows how long the home page took and whether
   `style.css` still loads: if it does, PHP or WordPress is failing; if not,
   the server or the network is.

How it knows what changed: each of those folders on the server holds
`.deploy-manifest`, the list of files the last deploy put there with their
SHA-256. A file whose content matches the list is skipped; anything else is
uploaded. A folder without a list (the first deploy) gets every file. A file
changed by hand on the server is only noticed if its size changed, so after
any hand edit, run the workflow with "Upload every file".

`deploy/tests/run.sh` tests steps 2, 3 and 5 and the purge decision against a
fake server folder, and over SFTP when OpenSSH's `sftp-server` is installed.
CI runs it on every build.

## One-time setup

In GitHub, Settings > Environments, create `production` and `staging` and add:

| Name | Kind | Value |
| --- | --- | --- |
| `SFTP_HOST` | secret | IONOS SFTP host |
| `SFTP_USER` | secret | IONOS SFTP user |
| `SFTP_PRIVATE_KEY` | secret | Private key whose public key IONOS accepts (preferred) |
| `SFTP_PASSWORD` | secret | Only if IONOS doesn't accept a key for this account |
| `CF_API_TOKEN` | secret | Cloudflare token with Zone > Cache Purge for this zone |
| `REMOTE_WP_CONTENT` | variable (or secret) | `wp-content` path as this SFTP account sees it. Without a leading slash it starts from the folder the account logs in to. On IONOS that's the web space root, so use `clickandbuilds/InnsbruckCityApartments/wp-content`: neither path on IONOS's SFTP page works over SFTP. The run logs are public like the repo, so use a secret if the path holds anything private |
| `SITE_URL` | variable | e.g. `https://innsbruck-cityapartments.com` |
| `CF_ZONE_ID` | variable | Zone ID from the Cloudflare dashboard |
| `SFTP_KNOWN_HOSTS` | variable | The server's host key line; the first run prints it |
| `CF_PURGE_HOSTS` | variable | Optional: purge only these hosts (e.g. the staging subdomain) |
| `CF_PURGE` | variable | Optional: `always` to purge after every deploy, e.g. if Cloudflare is set to cache HTML pages |
| `SFTP_PORT` | variable | Optional, default 22 |
| `DEPLOY_ENABLED` | variable | `true` to upload; anything else means dry run |

Until `DEPLOY_ENABLED` is `true`, a push only prints what would be uploaded
and deleted. Run a dry run first and read its list of deletions: on the live
site it should remove the old junk in the theme folder (`.git`,
`node_modules`, ...). Until a real deploy has left its lists there, every
file shows as an upload, so the uploads say nothing about the path. If
`REMOTE_WP_CONTENT` has no `themes/` or no `plugins/` folder, the run stops before changing
anything and prints the folders the account sees where it logs in. That check
can't tell one site's `wp-content` from another's, so the dry run's list is
still how you confirm the path is this site's. Judge it by the removals: a dry
run prints `mkdir -p` for every folder it mirrors to, existing or not. Adding a
required reviewer to `production` makes every production deploy wait for an
approval click.

## Tailwind

`themes/tailpress/resources/css/app.css` scans every PHP file in the theme,
the TailPress framework and `plugins/ica-*`. A class built from PHP strings
(like `justify-<?php echo $text_class; ?>` in `hero.php`) is invisible to the
scanner: add every value it can take to the `@source inline(...)` line there.
Built files carry a content hash in their names, so a changed file always has
a new URL.

## Manual SFTP (emergencies only)

`deploy/sftp.example.json` is a template for the VS Code SFTP extension with
the same ignore list as CI. Copy it to `.vscode/sftp.json` in the repo root (the `wp-content` folder),
open that folder in VS Code, fill in the host and user, and upload to staging. Run
`npm run build` first: `dist/` isn't in git. Afterwards, run the workflow
with "Upload every file" so the server matches git again.

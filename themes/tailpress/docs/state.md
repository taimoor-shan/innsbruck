# Project Blackboard — Delta Livings (TailPress Theme)

> This file is the single source of truth for the agent's understanding of the project.
> It is version-controlled and updated after every task. See `.agent/rules/blackboard.md` for the update protocol.

---

## Active Mission

_No active mission. Awaiting next task assignment._

---

## Architecture Decisions

| Decision                             | Rationale                                                                               | Date         |
| ------------------------------------ | --------------------------------------------------------------------------------------- | ------------ |
| WordPress + TailPress (Tailwind CSS) | Rapid theme development with utility-first CSS on a proven CMS                          | Pre-existing |
| Vite for asset compilation           | Fast HMR, modern bundling; content-hashed file names since 2026-12-06 (were stable)     | 2026-02-16   |
| Repo root is wp-content              | Theme and our ica-* plugins in one repo; whitelist .gitignore keeps core, uploads and third-party plugins out | 2026-12-06 |
| Deploy only through GitHub Actions   | CI builds dist/ and vendor/; deploy.sh uploads over SFTP (lftp) only the files that changed since the last deploy (per-folder `.deploy-manifest` with SHA-256), each under a temporary name and then swapped in; Cloudflare is purged only when a changed file has a fixed URL; staging branch -> staging, main -> production | 2026-12-06, changed-files-only 2026-12-07 |
| ACF for custom fields                | Flexible, developer-friendly custom field management for CPTs (Property, Unit, Listing) | Pre-existing |
| Alpine.js for interactivity          | Lightweight reactive JS for accordion, popups, and UI state without a heavy framework   | Pre-existing |
| Contact Form 7 for forms             | Industry-standard WP form plugin; styled to match theme design                          | Pre-existing |
| Swiper.js for carousels              | Performant, touch-friendly carousel used on home and property listing pages             | Pre-existing |

---

## The 'Why' Log

_Record explanations for complex or non-obvious code decisions here._

| File / Function | Why It's Written That Way |
| --------------- | ------------------------- |
| `functions.php` `tailpress_setup_editor_styles()` | Reads the hashed editor stylesheet name from the Vite manifest but passes a theme-relative path, so WordPress reads it from disk instead of an HTTP loopback request. |
| `resources/css/app.css` `@source inline(...)` | `hero.php` builds `justify-*` / `text-*` from its `text` argument; the scanner can't see those classes, so every value is listed. |
| `deploy/deploy.sh` upload order | vendor, then new hashed assets, then templates and manifest, then prune old assets: no page ever points at a file that isn't there yet. |
| `deploy/deploy.sh` `.deploy-manifest` and file times | lftp decides by size and time, and over SFTP it compares only sizes when the local copy is older than the server's. File times from git or from content can therefore skip a changed file of the same size (a rebuilt Vite manifest, Composer's autoloader). The list gives unchanged files the time the server's copy already has, and changed files a time newer than anything on the server. |
| `deploy/deploy.sh` `xfer:use-temp-file` | Without it lftp deletes each old file before uploading the new one, so pages loaded during a deploy can find files missing or half-written. |

---

## Blocking Issues

_Record anything the agent tried and failed to do._

| Issue | Details | Status |
| ----- | ------- | ------ |
| `DISALLOW_FILE_EDIT` not set on production | Cowboy can't reach `wp-config.php` (it sits outside wp-content), its `wp_cli` tool blocks `config set`, and WP-CLI isn't installed on the server. The line has to be added by hand. | Open |
| Production `REMOTE_WP_CONTENT` doesn't reach the live site | Neither path on the IONOS SFTP page works over SFTP; the login-relative `clickandbuilds/InnsbruckCityApartments/wp-content` (no leading slash) does. Note: a dry run prints `mkdir -p` for every target folder, existing or not; only the removals show the path is right. | Resolved 2026-12-06 |
| Site unreachable after the 2026-12-07 deploy (run 47797180066) | Upload finished 10:10:51 UTC (319 files, each deleted, then re-uploaded), full Cloudflare purge 10:10:52; until 10:14:30 five home-page requests timed out after 30 s and one got a 500; the site recovered on its own. Earlier identical deploys answered within 2 s. Cause not found: no PHP error log on this IONOS space and no WP-CLI. The deploy now uploads only changed files and swaps each in whole; the smoke test reports timings and whether `style.css` still loads. | Mitigated; watch the next deploys |
| SFTP password was public | The live theme's `.vscode/sftp.json` held it, readable since 2 Oct. The first real deploy removed the file (404 since 6 Dec); the password still has to be changed in IONOS and in the `SFTP_PASSWORD` secret. | Open |

---

## Technical Debt

_Track hacks, shortcuts, and things that need revisiting._

| Item | Location | Priority |
| ---- | -------- | -------- |
| Local `vendor/tailpress/framework` has untracked patches (Compiler.php, ViteCompiler.php). CI installs stock 5.0.3; the patches aren't needed with hashed file names. | local `vendor/` | Low |
| Branches from before the wp-content layout (master, blog, rebranding, ...) keep the theme at the repo root; don't check them out in wp-content. | git | Low |

---

## Current Context

_Last updated: 2026-12-07_

Deploy pipeline: live server edits reconciled into git (11 theme files, 3 ica plugins), repo re-rooted at wp-content, Tailwind scans plugins and safelists PHP-built classes, Vite hashes file names, GitHub Action builds and deploys over SFTP with Cloudflare purge. See README.md at the repo root.

Production cleanup (2026-12-06, through Cowboy): 65 files removed from the live theme folder: everything in `.claude/`, `.cursor/`, `.agent/` and `.codegraph/`, `CLAUDE.md`, `.DS_Store`, the theme's `wp-config.php` copy and all of `graphify-out/`. Still there until the first real deploy: `.git/` (HTTP 403), `node_modules/`, `.vscode/sftp.json`, notes and source files in the theme root, and the empty dot folders.


First real deploy (2026-12-06 18:33 UTC, run 47686007120): 319 files uploaded, theme junk removed (`.git`, `node_modules`, `.vscode`, notes, sources), Cloudflare purged. The site serves hashed `dist/assets/app-*.css` with `max-w-[750px]`. The run was marked failed only by a smoke-test bug (`printf | grep -q` under pipefail fails on a large page once grep stops reading); fixed with a test, along with the real-run removal count, which counted replaced files as removed.

Changed-files deploy (2026-12-07, branch `claude/deploy-changed-files-only`): uploads only files whose SHA-256 differs from the folder's `.deploy-manifest` on the server, swaps each in whole, purges Cloudflare only when a file with a fixed URL changed (`CF_PURGE=always` forces it), and the workflow's "Upload every file" option re-syncs everything. The first deploy after merging uploads every file once, since the server has no lists yet.

Local repo: on 2026-12-07 the owner deleted `wp-content/.git` by accident. Rebuilt from GitHub (nothing lost: old local branches were already in main; `refs/original` with the pre-scrub history is gone, which is fine). Their uncommitted `hero.php` edit (620px width, 54px heading) was kept.
---

## Next Steps

- Change the SFTP password in IONOS and update the `SFTP_PASSWORD` secret (the old one was public until 6 Dec).
- Turn off Cowboy's file-write tools on production: code now ships only through main and the deploy workflow (owner's rule).
- Add `define( 'DISALLOW_FILE_EDIT', true );` to production `wp-config.php` by hand.
- Create the staging site and its GitHub environment, then the staging branch.
- After the changed-files deploy is merged: the first deploy uploads every file once; check that the next one lists only what changed.
- Optional: pin the server's host key with the `SFTP_KNOWN_HOSTS` variable (each run prints the lines).
- Begin using this blackboard after every task per the rules in `.agent/rules/blackboard.md`.

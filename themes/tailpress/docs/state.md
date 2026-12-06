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
| Deploy only through GitHub Actions   | CI builds dist/ and vendor/, uploads a deploy-only file set over SFTP (lftp), purges Cloudflare; staging branch -> staging, main -> production | 2026-12-06 |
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

---

## Blocking Issues

_Record anything the agent tried and failed to do._

| Issue | Details | Status |
| ----- | ------- | ------ |
| `DISALLOW_FILE_EDIT` not set on production | Cowboy can't reach `wp-config.php` (it sits outside wp-content), its `wp_cli` tool blocks `config set`, and WP-CLI isn't installed on the server. The line has to be added by hand. | Open |
| Production `REMOTE_WP_CONTENT` doesn't reach the live site | Neither path on the IONOS SFTP page works over SFTP. With the Relative path (`/clickandbuilds/InnsbruckCityApartments/wp-content`) the 6 Dec 13:01 dry run would have uploaded all 322 files and removed nothing. With the Absolute path (`/kunden/homepages/NN/dNNNNNNNNN/htdocs/...`) the 18:10 run stopped at the path check. That run showed the account logs in at the web space root (`clickandbuilds/`, `logs/`, `index.html`), and WordPress reports its folder as `/homepages/NN/dNNNNNNNNN/htdocs/clickandbuilds/InnsbruckCityApartments/wp-content` (no `/kunden`). The owner was given the login-relative `clickandbuilds/InnsbruckCityApartments/wp-content`, which the tests show the script handles. Note: a dry run prints `mkdir -p` for every target folder, existing or not; only the removals show the path is right. | Open: waiting for the owner's dry run |
| Live `themes/tailpress/.vscode/sftp.json` is publicly readable and holds an SFTP password | Not on the owner's delete list, so it waits for their go-ahead (the first real deploy also removes it). The password must be changed in IONOS either way: the file has been public since 2 Oct. | Open |

---

## Technical Debt

_Track hacks, shortcuts, and things that need revisiting._

| Item | Location | Priority |
| ---- | -------- | -------- |
| Local `vendor/tailpress/framework` has untracked patches (Compiler.php, ViteCompiler.php). CI installs stock 5.0.3; the patches aren't needed with hashed file names. | local `vendor/` | Low |
| Branches from before the wp-content layout (master, blog, rebranding, ...) keep the theme at the repo root; don't check them out in wp-content. | git | Low |

---

## Current Context

_Last updated: 2026-12-06_

Deploy pipeline: live server edits reconciled into git (11 theme files, 3 ica plugins), repo re-rooted at wp-content, Tailwind scans plugins and safelists PHP-built classes, Vite hashes file names, GitHub Action builds and deploys over SFTP with Cloudflare purge. See README.md at the repo root.

Production cleanup (2026-12-06, through Cowboy): 65 files removed from the live theme folder: everything in `.claude/`, `.cursor/`, `.agent/` and `.codegraph/`, `CLAUDE.md`, `.DS_Store`, the theme's `wp-config.php` copy and all of `graphify-out/`. Still there until the first real deploy: `.git/` (HTTP 403), `node_modules/`, `.vscode/sftp.json`, notes and source files in the theme root, and the empty dot folders.

---

## Next Steps

- Change the SFTP password in IONOS (the old one is public in the live theme's `.vscode/sftp.json`), then delete that file.
- Set production `REMOTE_WP_CONTENT` to `clickandbuilds/InnsbruckCityApartments/wp-content` (no leading slash) and run the dry run again: it must list the old junk for removal. Then set DEPLOY_ENABLED=true.
- First real deploy removes the rest of the junk in the live theme folder (.git, node_modules, .vscode, notes and source files, empty dot folders).
- Add `define( 'DISALLOW_FILE_EDIT', true );` to production `wp-config.php` by hand; create the staging site and push main to staging; turn off Cowboy's file-write tools on production after the first successful deploy.
- Begin using this blackboard after every task per the rules in `.agent/rules/blackboard.md`.

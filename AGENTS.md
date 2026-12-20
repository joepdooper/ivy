# AGENTS.md

Working notes for AI agents and humans changing this project.

## What this repository is

`ivy` is a **composition/distribution repository**, not an application codebase. It assembles a
CMS out of separate Composer packages that live in their own git repositories as sibling
directories, and it owns only the glue: Docker/Podman infrastructure, the SQL schema, core
language files, built public assets, and the manifest/CI files.

The upstream project describes itself as "yet another sleek simple fast CMS with an effortless
template and plugin environment".

## Sibling repositories

`../ivy-roots` — core framework (`Ivy\` namespace).  
`../ivy-cultivate` — dev CLI (`bin/cultivate`).  
`../ivy-base-template`, `../ivy-demo-template`, `../ivy-timeline-template` — templates.  
`../ivy-tags`, `../ivy-contacts`, `../ivy-nextcloud-api` — plugins.  

## Tracked here

- `docker/` — Docker/Podman files, MySQL schema, Apache vhost, PHP config
- `language/en/*.php` — core translation arrays
- `public/` — built CSS/JS, `index.php`, `manifest.json`, media icons
- root — `composer.json`, `composer.lock`, `package.json`, `phpstan.neon`, `.github/workflows/ci.yml`, etc.

## Not tracked here

Everything else is gitignored and installed at `composer install` time:

- `vendor/joepdooper/ivy-roots` — the core framework. **All feature code lives here.** Installed from Packagist/VCS by default. Local developers can symlink it to `../../../ivy-roots/` (see below).
- `vendor/joepdooper/ivy-cultivate` — the dev CLI (`bin/cultivate`). Installed from Packagist/VCS by default.
- `plugins/ivy-*` → **real directories** (copies) of plugin packages.
- `templates/ivy-*` → **real directories** (copies) of template packages.

### Local symlinked workflow (optional)

By default, `composer install` downloads packages from Packagist/VCS as regular directories. If you have the sibling repositories checked out alongside `ivy/` and want symlinks instead (so edits to `../ivy-roots/` are immediately reflected in `vendor/`), add the path repository **locally only** — never commit it:

```bash
composer config --local repositories.ivy path '../ivy-*' --option symlink true --option canonical false
```

This writes to your local Composer config only. CI and fresh clones will install from Packagist/VCS without needing sibling repos present.


## Where to edit — read this first

**Symlinked `vendor/` (opt-in) — writing through it appears to work but lands in the sibling repo.**
If you set up the local path repository (see above), `vendor/joepdooper/ivy-roots/src/...` resolves to `../ivy-roots/src/...`. Editing it there shows no diff in this repository because `vendor/` is gitignored. The edit is real, but it lives in a different repository.

> To change the framework, edit `../ivy-roots/src/` and commit it **in `../ivy-roots`**.

**Copied `plugins/` and `templates/` — writing through it is genuinely lost.**
`plugins/ivy-tags` is a real directory, not a symlink. Editing files there modifies a copy that
`composer install` / `composer update` can overwrite at any time.

> To change a plugin or template, edit the sibling repository (`../ivy-tags/`,
> `../ivy-base-template/`, …) and commit it in that repository.

**Build output** — `public/css/`, `public/js/` and every `dist/` directory are tracked build
output. Edit sources in `css/` and `js/` and rebuild with `cultivate build …` rather than
hand-editing.

## How it works

`public/index.php` boots the app:

```php
require_once __DIR__ . '/../vendor/autoload.php';
require_once __DIR__ . '/../autoloader.php';

(new App)->run();
```

`App::run()` starts the session, builds the container, runs middleware, initialises the
database and auth, loads settings and language, initialises the view engine, then:

1. **Plugins register** (`initPlugins`) — each active plugin adds routes, CSS, JS and hooks.
2. **Templates mount** (`TemplateManager::init` then `register`) — the template adds its own
   routes, views and assets.

Plugins always register before templates mount.

### Public

`public/` holds the front controller, built CSS/JS, manifest and media icons. CSS and JS
sources live in `css/` and `js/` (or in a template/plugin's source tree) and are built into
`public/css/` and `public/js/` via Vite. Never hand-edit `dist/`, `public/css/` or
`public/js/`.

### Templates

A template is a Composer package of type `ivy-template` with PSR-4 root `classes/` (no `src/`
prefix). It provides Latte views, routes, buttons, and assets. Sub-templates can override base
template files by dropping a file at the same relative path.

See `templates/AGENTS.md` for the full authoring guide.

### Plugins

A plugin is a Composer package of type `ivy-plugin` with PSR-4 root `src/classes/`. It
implements `PluginInterface` (`register`, `install`, `uninstall`). A plugin on disk is inert
until a row with `active = 1` exists in the `plugins` table.

See `plugins/AGENTS.md` for the full authoring guide.

**Framework** — `../ivy-roots` has its own `AGENTS.md` covering the core framework code (`Ivy\` namespace). See that file for framework-level guidance.

## Prohibited operations

Do not run any of the following without explicit instruction from the user:

- `git push` (any form — `--force`, `--force-with-lease`, `--tags`, `--delete`)
- `git pull`, `git fetch --prune`
- `git reset --hard`, `git checkout .`, `git restore .`
- `git stash`
- `git rebase`, `git merge` on a shared branch
- `git clean -fdx` — destroys `.env`, `vendor/`, `node_modules/`, `plugins/`, `templates/`.
  `.env` is untracked and unrecoverable.
- `composer update` — may resolve packages from Packagist instead of local siblings, discarding
  uncommitted work. Use `composer install` instead.
- Never edit under `vendor/joepdooper/ivy-roots/`, `plugins/ivy-*` or `templates/ivy-*`.

## Commands

`./vendor/bin/cultivate` is the primary entry point. It hard-refuses to run unless
`APP_ENV=development` is set in `.env`.

| Command | Effect |
|---|---|
| `./vendor/bin/cultivate` (`run`) | Brings up the compose stack, runs `composer install`, `npm install` if needed, starts Vite dev detached. |
| `./vendor/bin/cultivate restart` | `compose down`, then a full `run`. |
| `./vendor/bin/cultivate stop` | `compose down`. |
| `./vendor/bin/cultivate build template:<name>` | Builds a template's assets via Vite into `dist/`. |
| `./vendor/bin/cultivate build plugin:<name>` | Builds a plugin's assets via Vite into `dist/`. |
| `./vendor/bin/cultivate package` | Stages everything into `.package/`, installs with `--no-dev`, zips to `ivy-package.zip`. |

## Services and ports

| Service | Port | Notes |
|---|---|---|
| Apache + PHP | 8080 | Document root `/var/www/public` |
| Vite dev server | 5173 | Runs inside the Node container |
| MySQL | 3306 | Schema seeded from `docker/mysql/ivy.sql` |
| Mailpit UI | 8025 | |
| Mailpit SMTP | 1025 | |

## Configuration

Copy `example.env` to `.env` before first run. Never commit `.env`. Keys are grouped `APP_*`,
`ERROR_*`, `SERVER_*`, `DB_*`, `MAIL_*`, `VITE_*`. `VIEW_ENGINE` selects the template engine
(`blade` switches off Latte).

Backend credentials: `admin@localhost.test` / `000000` grants `super_admin` on first login.

## Git conventions

Default branch is `main`. Feature branches are kebab-case. Commit messages are capitalised,
imperative, two to four words, no prefix, no trailing period, no body. No Conventional Commits,
no emoji, no ticket references. Do not commit unless explicitly asked.

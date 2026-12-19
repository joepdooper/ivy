# AGENTS.md

Working notes for AI agents and humans changing this project.

## What this repository actually is

`ivy` is a **composition/distribution repository**, not an application codebase. It assembles a
CMS out of separate Composer packages that each live in their own git repository as a sibling
directory, and it owns only the glue: Docker/Podman infrastructure, the SQL schema, the core
language files, built public assets, and the manifest/CI files.

The upstream project describes itself as "yet another sleek simple fast CMS with an effortless
template and plugin environment".

### Tracked here (345 files)

| Path | Contents |
|---|---|
| `docker/` | `docker-compose.yml`, `podman-compose.yml`, `Dockerfile`, `mysql/ivy.sql` schema, Apache vhost, `php/custom.ini` |
| `language/en/*.php` | 18 core translation arrays (one per domain: `button`, `error`, `form`, `login`, `plugin`, …) |
| `public/` | Built assets (`css/`, `js/`), `index.php` front controller, `manifest.json`, `media/` icons |
| root | `composer.json`, `composer.lock`, `package.json`, `package-lock.json`, `phpstan.neon`, `autoloader.php`, `.github/workflows/ci.yml`, `README.md`, `LICENSE` |

### Not tracked here

Everything else is gitignored and installed or symlinked at `composer install` time:

- `vendor/joepdooper/ivy-roots` → **symlink** to `../../../ivy-roots/` — the actual framework.
- `vendor/joepdooper/ivy-cultivate` → **symlink** to `../../../ivy-cultivate/` — the dev CLI.
- `plugins/ivy-*` → **real directories** (copies, not symlinks) of separate plugin packages.
- `templates/ivy-*` → **real directories** (copies, not symlinks) of separate template packages.

### Sibling repositories

| Repo | Role |
|---|---|
| `../ivy-roots` | The core framework. Namespace `Ivy\`. **All feature code lives here.** |
| `../ivy-cultivate` | Bash-based dev CLI (`bin/cultivate`). The only task runner. |
| `../ivy-sprout` | Composer installer for ivy packages. |
| `../ivy-base-template` | Base template (`type: base`) — the full frontend/admin surface. |
| `../ivy-demo-template` | Minimal demo sub-template. |
| `../ivy-timeline-template` | Sub-template overriding base includes. |
| `../ivy-tags` | Tags plugin (`type: filter`). |
| `../ivy-contacts` | Contacts plugin (`type: module`). |
| `../ivy-nextcloud-api` | Nextcloud integration (`type: integration`). |
| `../ivy-content` | Content plugin (currently stale against the core). |
| `../ivy-moments` | Moments plugin. |
| `../ivy-items` | Empty scaffold, only a LICENSE. |

Wiring, from `composer.json`:

```json
"repositories": [{ "type": "path", "url": "../ivy-*", "options": { "symlink": true } }],
"extra": {
  "installer-types": ["ivy-plugin", "ivy-template"],
  "installer-paths": {
    "plugins/{$name}":   ["type:ivy-plugin"],
    "templates/{$name}": ["type:ivy-template"]
  }
}
```

`{$name}` is the package name minus the vendor, so `cluys/ivy-tags` installs to
`plugins/ivy-tags`. The `ivy-sprout` installer is required via
`mnsami/composer-custom-directory-installer`.

## Where to edit — read this first

The two ignored paths behave differently, and getting this wrong loses work silently.

**Symlinked `vendor/` — writing through it appears to work but lands in the sibling repo.**
`vendor/joepdooper/ivy-roots/src/...` resolves to `../ivy-roots/src/...`. Editing it there
succeeds and shows no diff in this repository, because `vendor/` is gitignored here. The edit
is real, but it is an uncommitted change in a different repository.

> To change the framework, edit `../ivy-roots/src/` and commit it **in `../ivy-roots`**.

**Copied `plugins/` and `templates/` — writing through it is genuinely lost.**
`plugins/ivy-tags` is a real directory, not a symlink. Editing
`plugins/ivy-tags/src/TagController.php` modifies a copy that `composer install` /
`composer update` can overwrite at any time.

> To change a plugin or template, edit `../ivy-tags/` (or `../ivy-base-template/`, …) and
> commit it in that repository.

`public/css/`, `public/js/` and every `dist/` directory are **build output**. They are tracked
in this repo for the base template's benefit, but regenerate them with
`cultivate build …` rather than hand-editing.

## Prohibited operations

Do not run any of the following without explicit instruction from the user.

This is not generic caution. `ivy/` is one of **thirteen** repositories, and the working copies
of the core, the plugins and the templates are not under version control here. Almost nothing
in this list is recoverable by re-running a command — the recovery path, where one exists, is a
sibling repository that may itself have moved on.

### Git — banned in every `ivy-*` repository

| Command | Why |
|---|---|
| `git push`, in any form — `--force`, `--force-with-lease`, `--tags`, `--delete` | Never write to `origin` unasked. |
| `git pull`, `git fetch --prune` | `ivy` and `ivy-roots` are both on `plugins-composer`; the other eleven repos are on `main`. A pull in one can skew the core against the root repo with no visible error. |
| `git reset --hard`, `git checkout .`, `git restore .` | Silently discards uncommitted work. |
| `git stash` | Moves work somewhere you may not look. |
| `git rebase`, `git merge` on a shared branch | Rewrites history others may have based work on. |

### `git clean -fdx`

Never, in `ivy/`. Measured blast radius (`git clean -ndx`, 120 paths):

```
.env   vendor/   node_modules/
plugins/{ivy-contacts,ivy-nextcloud-api,ivy-tags}/
templates/{ivy-base-template,ivy-demo-template}/
```

Everything there is restorable with `composer install` / `npm install` — **except `.env`**, which
is untracked and whose only surviving template is `example.env`. Any local mail or database
credentials in it are lost outright.

### `composer update`

Never in `ivy/`. The `path` repository is declared `canonical: false` and the plugin
dependencies are pinned to `^0.1.x@alpha`:

```json
{ "type": "path", "url": "../ivy-*", "options": { "symlink": true }, "canonical": false }
```

An update may therefore resolve `cluys/ivy-tags` and friends from Packagist instead of the local
siblings, overwriting the installed working copies with published releases and discarding work
that exists only in `../ivy-tags`. `composer install` honours `composer.lock` and is the safe
verb. This is the most likely way to silently destroy a sibling repository's uncommitted state.

### Never edit working copies in place

No edits under `vendor/joepdooper/ivy-roots/`, `plugins/ivy-*` or `templates/ivy-*`. See
[Where to edit](#where-to-edit--read-this-first) — an edit to `plugins/ivy-tags/src/…` is lost
on the next `composer install`, and an edit through the `vendor/` symlink lands in `../ivy-roots`
uncommitted from this repo.

### Build output

Never hand-edit `dist/**`, `public/css/` or `public/js/`. Edit the sources in `css/` and `js/`
and rebuild with `cultivate build …`. Note the trap: these paths *are* tracked in this repo, so a
stale or partial build produces a diff that looks like an intentional change and will be
committed as one.

### Environment and secrets

- Never commit `.env`. It is gitignored (`.gitignore:1`) and must stay that way.
- Do not work around `cultivate`'s `APP_ENV=development` guard, and do not point the compose
  stack at anything but a local development database.
- `docker/mysql/ivy.sql` is the schema **seed** applied to fresh installs. Schema changes belong
  in a plugin's `install()` Blueprint, not in an edit to the seed file.

## Commands

`./vendor/bin/cultivate` is the primary entry point. It is a **bash script**, not PHP, despite
`ivy-cultivate/composer.json` declaring `psr-4: Ivy\Cultivate\ → src/` — that directory does
not exist. It hard-refuses to run unless `APP_ENV=development` is set in `.env`, and it
auto-detects Podman over Docker, falling back to legacy `docker-compose`.

| Command | Effect |
|---|---|
| `./vendor/bin/cultivate` (`run`) | Default. Checks ports are free, brings up the compose stack, waits for all four containers, runs `composer install` inside the Apache container, `npm install` in the Node container if needed, starts `npm run dev -- --host 0.0.0.0` detached, prints the Mailpit / Vite / ivy URLs. |
| `./vendor/bin/cultivate restart` | `compose down`, then a full `run_dev`. |
| `./vendor/bin/cultivate stop` | `compose down`. |
| `./vendor/bin/cultivate build template:<name>` | Sets `BUILD_PATH=templates/<name>`, clears `dist/`, runs `npx vite build` inside the Node container. |
| `./vendor/bin/cultivate build plugin:<name>` | Same with `BUILD_PATH=plugins/<name>`. |
| `./vendor/bin/cultivate package` | Stages `public/`, `plugins/`, `templates/`, `routes/`, `language/`, `autoloader.php`, `.env` and the Composer manifests into `.package/`, installs with `--no-dev --optimize-autoloader`, zips to `ivy-package.zip`, cleans up. |

### Services and ports

| Service | Port | Notes |
|---|---|---|
| Apache + PHP 8.5 | 8080 | Document root `/var/www/public` |
| Vite dev server | 5173 | Runs inside the Node container |
| MySQL | 3306 | Schema seeded from `docker/mysql/ivy.sql` |
| Mailpit UI | 8025 | |
| Mailpit SMTP | 1025 | |

### Frontend

```
npm run dev      # vite, live reload (vite-plugin-live-reload)
npm run build    # vite build, requires BUILD_PATH
npm run preview
```

Dependencies: **Vite 7**, **Tailwind CSS 4** via `@tailwindcss/vite`, **daisyUI 5**,
`sortablejs`, `callbackhooks`.

### Backend credentials

`admin@localhost.test` / `00000` grants `super_admin` on first login. To change them: set the
email on the profile page, log out via `/admin/logout`, then set the password via
`/admin/reset`.

### Configuration

Copy `example.env` to `.env` before first run. Keys are grouped `APP_*`, `ERROR_*`, `SERVER_*`,
`DB_*`, `MAIL_*`, `VITE_*`. `VIEW_ENGINE` selects the template engine (`blade` switches off
Latte).

## Quality gates

CI is `.github/workflows/ci.yml` and runs on every push and pull request:

1. `composer validate --strict`
2. `composer check-platform-reqs`
3. `vendor/bin/pint` — **write mode, not `--test`**
4. PHPStan at **level 8**

Two things to internalise:

- **CI runs Pint in write mode.** A style violation will not fail the build; it will appear as
  an unexpected diff. Run `vendor/bin/pint` yourself before committing, or `vendor/bin/pint --test`
  if you want a hard local gate.
- **The PHPStan level lives in CI, not in `phpstan.neon`.** The config only sets `paths` and
  `scanDirectories`. `ivy-roots` has its own CI that runs `phpstan analyse src/ --level=8`
  directly against the core — that is the real static-analysis gate.

`phpstan.neon` as written:

```neon
parameters:
    paths:
        - templates
    scanDirectories:
        - vendor/joepdooper/ivy-roots/src
```

See [Pitfalls](#pitfalls--read-before-you-copy-existing-code) for why this is close to a no-op.

## Code style

**There is no `pint.json` in any of the thirteen `ivy-*` repositories.** Formatting therefore
follows whatever Pint's built-in defaults are, which resolve to the `laravel` preset. Nothing
pins this, so treat the conventions below as the contract and Pint as the enforcement.

### Do not introduce these

- **`declare(strict_types=1)` — zero occurrences in 116 core files.** Adding it to new files is
  a semantic change, not a style one: it makes every scalar parameter and return in that file
  strict, which will reject loose values arriving from templates and plugins.
- **PHP attributes — none anywhere**, including `#[\Override]`.
- **Blank-line-separated property blocks.** Consecutive properties are written with no blank
  line between them.
- **Grouped or blank-line-separated imports.** All imports are alphabetised
  case-insensitively in one flat block.

### Pint `laravel` specifics you will otherwise get wrong

- `new Foo` **without parentheses** for no-argument instantiation. This is the single most
  common deviation from PSR-12 in this codebase.
- `! $foo` **with** a space after the negation operator.
- String concatenation tight: `'a'.$b`, no spaces.
- Empty bodies and empty constructors on one line: `) {}`.
- Trailing comma in multi-line parameter and array lists.
- 4-space indent, braces on the same line, `) {` for multi-line signatures, final newline, LF.

### Docblocks

Used only where they carry information — generics, `@throws`, `@method`, `@property`. Trivial
methods have none. Roughly 74 `@throws` annotations exist, so on core code, throw annotations
are expected.

**Align docblock tags with two spaces.** This is Pint's `phpdoc_align` output and is the most
distinctive formatting trait in the codebase:

```php
/**
 * @param  array<string>  $collection
 * @param  array<string, mixed>  $settings
 */
```

The existing code is not 100% consistent here (`SearchService` uses two spaces,
`PaginationService` uses one). New code should use two.

### `final` and `readonly`

`final` is reserved for stateless utilities and DTOs — `Path`, `QueryBuilder`, `PackagistClient`,
`ButtonRenderer`, `PluginInfo`, `ComposerRunner`, `ValidationResult`. It is **not** applied to
services, controllers, forms, policies or entities. Do not "final everything"; it would diverge
from 93 of 100 classes.

`readonly` is used for value objects, usually as `final readonly class` with constructor
property promotion. It also appears standalone (`Redirector`) and as a promoted
`public readonly` property in a non-readonly class (`PaginationState`) — pick what fits rather
than forcing uniformity.

### The modern DTO pattern to copy for new value objects

Note this excerpt is **abridged** — the real `PluginInfo` has six more promoted properties and
`$url` is required. Copy the *shape*, not the parameter list.

```php
final readonly class PluginInfo
{
    public function __construct(
        public string $name,
        public string $interface,
        public ?string $version,
        public array $collection = [],
        public array $settings = [],
    ) {}
}
```

Named arguments are used at construction sites where the argument list is long or ambiguous:

```php
return new ValidationResult(
    valid: false,
    errors: $this->validator->getErrors(),
    old: $data
);
```

### File-level layout

`<?php`, blank line, `namespace X;`, blank line, imports, blank line, type declaration. Imports
global classes (`use Throwable;`, `use RuntimeException;`) rather than using inline `\` prefixes.

## Architecture

`ivy-roots/composer.json` declares `"psr-4": { "Ivy\\": "src/" }`. PSR-4 is respected strictly:
filename equals type name, namespace equals directory, one type per file, verified across all
116 core files.

### Layering

The core is split into four bounded contexts plus a shared kernel. Each context repeats the
same internal layering:

```
Ivy\Shared\Core        bootstrap: App, Path, Language
Ivy\Shared\Base        abstract bases: Controller, Entity, File, Form, Policy
Ivy\Shared\Traits      cross-cutting Has* traits
Ivy\Shared\Domain      Collection, Enum, Exception, ValueObject
Ivy\Shared\Infrastructure  Cast, Composer, Database, Http, Manager, Service
Ivy\Shared\Presentation     Listing, Middleware, Routing, Rule, Validation

Ivy\Plugin\    Application/{Contracts}, Domain/{Entity,Enum,Exception,Policy},
               Infrastructure/{Manager,Metadata,Registry,Service}, Presentation/{Controller,Form}
Ivy\Setting\   Application/{Contracts}, Domain/{Entity,Handler,Policy},
               Infrastructure/{Registry}, Presentation/{Controller,Form,Rule}
Ivy\Template\  Application/{Asset,Contracts,Handler}, Domain/{Entity,Enum,Policy},
               Infrastructure/{Manager,Renderer,Service}, Presentation/{Controller,Form,Tag,View/Engine}
Ivy\User\      Application/Service, Domain/{Entity,Exception,Policy}, Presentation/{Controller,Form,Rule}
```

Rules that hold in practice:

- **Domain never depends on Presentation.** Dependencies point inward.
- Interfaces live in `Application/Contracts/`, with one exception at
  `Setting/Domain/Handler/`.
- `Ivy\User` has no `Infrastructure/` layer; it uses `Ivy\Shared\Infrastructure`.
- Abstract base classes are in `Ivy\Shared\Base`, traits in `Ivy\Shared\Traits`.
- `Ivy\Shared\Core` is bootstrap-only and must not import from higher layers.

### Naming

Concrete classes are StudlyCase with no suffix: `App`, `AuthService`, `SearchService`,
`PaginationService`, `Redirector`, `HookManager`. Suffixes carry the role: `*Controller`,
`*Form`, `*Policy`, `*Rule`, `*Service`, `*Manager`, `*Exception`, `*Registry`, `*Factory`,
`*Loader`, `*Builder`, `*Cast`, `*Handler`, `*Engine`, `*Tag` / `*Node`. Contracts take an
`Interface` suffix; traits take a `Has*` prefix (`HasFilters`, `HasPagination`, `HasPolicies`,
`HasSearching`, `HasSorting`).

### Eloquent models

Models are thin and extend `Ivy\Shared\Base\Entity` (itself an Eloquent model). Because
Eloquent access is magic, properties are documented with class-level `@property` PHPDoc rather
than typed properties, and `$fillable` lists one entry per line:

```php
/**
 * @property int $id
 * @property string $email
 */
class User extends Entity
{
    use HasPolicies;

    public $timestamps = false;

    protected $fillable = [
        'email',
        'username',
    ];
}
```

Database access is Illuminate 13.5's Eloquent, but the application is booted through a bare
`Illuminate\Container` rather than the Laravel framework skeleton. There is no `artisan`, no
config directory, no facades.

## Boot sequence

`public/index.php` is three meaningful lines:

```php
require_once __DIR__ . '/../vendor/autoload.php';
require_once __DIR__ . '/../autoloader.php';

(new App)->run();
```

`App::run()` in `Ivy\Shared\Core\App` performs, in order:

1. `guardUploadLimits()`, then `Dotenv::createImmutable()->load()`
2. `SessionManager::start()`
3. Build the Illuminate `Container` and `Request::createFromGlobals()`
4. Middleware pipeline: `RequestNormalizer`, then `CsrfVerifier`
5. `ErrorManager::setErrorReporting()`, `SecurityManager::setSecurityHeaders()`
6. `initDatabase()` from the `DB_*` env vars
7. `new AuthService`, bound into the container
8. `RouterManager::router()`
9. `Info::stash()`, `Setting::stash()` — settings loaded into memory
10. `LanguageManager::init()`
11. View engine chosen by `VIEW_ENGINE`: `BladeEngine`, or `LatteEngine` by default
12. **`initPlugins($auth)`**
13. **`TemplateManager::init()`, then `TemplateManager::register($auth)`**
14. `SettingRegistry::define('Minify CSS' | 'Minify JS', …)`
15. `$pipeline->handle($request, fn () => $this->router->run())`, with 403/413/500 mapped to
    error handlers

**Plugins register at step 12, templates at step 13.** A plugin therefore always adds its
routes, CSS, JS and hooks before the template mounts its own. Exploit this ordering rather than
fighting it.

## Extension points

Two contracts, identical in shape:

```php
interface PluginInterface
{
    public function register(AuthService $auth): void;
    public function install(): void;
    public function uninstall(): void;
}
```

`Ivy\Template\Application\Contracts\TemplateInterface` is the same. There is no abstract base
class for plugins — `register()` implementations call the registries directly.

### Discovery is database-driven, not filesystem-driven

```php
$plugins = Plugin::query()->select('name', 'interface')->where('active', 1)->get();

foreach ($plugins as $p) {
    if (! $p->interface || ! class_exists($p->interface)) { continue; }
    $plugin = new $p->interface;
    if ($plugin instanceof PluginInterface) { $plugin->register($auth); }
}
```

The `plugins` table holds `package`, `interface`, `version`, `version_channel`, `type`, `url`,
`status`, `active`. **A plugin present on disk is completely inert until a row with
`active = 1` exists.** Adding a plugin directory does nothing on its own.

`interface` is populated at install time from `extra.ivy.interface` in the plugin's
`composer.json`, fetched via the Packagist p2 API.

### Registries available inside `register()`

| API | Purpose |
|---|---|
| `Route::mount($prefix, fn () => …)` | Group routes under a prefix; delegates to `Bramus\Router` |
| `HookManager::add($tag, $fn, $priority = 10, $args = 1)` / `HookManager::do($tag, …$args)` | WordPress-style actions over `bainternet/php-hooks` |
| `AssetManager::addCSS/addJS/addModule($path)` | Queue assets; emitted by `index.latte` |
| `SettingRegistry::define($key, ['handler' => …])` | Register a setting whose `updated` event fires a handler |
| `ItemRegistry::register()` | Item-type registration |

`HookManager` dispatches to Latte via `{hook('tag_name')}`. See the pitfall below — no shipped
template currently calls it.

### Install and uninstall

`Ivy\Plugin\Infrastructure\Manager\PluginManager` implements both as `static`. Install order:
authorize → fetch package data from Packagist → `getMissingDependencies()` →
`class_exists($interface)` → instantiate → assert `instanceof PluginInterface` → `install()` →
set status `INSTALLED`. Any exception sets status `FAILED` and rethrows as `PluginException`.

**Schema creation belongs in `install()`** — use
`Illuminate\Database\Capsule\Manager as Capsule` with a `Blueprint`. `ivy-tags` creates
`tags` and `entity_tags`; `ivy-nextcloud-api` creates `nextcloud_apis`.

Lifecycle statuses are the backed enum `Ivy\Plugin\Domain\Enum\PluginStatus`: `pending`,
`downloading`, `downloaded`, `installing`, `installed`, `activating`, `active`, `failed`,
`canceled`. `PluginController::status()` drives transitions and `include/plugin.status.latte`
polls it with `ts-trigger="load delay 500"`.

### Schema

`docker/mysql/ivy.sql` defines `users`, `profiles`, `settings`, `infos`, `templates`,
`plugins`, plus the `delight-im/auth` tables: `users_confirmations`, `users_otps`,
`users_remembered`, `users_resets`, `users_throttling`, `users_audit_log`.

## Authoring a plugin

A plugin is a standalone Composer package with `"type": "ivy-plugin"`:

```json
{
  "name": "cluys/ivy-tags",
  "type": "ivy-plugin",
  "license": "MIT",
  "require": { "php": ">=8.5.6" },
  "autoload": { "psr-4": { "Cluys\\Plugin\\Tags\\": "src/classes/" } },
  "extra": {
    "ivy": {
      "name": "Tags",
      "type": "filter",
      "interface": "Cluys\\Plugin\\Tags\\TagInterface"
    }
  }
}
```

`extra.ivy.type` is one of `module`, `filter`, `integration`. Note the PSR-4 root is
**`src/classes/`** for plugins.

Layout, from `ivy-tags`:

```
ivy-tags/
├── composer.json
└── src/
    ├── classes/          TagInterface.php  (implements PluginInterface)
    │                     Tag.php  TagController.php  TagForm.php  TagPolicy.php  TagTrait.php
    ├── template/         index.latte  tag.latte
    ├── language/en/      tags.php
    ├── css/              tag.css
    └── dist/             build output → published to public/plugins/<name>/css
```

Translation files follow `<plugin>.<file>.<key>` in templates, so
`{text('tags.tags.none_defined')}` resolves to
`plugins/tags/language/en/tags.php`.

## Authoring a template

A template is `"type": "ivy-template"` with PSR-4 **`classes/`** at the package root — note
there is **no `src/` prefix**, unlike plugins:

```json
"autoload": { "psr-4": { "Cluys\\Template\\Base\\": "classes/" } },
"extra": { "ivy": { "type": "base" } }
```

`extra.ivy.type` is `base` or `sub`.

```
ivy-base-template/
├── composer.json
├── info.json
├── classes/BaseTemplate.php
├── index.latte          root <html> shell; emits {cssFiles()}{jsFiles()}{moduleFiles()}
├── head.latte  body.latte
├── include/             header, main, footer, message, pagination, plugin.status, search, …
├── buttons/             button.<type>.latte
├── admin/               plugin, plugin.catalog, template, template.catalog, info,
│                        setting, user, profile
├── user/                login, logout, register, reset
├── errors/              error.latte  forbidden.latte  page_not_found.latte
├── routes/              web.php  admin.php  user.php  error.php   (plain PHP)
├── css/style.css        Tailwind source — edit this
├── js/template.js       JS source — edit this
└── dist/                vite output → published to public/
```

### Latte conventions

Files are `*.latte`, snake_case, in role-based directories. Plugin-supplied components use
dotted names to group a component with its variants (`modal.contact.latte`,
`modal.profile.latte`).

Two include styles, resolving differently:

- `{include file('include/header.latte')}` — resolved through `TemplateManager::file()`, which
  searches sub-template directory → base-template directory → project root. **This is how a
  sub-template overrides a base template: drop a file at the same relative path.**
- `{include 'modal.contact.latte', key: $x}` — relative to the current template only.

### The `{button}` tag

`ButtonTag` compiles to a file lookup, so button types are files, not code:

```php
$file = TemplateManager::file('buttons/button.' . ($args['type'] ?? 'default') . '.latte');
```

The tag arguments become template variables in the partial. Existing types:

```
close  confirm  delete  link  remove  save  sort  sort.link  submit  switch  upload  visible
```

Adding `buttons/button.<new>.latte` is the entire registration step.

### Available Latte functions

Registered in `LatteEngine::registerFunctions()`:

```
authProfile  authRoles  authUser  can  canEditAsAdmin  canEditAsEditor  canEditAsSuperAdmin
csp  csrf  cssFiles  doesUserHaveRole  enabled  file  hook  icon  info  isLoggedIn
isPluginActive  jsFiles  media  moduleFiles  monthName  now  parseDate  path  route  setting
text  value  queryUrl
```

`route` is registered twice; the second definition wins and behaves as a URL builder
`route(?string $path, array $params = [])` that preserves the existing query string.
`{queryUrl([...])}` builds a query string from the current request's parameters.

### Translation keys

- Core strings: `<file>.<key>`, two segments, from `language/en/<file>.php`.
- Plugin strings: `<plugin>.<file>.<key>`, three segments, from
  `plugins/<firstKey>/language/<lang>/<secondKey>.php`.

Substitution uses `:placeholder` tokens with case-aware upper/title transformation.

## Assets

Tailwind CSS 4 with daisyUI 5, wired through the `@tailwindcss/vite` plugin rather than a
PostCSS config.

`vite.config.js` walks `BUILD_PATH` recursively and treats **every `.css` and `.js` file as an
entry point**, keyed by its path minus extension, emitting to `<base>/dist` with
`emptyOutDir: true` and `copyPublicDir: false`. That flat mapping is why output lands at
`dist/css/style.css` and `dist/js/template.js` — you do not configure entry points, you place
files.

In dev, Vite serves assets and `TemplateManager::asset()` rewrites paths to the Vite host. In
production `AssetPublisher::publishTemplate()` copies `dist/` into `public/`.

Edit sources in `css/` and `js/`. Never edit `dist/` or `public/css`, `public/js`.

## Pitfalls — read before you copy existing code

These are real, current inconsistencies. Work around them; do not propagate them.

**1. `info.json` is vestigial.** `PluginInfoLoader::load()` reads `composer.json`, not
`info.json`, and `App::initPlugins()` only ever reads the `name` and `interface` DB columns. The
`interface` field in `info.json` is **wrong in all three installed plugins**. Do not add
metadata there. Templates still keep an `info.json` for `name`/`url`/`version`/`description`.

**2. The root `autoloader.php` resolves nothing.** It maps a namespace to
`plugins/<lowercased-namespace>/classes/`, but the installed plugins live at
`plugins/ivy-tags/src/classes/`, so every lookup misses and is silently swallowed by the
`file_exists` guard. Composer PSR-4 is the only autoloading that works. Treat `autoloader.php`
as legacy for the old layout.

**3. Plugin classes are split across two namespaces.** In `ivy-tags` the entry class is
`Cluys\Plugin\Tags\TagInterface` while `TagController`, `Tag`, `TagForm`, `TagPolicy` and
`TagTrait` are all in the bare namespace `Tags`. No PSR-4 prefix covers the latter, and
`autoloader.php` does not either — they resolve only because routes reference them by FQCN
string (`'\Tags\TagController@index'`) and instantiate them lazily. **Failures therefore surface
at request time, not boot time.** The same pattern holds for `Contacts` and `NextcloudApi`.
Put new classes under the package's declared PSR-4 root.

**4. Hardcoded paths in plugin code do not match installed locations.**
`AssetManager::addCSS('plugins/tags/css/tag.css')` and
`View::render(Path::get('PLUGINS_PATH').'tags/template/index.latte')` point at a directory
layout that no longer exists. Resolve through the `Plugin` row's `url` or a `PluginService`
helper rather than string literals.

**5. No template calls `{hook()}`.** The plumbing is complete end to end —
`HookManager::add`/`do` wrapping `bainternet/php-hooks`, exposed to Latte as
`$this->latte->addFunction('hook', …)` in `LatteEngine` — but grepping every `.latte` across
`ivy-base-template`, `ivy-demo-template` and `ivy-timeline-template` yields **zero** firing
points. A plugin that registers `after_footer` gets nothing rendered. If you rely on a hook,
verify the template actually invokes it, and consider adding the firing point to
`include/footer.latte`.

**6. Root-repo PHPStan is nearly a no-op.** `paths: [templates]`, but `templates/` is
gitignored and therefore empty in CI; `ivy-roots/src` is only in `scanDirectories`, which
supplies symbols without analysing them. The genuine level-8 gate is
`../ivy-roots/.github/workflows/ci.yml`. **Put code that must be statically analysed in
`../ivy-roots/src/`.**

**7. `PluginManager` and `BladeEngine` contain committed dead code.** Roughly 40 commented-out
lines in `PluginManager` (collection support, transaction wrapping, `AssetPublisher` calls) and
three `// TODO: Implement …` markers in `BladeEngine`. The live path is only:
dependency check → `install()` → status update. Do not read the commented code as intended
design, and do not add more.

**8. One PSR-4 violation in the core.**
`../ivy-roots/src/Template/Domain/Enum/TemplateStatus.php` declares
`namespace Ivy\Plugin\Domain\Enum;` while living under `Template/Domain/Enum/`, and is a
byte-for-byte duplicate of `PluginStatus.php`. Do not use it as a template for new enums.

**9. `ivy-content` targets a removed core.** It still references `Ivy\Manager\*` and
`Ivy\Core\Contracts\PluginInterface`, neither of which exists in the current `ivy-roots`. Do
not copy from it.

**10. Adding a `pint.json` reformats the whole codebase.** The `laravel` preset is currently
unpinned by any file. If you add a config, add it to **both** `ivy/` and `ivy-roots/` — they
are separate Composer packages with separate CI pipelines — and expect a large diff.

## Git conventions

This section is about *how to write a commit message*. Which git operations are off-limits is
covered separately in [Prohibited operations](#prohibited-operations) — read that one first.

Default branch is `main`. Feature branches are kebab-case (`plugins-composer`).

Commit messages are **capitalised, imperative, two to four words, no prefix, no trailing
period, and no body**:

```
Update
Fix PHPStan
Add contacts plugin
Pint fixes
Merge pull request #34 from joepdooper/new-core
```

No Conventional Commits, no emoji, no ticket references, no `Co-authored-by` or
`BREAKING CHANGE` trailers. New repositories start with `Initial commit`; new plugins and
templates use `Add plugin` or `Add files`. The most recent thirty commits in this repository are
all literally `Update`.

Do not commit unless explicitly asked.
# AGENTS.md — Plugins

This file describes how a plugin package should be structured. It applies to sibling
repositories like `../ivy-tags`, `../ivy-contacts`, and `../ivy-nextcloud-api`. Do not edit
plugins in `plugins/` directly — they are copies installed by Composer; edit the sibling repo
and commit it there.

## Package type

A plugin is a Composer package with `"type": "ivy-plugin"`:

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

- PSR-4 root is **`src/classes/`** for plugins.
- `extra.ivy.type` is one of `module`, `filter`, `integration`.
- `extra.ivy.interface` is the fully-qualified class name that implements `PluginInterface`.

## Layout

```
plugin-package/
├── composer.json
└── src/
    ├── classes/                   TagInterface.php  (implements PluginInterface)
    │                             TagController.php  TagForm.php  TagPolicy.php
    │                             Tag.php  TagTrait.php
    ├── template/                  index.latte  tag.latte
    ├── language/en/               tags.php
    ├── css/                       tag.css
    └── dist/                      build output → published to public/plugins/<name>/css
```

## PluginInterface

```php
interface PluginInterface
{
    public function register(AuthService $auth): void;
    public function install(): void;
    public function uninstall(): void;
}
```

There is no abstract base class — `register()` implementations call the registries directly.

## Discovery is database-driven

The `plugins` table holds `package`, `interface`, `version`, `version_channel`, `type`, `url`,
`status`, `active`. **A plugin present on disk is completely inert until a row with
`active = 1` exists.** Adding a plugin directory does nothing on its own.

`interface` is populated at install time from `extra.ivy.interface` in the plugin's
`composer.json`, fetched via the Packagist p2 API.

## Registries available inside `register()`

| API | Purpose |
|---|---|
| `Route::mount($prefix, fn () => …)` | Group routes under a prefix |
| `HookManager::add($tag, $fn, $priority = 10, $args = 1)` / `HookManager::do($tag, …$args)` | WordPress-style actions |
| `AssetManager::addCSS/addJS/addModule($path)` | Queue assets |
| `SettingRegistry::define($key, ['handler' => …])` | Register a setting |
| `ItemRegistry::register()` | Item-type registration |

`HookManager` dispatches to Latte via `{hook('tag_name')}`. No shipped template currently calls
it.

## Install and uninstall

`Ivy\Plugin\Infrastructure\Manager\PluginManager` implements both as `static`. Install order:
authorize → fetch package data from Packagist → dependency check → instantiate → assert
`instanceof PluginInterface` → `install()` → set status `INSTALLED`. Any exception sets status
`FAILED` and rethrows as `PluginException`.

**Schema creation belongs in `install()`** — use
`Illuminate\Database\Capsule\Manager as Capsule` with a `Blueprint`. `ivy-tags` creates
`tags` and `entity_tags`; `ivy-nextcloud-api` creates `nextcloud_apis`.

Lifecycle statuses are the backed enum `Ivy\Shared\Domain\Enum\Status`: `pending`,
`downloading`, `downloaded`, `installing`, `installed`, `activating`, `active`, `failed`,
`canceled`.

## Translation files

Translation files follow `<plugin>.<file>.<key>` in templates, so
`{text('tags.tags.none_defined')}` resolves to
`plugins/tags/language/en/tags.php`.

## Pitfalls

1. **`info.json` is vestigial.** `PluginInfoLoader::load()` reads `composer.json`, not
   `info.json`, and `App::initPlugins()` only ever reads the `name` and `interface` DB columns.
   The `interface` field in `info.json` is wrong in installed plugins. Do not add metadata
   there.

2. **The root `autoloader.php` resolves nothing.** It maps a namespace to
   `plugins/<lowercased-namespace>/classes/`, but installed plugins live at
   `plugins/ivy-tags/src/classes/`, so every lookup misses. Composer PSR-4 is the only
   autoloading that works.

3. **Hardcoded paths do not match installed locations.** Resolve through the `Plugin` row's
   `url` or a `PluginService` helper rather than string literals like
   `plugins/tags/css/tag.css`.

4. **Classes split across two namespaces is an anti-pattern.** In `ivy-tags` the entry class is
   `Cluys\Plugin\Tags\TagInterface` while controllers and entities are in the bare namespace
   `Tags`. No PSR-4 prefix covers the latter — failures surface at request time, not boot time.
   Put new classes under the package's declared PSR-4 root.

5. **No template calls `{hook()}`.** A plugin that registers `after_footer` gets nothing
   rendered unless the template fires it. Verify the template invokes the hook before relying on
   it.

6. **Do not copy from `ivy-content`.** It targets a removed core and references namespaces
   (`Ivy\Manager\*`, `Ivy\Core\Contracts\PluginInterface`) that no longer exist.

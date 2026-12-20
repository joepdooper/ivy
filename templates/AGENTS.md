# AGENTS.md — Templates

This file describes how a template package should be structured. It applies to sibling
repositories like `../ivy-base-template`, `../ivy-demo-template`, and
`../ivy-timeline-template`. Do not edit templates in `templates/` directly — they are copies
installed by Composer; edit the sibling repo and commit it there.

## Package type

A template is a Composer package with `"type": "ivy-template"`:

```json
{
  "name": "cluys/ivy-base-template",
  "type": "ivy-template",
  "license": "MIT",
  "autoload": { "psr-4": { "Cluys\\Template\\Base\\": "classes/" } },
  "extra": { "ivy": { "type": "base" } }
}
```

- PSR-4 root is **`classes/`** at the package root — note there is **no `src/` prefix**, unlike plugins.
- `extra.ivy.type` is `base` or `sub`.
- A template also keeps an `info.json` for `name`/`url`/`version`/`description`.

## Layout

```
template-package/
├── composer.json
├── info.json
├── classes/BaseTemplate.php       implements TemplateInterface
├── index.latte                    root <html> shell; emits {cssFiles()}{jsFiles()}{moduleFiles()}
├── head.latte
├── body.latte
├── include/                       header, main, footer, message, pagination, plugin.status, search, …
├── buttons/                       button.<type>.latte
├── admin/                         plugin, plugin.catalog, template, template.catalog, info,
│                                  setting, user, profile
├── user/                          login, logout, register, reset
├── errors/                        error.latte  forbidden.latte  page_not_found.latte
├── routes/                        web.php  admin.php  user.php  error.php   (plain PHP)
├── css/style.css                  Tailwind source — edit this
├── js/template.js                 JS source — edit this
└── dist/                          vite output → published to public/
```

## Latte conventions

Files are `*.latte`, snake_case, in role-based directories. Plugin-supplied components use
dotted names to group a component with its variants (`modal.contact.latte`,
`modal.profile.latte`).

Two include styles, resolving differently:

- `{include file('include/header.latte')}` — resolved through `TemplateManager::file()`, which
  searches sub-template directory → base-template directory → project root. **This is how a
  sub-template overrides a base template: drop a file at the same relative path.**
- `{include 'modal.contact.latte', key: $x}` — relative to the current template only.

## The `{button}` tag

`ButtonTag` compiles to a file lookup, so button types are files, not code:

```php
$file = TemplateManager::file('buttons/button.' . ($args['type'] ?? 'default') . '.latte');
```

The tag arguments become template variables in the partial. Adding
`buttons/button.<new>.latte` is the entire registration step. Existing types:

```
close  confirm  delete  link  remove  save  sort  sort.link  submit  switch  upload  visible
```

## Available Latte functions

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

## Translation keys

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

# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [3.2.1] - 2026-12-14

### Added
- **`mage audit`:** Runs `composer audit`, and with `--ignore` lets composer stop blocking the advisories of the installed packages, while it still reports them and every new advisory still blocks, see [`mage audit`](docs/commands/audit.md).
  Each run drops the advisories an update fixed, and leaves the ones you ignored yourself.
- **`mage info`:** Lists the security advisories `composer.json` ignores, with their reason, also as `ignored_advisories` in `--json`.

### Fixed
- **`mage create`:** Installs the new project without blocking security advisories, as composer blocks every Magento release for them.
  It then runs `mage audit --ignore`, so later installs and updates of the project work, see [security advisories](docs/commands/create.md#security-advisories).
- **`mage setup`:** The Redis cache prefix only has letters, digits and underscores, as Magento rejects a cache id with a dash, which broke `setup:upgrade` for a project name like `my-shop`.
  For an existing project, change the `id_prefix` of both caches in `app/etc/env.php`, such as `my-shop_` to `my_shop_`.

## [3.2.0] - 2026-11-24

This release is about `mage create`.
It now creates Magento Open Source from the Mage-OS mirror by default, and its default packages move to templates you can pick or replace.
Existing projects are not affected.

### Why the Mage-OS mirror

Version 3.0.0 made the Mage-OS distribution the default, as it needs no Magento marketplace keys.
But Mage-OS adds modules on top of Magento that got in the way of development, and each one needed a workaround in mage:

- 3.0.0 disabled `MageOS_ThemeOptimization`, as its bfcache conflicts with the BFCache patches and Hyvä.
- 3.1.0 also disabled `MageOS_PasskeyAuth`, as it broke disabling two factor auth, and then replaced both modules, so they are never installed.
- This release locks the admin session lifetime, as the bundled `aligent/magento2-pci-4-compatibility` blocked saving the Admin config.

The `mage-os-mirror` edition needs no marketplace keys either, and it is the same code as Magento Open Source, which extensions, patches and the Magento docs are made for.
So new projects get fewer surprises, and fewer workarounds.

### Going back to Mage-OS

The Mage-OS editions stay available.
To create Mage-OS projects as before, set the edition in `~/.config/mage/config`:

```bash
MAGE_EDITION="mage-os"
```

Or for a single project, use `mage create my-shop --edition=mage-os`.
The `mage-os` edition picks the `mage-os` template on its own, which leaves out the passkeys and theme optimization as 3.1.0 did.

### Added
- **`mage create --template`:** A template is a composer fragment with the packages of a new project: the bundled `default`, `mage-os` or `mage-os-minimal`, or your own json file, see [templates](docs/commands/create.md#templates).
  Without it, the `mage-os` and `mage-os-minimal` editions use the template of their name and the others use `default`, set your own default with `MAGE_CREATE_TEMPLATE`.
- **`mage create`:** The editions `mage-os-mirror`, Magento Open Source from the Mage-OS mirror, and `mage-os-minimal`, Mage-OS with fewer modules.
- **`mage create`:** Generates the XML catalog of the Magento schemas in `.vscode/catalog.xml`, for VS Code and Zed, see [XML catalog](docs/xml-catalog.md).
- **`mage add hyva`:** Caches the Hyvä license key in `var/composer_home/auth.json`, the composer home Magento uses for the sample data deploy, so `mage add sample hyva` no longer asks for it.
- **`mage add <file>.json --no-update`:** Only writes the packages to `composer.json`, without installing them.
- **Config:** `MAGE_ENV_CONFIG`, store config that `mage setup` and `mage restore` write to `app/etc/env.php` with `config:set --lock-env`.

### Changed
- **`mage create`:** Defaults to the `mage-os-mirror` edition instead of `mage-os`, see above.
- **`mage create`:** The default packages, and the allowed composer patches plugin, come from the templates `composer-create-default.json`, `composer-create-mage-os.json` and `composer-create-mage-os-minimal.json`.
  The `mage-os` template also replaces `mage-os/module-passkey-auth` and `mage-os/module-theme-optimization`, as `composer-mage-os.json` did.
- **`mage create`:** The `default` template adds the Mage-OS admin theme `mage-os/theme-adminhtml-m137` again, which 3.0.0 dropped as the Mage-OS edition installs it itself.
  The `mage-os-minimal` template leaves it out, as that edition has its own admin theme.
- **`mage create`:** No longer adds `spatie/ray` as a dev package, the [Siteation Debug Bar](https://github.com/Siteation/magento2-debugbar) covers it.
- **`mage create`:** Requires jq, which is checked before anything is created.
- **`mage create`, `mage add sample`:** Pick the edition, environment and sample data set from a numbered list, by number or name.
- **`mage setup`:** `MAGE_DISABLE_MODULES` no longer has `MageOS_ThemeOptimization`, as the `mage-os` template keeps it out of the project.

### Deprecated
- **Config:** `MAGE_PACKAGES` and `MAGE_DEV_PACKAGES` are now empty, and will be dropped in a next major version.
  When your config still sets them, `mage create` requires them after the template, with a warning.
  Move them to your own template.
- **Config:** `MageOS_PasskeyAuth` in the default `MAGE_DISABLE_MODULES`.
  It only matters for Mage-OS projects created before 3.1.0, and will be removed.

### Removed
- **Templates:** `composer-mage-os.json`, now part of `composer-create-mage-os.json`.

### Fixed
- **`mage setup`:** The admin session lifetime of a day is now locked in `app/etc/env.php`.
  Mage-OS bundles `aligent/magento2-pci-4-compatibility`, which caps the admin field at 900 seconds, so saving the Admin config section failed with the longer lifetime.

## [3.1.0] - 2026-11-16

### Added
- **`mage lint`:** Check the code of a module or theme with the [Hyvä coding standard](https://github.com/hyva-themes/hyva-coding-standard), and fix what it can with `--fix`.
  It installs the coding standard on your machine, or runs another phpcs set in the config, such as the docker wrappers of Hyvä.
- **`mage test`:** Run the test actions of the project, the shell commands listed in its `mage.config.json`, and offer to create one that runs `mage lint` on `app/code`.
  Actions that remove, move or write files, such as `rm`, `mv` or a `>` redirect, are blocked.
  The `mage.config.json` is part of the project, so the team shares it.
- **`mage build`:** Without a target, builds the `build.themes` of the `mage.config.json` in the project, instead of every theme.
- **`mage add <file>.json`:** Composer fragments take a `replace`, merged into the `replace` of `composer.json`.
- **`mage add <file>.json`, `mage add hyva`, `mage add storeinfo`:** The option `--keep-wildcard` requires a `*` constraint as is, instead of as the latest version.

### Changed
- **`mage create`:** On Mage-OS, applies the new `composer-mage-os.json` template, which replaces `mage-os/module-passkey-auth` and `mage-os/module-theme-optimization`, so they are never installed.

### Fixed
- **Templates:** A template missing from the templates an older mage synced, such as `mage.config.json`, now syncs them again instead of failing.
- **`mage watch`:** The cache-clean of the project is run as an executable, as Composer installs `vendor/bin/cache-clean.js` as a shell wrapper, which failed with a `SyntaxError` when run with node.
- **`mage setup`:** Disabling two factor auth no longer fails on Mage-OS projects that still have the passkeys.
  `MageOS_PasskeyAuth` depends on `Magento_TwoFactorAuth`, so it is now part of `MAGE_DISABLE_MODULES` and disabled along with it.
- **`mage add <file>.json`:** A `*` constraint in `require` or `require-dev` lets composer pick the latest version, so `composer.json` gets `^x.y.z` instead of `*`.
  This fixes `mage add hyva` and `mage add storeinfo`.

## [3.0.1] - 2026-10-26

### Fixed
- **`mage add [GIT_URL]`:** A clone whose `composer.json` pins an explicit `version` is now required by that version instead of `dev-<branch> as <tag>`.
  The path repository exposes a pinned version as is, not the branch, so the generated constraint could become unsatisfiable once Composer picked the path repository as canonical over a Packagist copy of the same package. See [#59](https://github.com/GrimLink/mage/issues/59).
- **`mage nuke`:** Local and Valet no longer leave stale sessions behind in the shared Redis.
  Sessions now go to the project database for local and Valet, so they are dropped with it on nuke, instead of staying in the Redis session db shared by every project, where a recreated project with the same name could pick up a stale admin session and break the admin. DDEV and Warden keep Redis, each with their own. See [#58](https://github.com/GrimLink/mage/issues/58).

## [3.0.0] - 2026-10-09

Version 3 is a rebuild of mage.
Most commands of version 2 are back, the ones that are not are listed under Removed.
Anything mage does not know still runs `bin/magento`.

### Added
- **Magento root detection:** Mage now works from any folder inside a Magento project, it moves to the root on its own.
- **`mage create` options:** `--edition`, `--version` and `--env` skip their questions, and `-y` uses the defaults for anything not given.
- **`mage add` handlers:** `mage add` is now the central command for adding to a project, with handlers for themes, modules, patches, sample data, stores and more.
  Without arguments it shows its own help page with every option.
- **`mage clean [OPTION]` command:** Replaces `mage cleanup`, with the options `files`, `redis`, `varnish`, `opensearch`, `sample-files`, `logs` and `all`.
  Like `mage add` it is built from handlers, so new options are easy to add.
  Without an option it cleans all, which options that runs can be set with `MAGE_CLEAN_ALL`.
  `mage purge` stays as an alias for `mage clean`.
- **`mage add [FILE].json`:** Applies a composer fragment, a json file with the `repositories`, `config`, `auth`, `require` and `require-dev` keys of a composer.json.
  Its repositories are appended after the existing ones, so the `package-source` path repository keeps priority.
  Credentials the global composer auth already has are kept and not asked again.
  The first answer to a placeholder that is not a secret is saved as its `MAGE_VAR_<NAME>` default.
  `{{NAME}}` placeholders are asked, with defaults from `MAGE_VAR_<NAME>` in the config, and credentials go to the global composer auth, so they never end up in the project.
  Requires jq.
  `templates/composer-hyva.json` is an example that adds Hyvä with a license.
- **`mage add theme` command:** Replaces `mage new theme`.
  The vendor, name and parent can be given as options, the parent defaults to Hyvä when it is installed, and a theme created in `package-source` is required right away.
  Besides `theme.xml` and `registration.php`, a theme now also gets a `composer.json`, `README.md`, `CHANGELOG.md`, `SECURITY.md`, `.editorconfig` and `.gitignore`.
- **`mage add module` command:** Replaces `mage new module`.
  The vendor, name and Hyvä choice can be given as options, and a module created in `package-source` is required right away.
  A module now also gets a `composer.json`, `README.md`, `CHANGELOG.md`, `SECURITY.md`, `.editorconfig` and `.gitignore`, and a Hyvä module the observer, `events.xml` and tailwind sources that register it with the Hyvä config, following the [hyva-module-template](https://github.com/GrimLink/hyva-module-template).
- **`mage show [OPTION]` command:** Shows information about the project, built from handlers like `mage add` and `mage clean`.
  The options are `stores`, `themes`, which lists the themes of your direct dependencies and `app/design` with their parent, `modules`, which now only lists the modules of your direct dependencies and `app/code`, with where each comes from and whether it is disabled, `fpc`, the full page cache in use, and `logs`.
- **`mage open mail`:** Opens the mail catcher of the environment: the Warden Mailpit, the DDEV one, or `MAGE_MAIL_URL` on your machine.
- **Templates:** Generated files, such as those of a new theme or module, and the bundled composer fragments come from the `templates` folder of mage.
  They are synced to `~/.config/mage/templates` on first use, and updated by `mage self-update`.
- **`.gitignore` for Magento:** `mage setup` adds a Magento aware `.gitignore` when the project has none.
- **`mage backup` command:** Backs up the database, and optionally `pub/media`, to `var/backups`, to set the project up on another device.
  It uses `db:dump` of magerun2, leaving out the logs and sessions by default, and falls back to `mysqldump`.
  Works on a server such as Hypernode too.
- **`mage restore` command:** Replaces the database with a backup, the latest by default, and unpacks its media.
  Then moves every store to the domain of this device, so `b2b.store.nl` becomes `b2b.store.test`, and makes each domain reachable like `mage add store`.
  It also resets the cookie domain, admin url and search engine, sets the store config and developer mode, and reindexes.
- **`mage sync` command:** Pulls `pub/media` from a server with rsync, and with `--db` also its latest backup, for `mage restore`.
  The host is required, the Magento root defaults to the one of Hypernode, and can be given or set with `MAGE_SYNC_PATH`.
- **`mage nuke --keep-files`:** Removes the database and environment, but keeps the project files.
- **Config file:** The defaults, such as the admin user, database credentials, store config and default composer packages, can be overridden in `~/.config/mage/config`.
  Mage only loads it when it is owned by you and others can not change it.
- **DDEV support:** Projects with a `.ddev/config.yaml` run their commands through DDEV.
  `mage create` can set up a new DDEV project, with the OpenSearch and Redis add-ons, and `mage nuke` removes it with `ddev delete`.
- **Tests and CI:** A bats test suite, and a GitHub Action that runs it together with ShellCheck on every push and pull request to main.

### Changed
- **Source layout:** The source is split into `core`, `env` and `commands`, with `src/mage.sh` as the entrypoint.
  It runs unbuilt during development, and the build inlines its source lines into the single `mage` script.
  The version now comes from this changelog.
- **Environments:** Warden, Valet and local are separate environments with their own setup and nuke steps.
  Warden is only used when the `warden` command is installed, so mage inside the container runs as local.
- **`mage create`:** Adds the [Siteation Debug Bar](https://github.com/Siteation/magento2-debugbar) as a dev package, enabled by `mage setup`.
  No longer requires `mage-os/theme-adminhtml-m137`, Mage-OS installs its admin theme itself, matching its version.
  Mage-OS is now the default edition, set `MAGE_EDITION="community"` in the config to change it.
  Asks which environment to use, defaulting to the first one installed (Warden, DDEV, Valet, then local).
- **`mage setup`:** Asks for confirmation before reinstalling a project that is already installed, and now cleans the database as part of the install, so reinstalling also works in Warden and DDEV.
  On Mage-OS it also disables `MageOS_ThemeOptimization`, whose bfcache conflicts with the BFCache patches and does not work with Hyvä, see [mage-os/module-theme-optimization#28](https://github.com/mage-os/module-theme-optimization/issues/28).
  The modules it disables can be set with `MAGE_DISABLE_MODULES`.
- **`mage nuke`:** Asks to type the folder name to confirm.
  The database name and credentials are read from `app/etc/env.php`, and the local environment now also drops its database, not only Valet.
- **`mage add [GIT_URL]`:** A cloned repository is now required as `dev-<branch> as <latest tag>`, so packages that depend on a version of it still resolve.
  Without tags it falls back to `@dev`.
  An existing clone is reused, and the `package-source` path repository is registered when a project does not have it yet.
- **Redis per project:** `mage setup` gives the cache and page cache a readable prefix (`<db_name>_`), like the OpenSearch indices already had.
  `mage nuke` and `mage clean redis` now only delete the Redis keys of that project, instead of flushing all of Redis, so other projects on the same Redis keep their cache.
  For the same reason `reindex`, `set csp`, `add store` and the theme switch now run `cache:clean` instead of `cache:flush`, which empties the whole Redis database.
- **`mage del [TERM]`:** Removing by term now lists the matching packages and asks before removing them, `-y` skips the question.
  Terms match as plain text instead of a regex, `require-dev` packages are removed with `--dev`, and platform entries like `php` never match.
  It reads the composer.json with jq instead of asking composer.
- **`mage upd [TERM]`:** Updating by term matches the same way as `mage del`, and passes options like `-W` on to composer.
  `mage upd` without arguments now runs `composer update`.
- **`mage add patch`:** Now also replaces `mage new patch`, the input decides: a package alone creates a patch from your changes, a repository url adds its patches, and a package with a name and source adds that patch.
  A created patch now includes new files, and a second one for the same package no longer overwrites the first.
  `patches.json` is edited with jq instead of php, and a missing `cweagans/composer-patches` stops with a hint.
- **`mage add hyva [--dev]`:** The packages and repositories now come from the bundled `composer-hyva.json` and `composer-hyva-dev.json`, so they can change without a new mage release.
  `--dev` replaces the question for a production setup.
  The license key goes to the global composer auth instead of the `auth.json` of the project.
  It no longer asks for Checkout and Commerce, and no longer builds the theme styles.
- **`mage add storeinfo`:** Now reads its packages from the bundled `composer-storeinfo.json`, so the list can change without a new mage release, and runs `setup:upgrade` afterwards.
- **`mage outdated`:** The new `--terminal` option shows the result instead of writing `composer-outdated.json`, further arguments go to composer, and the ignored packages can be set with `MAGE_OUTDATED_IGNORE`.
- **`mage add admin`:** The defaults come from the `MAGE_ADMIN_*` settings, and `-y` creates the admin without asking.
  `mage add customer` passes its arguments to magerun.
- **`mage add i18n`:** The path is resolved from the folder you run mage in, and it now also works on Linux, it used the macOS only `sed -i ''`.
- **`mage add store`:** Also accepts a prefix with dashes, as `my-store` with the code `my_store`, and refuses an invalid store code.
  DDEV and a local setup get a hint on how to reach the new domain.
- **`mage open`:** Gets the url from Magento in one call instead of magerun or several config lookups, so a base url on a website and a custom admin url now work too.
  A store view is matched by its exact code instead of any part of the text, an unknown one lists the codes there are, and the url is printed when there is no open command.
- **`mage watch`:** The cache-clean of the project now runs in the environment, so in the container with Warden and DDEV.
  Without any cache-clean it stops with an error and how to add it.
- **`mage set csp`:** No longer needs magerun, it writes the values to `app/etc/env.php` with Magento's own `config:set --lock-env`, and cleans the config cache.
- **`mage set fpc`:** Refuses an unknown cache instead of using the builtin one, and shows errors instead of hiding them.
  The builtin cache is used when none is given, and can be named `builtin` or `default`.
- **`mage log`:** Also accepts the log name with `.log`.
  `mage log show` is now `mage show logs`, which also shows the size of each log, and `mage log clear` is now `mage clean logs`.
- **`mage enable` and `mage disable` by term:** Read the modules from `app/etc/config.php` instead of `module:status`, so only one Magento boot is left, and only match modules that can change.
  The matches are listed and confirmed first, `-y` skips it, terms match as plain text, and options such as `--clear-static-content` go to Magento.
- **`mage info`:** Reads everything from Magento in one boot instead of about eight, so it is much faster.
  It now also shows the Redis the caches and sessions use, with their databases and cache prefix.
  The PHP version is now the one that runs Magento, also inside a container, the admin url counts a custom admin url, and the module count only counts enabled modules.
- **`mage add sample [magento|hyva]`:** Asks which sample data to add: the Luma sample data of Magento, or the new Koti sample data of Hyvä, which also works without a Hyvä license, such as for Hyvä from the GitLab or from `package-source`.
  The Magento set now uses `sampledata:deploy`, so it fits the installed version of every edition, Mage-OS included, and works in Warden and DDEV.
  The old clones in `~/.magento-sampledata` can be deleted.
  The version argument is gone, the installed version is used.
- **`mage build`:** Now builds themes with their npm scripts, every theme in `app/design` and `package-source` without a target, or what matches the target, and `--watch` watches one.
  It no longer runs `setup:static-content:deploy`, use `mage setup:static-content:deploy` for that.
  `mage build hyva` still builds the Hyvä theme in `vendor`.
  The script names can be set with `MAGE_BUILD_SCRIPT` and `MAGE_WATCH_SCRIPT`.
- **Scripts and agents:** Without a terminal, a question now stops with an error instead of quietly taking a default.
  `-y` takes the defaults for `create`, `setup`, `add theme`, `add module`, `add sample`, `add admin`, `del`, `enable` and `disable`, and `MAGE_YES=1` does the same for every command.
  `mage info` and `mage show modules`, `themes` and `logs` print json with `--json`.
  See `docs/automation.md`.
- **Output:** Errors go to stderr, and colors are left out when `NO_COLOR` is set or the output is not a terminal.

### Removed
- **`mage install`:** Use `mage create`, which installs and sets up the project in one go.
- **`mage start`:** No longer opens the editor, git client, store and admin at once.
- **`mage stores` and `mage modules`:** Use `mage show stores` and `mage show modules`.
- **`mage new theme`, `mage new module`, `mage new patch`, `mage new admin`, `mage new customer`, `mage new store` and `mage new i18n`:** Use `mage add` with the same name.
- **`mage add hyva checkout` and `mage add hyva commerce`:** Add their repositories with `mage add <url>.git`.
- **`mage set theme` and `mage set mage-os`:** For the theme, use `mage theme:change`.
- **`mage browser-sync` and `mage get`:** Use their npm or composer commands directly.
- **`mage cleanup [TYPE]`:** Use `mage clean [OPTION]`, where `sample` is now `sample-files`.

### Fixed
- **Cloning a project created by mage:** `package-source` now gets a `.gitkeep`, so the folder survives a clone.
  Without it `composer install` aborted with "the url supplied for the path (package-source/*/*) repository does not exist".
  Thanks to [@allrude](https://github.com/allrude), see [#52](https://github.com/GrimLink/mage/pull/52).
- **Stale static files with Valet:** Valet serves static files without `Cache-Control`, so browsers kept old JS and CSS in developer mode until a hard reload.
  `mage setup` now adds a `LocalValetDriver.php` that makes them revalidate, and the gitignore template ignores it.
  See [#55](https://github.com/GrimLink/mage/issues/55).
- **`mage add store` with Valet:** The store is linked and added to `.valet-env.php` by its site name, instead of the full domain, which Valet served with a second tld.
- **Module location:** A module in `app/code` is now created as `Vendor/MyModule`, the path Magento autoloads it from, instead of `Vendor/my-module`.
- **`mage create` with Warden:** The project folder is now created before moving into it.

## [2.8.1] - 2026-07-02

### Added
- **`mage create` workflow:** New prompt to optionally add the Hyva Theme during setup; this is an alias for `mage add hyva`.
- **SEO Defaults:** `mage setup` now enables `catalog/seo/category_canonical_tag` and `catalog/seo/product_canonical_tag` by default.

### Changed
- **Hyva Commerce packages:** `mage add hyva commerce` now installs additional modules (`module-admin-dashboard-cms-widgets`, `module-cms-ai-translations`, `module-cms-google-maps`, `module-menu-builder`, `module-media-optimization`) and registers the required composer repositories automatically.
- **`mage create` workflow:** Now runs `setup:upgrade` automatically when BFCache patches or the Hyva Theme are added.

## [2.8.0] - 2026-05-13

### Added
- **Remote Patch Repositories:** `mage add patch` now supports downloading and vendoring patches from GitHub and GitLab repositories (e.g., `mage add patch <URL>`).
- **`mage add bfcache` command:** New command to easily add BFCache compatibility patches; this is an alias for `mage add patch https://github.com/GrimLink/magento-patch-bfcache`.
- **`mage add storeinfo` command:** New command to easily add Siteation StoreInfo modules; this is an alias for multiple `mage add` calls to install the core, menus, USPS, and payment packages.

### Changed
- **`mage create` workflow:**
  - Interactive prompts are now grouped at the beginning for a faster, uninterrupted setup.
  - Now includes an option to add BFCache compatibility patches.
  - Installation prompts now default to 'Yes' (Enter).
- **Automatic Patching:** `mage_add_patch` now automatically runs `composer patches-relock` and `composer patches-repatch` to ensure patches are applied immediately.
- **`mage new patch [MODULE]`:** Re-factored local vendor patching into a cleaner, automated workflow and now uses the default naming for cweagans composer-patches for creating new patches. when updating make sure to rename `composer.patches.json` to `patches.json`.

## [2.7.0] - 2026-05-12

### Added
- **`mage add sample [version]`:** Re-added support for an optional version argument (e.g., `mage add sample 2.4.8-p4`).
- **`mage cleanup [TYPE]`:** Added as a selective alias for the `purge` command.
    It allows targeted clearing of `redis` and `varnish`,
    plus additional options for `opensearch` indices and `sample` files (which are not included in the default `purge` command).

### Changed
- **Default Store Configuration:** New installations now default to Euro (**EUR**) currency (with **GBP** allowed),
    set the default country to the **Netherlands** (NL), and restrict allowed countries to European nations (including the **UK**).
- **Enhanced `mage nuke`:** Automatically clears all OpenSearch indices associated with the project before deletion.

### Fixed
- **OpenSearch Index Isolation:** Fixed the `setup:install` to use a unique index prefix (same as the db name) to prevent collisions between projects.

## [2.6.0] - 2026-03-08

### Added
- **`mage new store [url|prefix]` command:** Programmatically creates a new store view and configures its base URLs, Valet routing, and Warden routing.
- **`mage nuke` (alias `mage destroy`) command:** Permanently deletes the Magento project (DB, Env, Files).
- **`mage add [PKG|GIT_URL]` command:** Added support for providing raw Git repository URLs, which will be cloned to `package-source/` and required locally.
- Helper function `get_composer_pkg_name_from_file` to reliably extract package names from local `composer.json` files.

### Changed
- Improved `mage add hyva` logic by splitting checkout/commerce functions and adding robust checks for production/development modes.
- Improved `mage add hyva` logic to ensure duplicate repositories are not added to `composer.json`.
- Cleaned up redundant logic in Valet initialization checks.

### Removed
- `mage add baldr` command alias (now superseded by the improved `add` options).

## [2.5.2] - 2026-02-02

### Fixed

- `mage open` without arguments.

## [2.5.1] - 2026-01-10

### Fixed

- Loop in `add hyva` for development.
- Getting started Variable

## [2.5.0] - 2026-01-08

### Added

- Added `add` command as a shortcut for `composer require`.
- Added `update` (alias `upd`) command, a shortcut for `composer update`.
  It supports updating specific packages or all packages matching a search term (e.g., `mage update hyva-themes`).
- Added `remove` (alias `del`) command, a shortcut for `composer remove`.
  It supports removing specific packages or all packages matching a search term (e.g., `mage remove siteation`).
- Added `get` command as a shortcut for getting all direct composer packages with a given name.
- Added `enable` command as a shortcut for `bin/magento module:enable`.
- Added `disable` command as a shortcut for `bin/magento module:disable`.

### Changed

- Refactors a few actions to function and cleanup to make mage more compact
- Added CSP theme support to the `build hyva` command.
- Set the default number of parallel jobs for the `build` command to 6.

### Removed

- Removed initial confirmation question when installing Hyva; the script now directly prompts for the installation type.

## [2.4.1] - 2025-09-29

### Fixed

- Params in patch commands

## [2.4.0] - 2025-09-18

### Added

- **`create`, `install`, and `setup` commands:**
  These new commands integrate the functionality of the `create-project` script directly into Mage.
  This allows for easier Magento project creation using `mage create [NAME]`,
  which offers more flexibility than the previous method by removing static version numbers
  and integrating with existing Mage options.
  The new `create-project` implementation also sets more secure and complete defaults.
- **`set csp` command:** A new command to configure Content Security Policy.
- **`log` command enhancements:**
  The `log` command now accepts `clear` and `show` arguments to clear logs and display all log files, respectively.

### Changed

- **`info` command:** now displays the information of your env better, including colors.
- **`info` command:** now displays the Modules Installed health
- **`log` command:**
  The `log` command has been updated to display any log type by passing the log name as an argument.
- **`new patch` command:**
  The logic for the `new patch` command has been updated to support creating a single patch from multiple files.
- **`add patch` command:**
  The `add patch` command now uses a separate `composer.patches.json` file to store patch information,
  keeping the main `composer.json` file cleaner.

### Removed

- **`set mode` command:**
  This command has been removed as it was too static and lacked configuration options.
  The new `create` command now handles this functionality, making `set mode` redundant.
- **`set countries` command:**
  This command has been removed
  and will be replaced by a more comprehensive `set config` command in a future release.

## [2.3.4] - 2025-08-14

### Changed

- `add hyva` to ask each question before installing

### Fixed

- Use of `version` command outside Magento
- `set theme` for adding Hyvä

## [2.3.3] - 2025-04-13

### Changed

- Improve way how `add hyva` works for Licenses and development cases
  - license addition is now optional.
    It will prompt for the license if `auth.json` is missing.
  - Both versions don't install the Luma fallback checkout by default
  - Added support for Hyvä Commerce

## [2.3.2] - 2025-02-26

### Fixed

- `mage` commands that are passed on to `bin/magento` or magerun with quoted arguments
- Missing dependency for Hyvä 1.3.10 and newer for the gitlab install

## [2.3.1] - 2025-02-26

### Fixed

- mage open admin

## [2.3.0] - 2025-01-26

### Added

- `mage start` as a super shortcut for running `mage open admin`, `mage open`
  and opening the preferred editor and supported visual git client.
- `mage set fsp | mage set fpc default` to set the full page cache to system
- `mage set fsp varnish` to set the full page cache to varnish

## [2.2.0] - 2024-10-20

### Added

- `mage set mage-os` to easily switch from Adobe Magento to Mage-OS distro

### Fixed

- Typo in set theme check

## [2.1.1] - 2024-05-29

### Added

- Hyva v1.3.7 support for contributors installation
- `mage new patch` to easily create a new composer patch

## [2.1.0] - 2024-04-07

### Added

- new command `outdated`, this adds an easy overview of all direct composer dependencies

### Changed

- Add check for `yireo/magento2-theme-command` pkg, in `set theme` commands

### Fixed

- `mage open admin` from opening the admin url

## [2.0.0] - 2024-03-03

### Added

- admin arguments to `mage build` using the `a:` prefix, this allows more admin languages if needed
- `countries` commands to quickly set the countries for a store
- `log` commands for easier log checking
- support for store views to `browser-sync` command, same as with `open` command
- new command `add baldr`

### Changed

- Source code is now split, for the bigger functions,
  the main file is the same as always, just now build from the src
- `new theme` and `new module` have been rebuild, now easier to use and extend

### Removed

- composer command aliases
- command `add ray`, better suited for a dotfile alias
- `mage -h` or `--help` flag versions, it's just `mage help`

## [1.19.0] - 2024-02-23

### Added

- new command `browser-sync` (thanks to @henkvalk)

## [1.18.1] - 2024-01-11

### Added

- new command `add ray`

### Fixed

- Removed fallback set (e.g. empty set) command conflicting with `bin/magento`

## [1.18.0] - 2023-12-13

### Added

- new command to set theme or config

### Removed

- Scoped Valet php

## [1.17.1] - 2023-11-27

### Fixed

- Scoped Valet php, this now has no effect if your using the newest version
- `mage add sample` not setting hyva theme as default if present

## [1.17.0] - 2023-11-11

### Added
- `mage version` or `-v/--version` to just see the version
- new command as shortcut for running both `mage indexer:reindex` and `mage cache:flush`, named `mage reindex`

### Changed
- `new module`/`new-theme` now uses the right prefix for the folder name
- use `app/design/frontend` for `new theme` instead of package-source

## [1.16.0] - 2023-10-31

### Added

- `add checkout` command to easily add the Hyvä Checkout

### Changed

- `add hyva` will use dev mode as default now
- `add hyva` in dev mode will now also install the Luma fallback checkout

## [1.11.0] - 2022-08-29 / [1.15.2] - 2023-10-08

### Added

- new alias for `mage devclean` now you can run the same with `mage watch`
- compat-module-fallback support to `mage add hyva` development version
- aliases for composer install, update and remove, so they can be used with valet php version
- Theme switcher to `add hyva` command
- new command `build` to simplify the `setup:static-content:deploy` command
- new command `translate` to add new translations based on your current folder
- `new i18n` command will now sort all translations alphabetically

### Changed

- Renamed option `help` to `--help` or `-h`
- Add 2 new options to `mage config` using flags,
  `mage config` will act the same if it has not option set,
  See the docs for whats new or use `mage [--help/-h]`
- Use disable customer captcha for add hyva by default
- simplify purge actions, for redis-cli under an if statement
- Use en_US nl_NL as default for `build` command, if empty
- Use 4 jobs as default for `build` command, if empty
- Allow `help` and `self-update` command in any folder location, not just the Magento 2 root folder
- `new theme` now works again, using copy by default
- `new module` now replaces the placeholder fields for you
- Revamped the `new i18n` command to use `bin/magento i18n:collect-phrases` while preserving our customized auto output functionality,
  this change enhances the efficiency of the process and integrates our specialized logic for an optimized experience

### Fixed

- `mage open admin` case where the default store has a different name than default
- Revert of removal of extra if, for valet in cleanup commit, this trows warning in none valet env's
- Watch for Warden
- Fixed force in `build` command
- typos in `new module`
- `mage config` overlappping/overriding `mage config:show`
- `mage new module` command

### Removed

- Disbale hints for add hyva, < Magento 2.4.4
- `mage replaced` command
- `mage devclean` command, we use watch mainly so this only clutter
- simplify purge actions, by removing the c:f action, that is not needed with the manualy action before it
- Command `new translate` and only keep the alias `new i18n` as the new default,
  the `new translate` does not fit and should be `new translation` but I prefer less typing so `new i18n` it is.

## [1.7.0] - 2021-09-11 / [1.10.2] - 2022-07-11

### Added

- [Warden](https://github.com/davidalger/warden) support (thanks to @tdgroot)
- Hyva setup options
- show stores options
- `mage self-update` command
- Support for scoped php version in Laravel Valet 3
- Alias for composer install and require as `mage i`
- Alias for composer remove as `mage rm`
- **Breaking change** dropped static new module and new theme for git templates,
  currently only module works, a theme template will be added in the next release
- Support for cache-clean from [mageTV](https://github.com/mage2tv/magento-cache-clean),
  thx @Vinai for this awesome tool!

### Changed

- Make `mage run` work with [Warden](https://github.com/davidalger/warden)
- Renamed option sample to add sample
- Made all commands with prefix `new` without hyphen,
  see the readme for how to the new command syntax

### Fixed

- `mage open` now also works with [Warden](https://github.com/davidalger/warden)
- Mage open with single quotes in admin url
- Mage run, admin and theme with params
- Mage purge with arguments does not work
- `mage add hyva` now works with [Warden](https://github.com/davidalger/warden)
- `mage add sample` will exit without running in warden and breaking stuff
- Magerun with laravel valet, by removing the valet prefix
- Error in none valet environment
- self update command
- Warden env version for devclean, this not working, so we echo a hint instead
- conflicting commands for composer and magento, both starting with `i`

## [1.2.0] - 2019-11-17 / [1.6.0] - 2021-02-10

### Added

- Purge based on https://github.com/BenButterfield/m2purge
- Static Versioning
- New cmd `new-theme`
- New cmd `new-module`
- New cmd `sample`, for adding sample data
- New cmd `replace`, for removing (optional) core module
- New cmd option `--redis`, to purge
- New cmd `new-customer`

### Changed

- Code quality
- Renamed `admin` cmd to `new-admin`
- Skip steps for `new-admin` and `new-theme` via `--yes` flag
- Casing of variables in `new-theme`

### Removed

- Cms install as this is never used, [Use create-project instead](https://github.com/GrimLink/create-project)

## 1.0.0 - 2019-06-10 / [1.1.0] - 2019-11-06

Initial Release 🎉

[Unreleased]: https://github.com/GrimLink/mage/compare/3.2.1...HEAD
[3.2.1]: https://github.com/GrimLink/mage/compare/3.2.0...3.2.1
[3.2.0]: https://github.com/GrimLink/mage/compare/3.1.0...3.2.0
[3.1.0]: https://github.com/GrimLink/mage/compare/3.0.1...3.1.0
[3.0.1]: https://github.com/GrimLink/mage/compare/3.0.0...3.0.1
[3.0.0]: https://github.com/GrimLink/mage/compare/2.8.1...3.0.0
[2.8.1]: https://github.com/GrimLink/mage/compare/2.8.0...2.8.1
[2.8.0]: https://github.com/GrimLink/mage/compare/2.7.0...2.8.0
[2.7.0]: https://github.com/GrimLink/mage/compare/2.6.0...2.7.0
[2.6.0]: https://github.com/GrimLink/mage/compare/2.5.2...2.6.0
[2.5.2]: https://github.com/GrimLink/mage/compare/2.5.1...2.5.2
[2.5.1]: https://github.com/GrimLink/mage/compare/2.5.0...2.5.1
[2.5.0]: https://github.com/GrimLink/mage/compare/2.4.1...2.5.0
[2.4.1]: https://github.com/GrimLink/mage/compare/2.4.0...2.4.1
[2.4.0]: https://github.com/GrimLink/mage/compare/2.3.4...2.4.0
[2.3.4]: https://github.com/GrimLink/mage/compare/2.3.3...2.3.4
[2.3.3]: https://github.com/GrimLink/mage/compare/2.3.2...2.3.3
[2.3.2]: https://github.com/GrimLink/mage/compare/2.3.1...2.3.2
[2.3.1]: https://github.com/GrimLink/mage/compare/2.3.0...2.3.1
[2.3.0]: https://github.com/GrimLink/mage/compare/2.2.0...2.3.0
[2.2.0]: https://github.com/GrimLink/mage/compare/2.1.1...2.2.0
[2.1.1]: https://github.com/GrimLink/mage/compare/2.1.0...2.1.1
[2.1.0]: https://github.com/GrimLink/mage/compare/2.0.0...2.1.0
[2.0.0]: https://github.com/GrimLink/mage/compare/1.19.0...2.0.0
[1.19.0]: https://github.com/GrimLink/mage/compare/1.18.1...1.19.0
[1.18.1]: https://github.com/GrimLink/mage/compare/1.18.0...1.18.1
[1.18.0]: https://github.com/GrimLink/mage/compare/1.17.1...1.18.0
[1.17.1]: https://github.com/GrimLink/mage/compare/1.17.0...1.17.1
[1.17.0]: https://github.com/GrimLink/mage/compare/1.16.0...1.17.0
[1.16.0]: https://github.com/GrimLink/mage/compare/1.15.1...1.16.0
[1.15.2]: https://github.com/GrimLink/mage/compare/1.11.0...1.15.2
[1.11.0]: https://github.com/GrimLink/mage/compare/1.10.2...1.11.0
[1.10.2]: https://github.com/GrimLink/mage/compare/1.7.0...1.10.2
[1.7.0]: https://github.com/GrimLink/mage/compare/1.6.0...1.7.0
[1.6.0]: https://github.com/GrimLink/mage/compare/1.2.0...1.6.0
[1.2.0]: https://github.com/GrimLink/mage/compare/1.1.0...1.2.0
[1.1.0]: https://github.com/GrimLink/mage/compare/1.0.0...1.1.0

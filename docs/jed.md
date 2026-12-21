# Listing OIDC byHQ in the Joomla Extensions Directory (JED)

Status and checklist for getting OIDC byHQ listed on
<https://extensions.joomla.org>. Rules read on 2026-12-21; the JED changes
its knowledgebase now and then, so re-read the pages linked below before
each submission.

Sources:

- [JED entries checklists](https://extensions.joomla.org/support/knowledgebase/submission-requirements/jed-entries-checklists)
  (submission, trademark, license, installation/functionality)
- [Submission requirements made easy](https://extensions.joomla.org/support/knowledgebase/submission-requirements/submission-requirements-made-easy)
- [Extension names](https://extensions.joomla.org/support/knowledgebase/for-jed-developers/extension-names)
- [Submission error codes](https://extensions.joomla.org/support/knowledgebase/error-codes/submission-error-codes)
- [Extension installation packages](https://extensions.joomla.org/support/knowledgebase/for-jed-developers/extension-installation-packages)
- [JED Checker](https://github.com/joomla-extensions/jedchecker) (the reviewers run it on the uploaded zip)

## Requirements that concern us

| Requirement (JED error code) | Where we stand |
| --- | --- |
| GPL or GPL-compatible license; no extra restrictions (LC1, LC4) | GPL-2.0-or-later, no restrictions. Bundled firebase/php-jwt is BSD-3-Clause, which JED accepts as GPL-compatible. |
| License tag in the manifest (PH3/XM1) | `<license>GPL-2.0-or-later</license>` in `hqoidc.xml`. JED Checker: passed. |
| GPL notice in the header of every PHP file (PH1) | Our files carry `@license GPL-2.0-or-later`. Since 1.2.1 the package no longer contains Composer's autoloader files (they had no notice) and `build.sh` adds a BSD-3-Clause notice to the php-jwt files that lack one. JED Checker: 0 errors. |
| `defined('_JEXEC') or die` at the top of PHP files (PH2) | All our PHP files have it. JED Checker: 0 findings. |
| Update server in the manifest (US1; required since 2017) | `https://byhq-ab.github.io/joomla-hq-oidc/updates.xml`. JED Checker: passed. |
| Installs and uninstalls through the Joomla installer on a basic site, no core hacks (SE2, SE3) | Tested on Joomla 5.4.12 (PHP 8.3) and 6.2.2 (PHP 8.4): fresh install, upgrade from 1.2.0, uninstall. |
| No `error_reporting(0)`, no encoded or obfuscated code (ER1, TOS 1.1) | None. The `base64_*` calls JED Checker lists are protocol encoding (see below). |
| Plugin works after activation; no "test only" release | Activating the plugin and configuring an issuer is all it takes. |
| Call-home features must not be required | The plugin only talks to the identity provider the admin configures. |
| Name: must not start with "Joomla"; "Joomla" only as "X for Joomla" with an OSM license (TM2, NM3, NM5) | "OIDC byHQ" has neither "Joomla", "plugin", "module" nor a version number. The manifest `<name>` resolves to "System - OIDC byHQ", the `{Type} - {Extension Name}` form the JED naming page gives for plugins. |
| Listing name must match the install XML name (NM1) | List it as **OIDC byHQ**, the part after the plugin group prefix. |
| Name must not be taken or too similar to another listing (NM6) | No listing called "OIDC byHQ" found on 2026-12-21. |
| Project link must be the developer's own site, not social media (LK1) | <https://oidc.byhq.ai> (also `authorUrl` in the manifest since 1.2.1). |
| Download link must be a real download, no file-share sites or shorteners (LK2) | GitHub release page. A copy of the zip is also uploaded to the listing (max 7 MB; ours is about 41 kB). |
| Documentation link must lead to documentation (LK4) | README on GitHub. |
| Support link must be a support channel, not the Joomla forum (LK6) | GitHub issues. |
| Max 3 pending listings per developer; submitted by the author | One listing, submitted by byHQ AB (Magnus). |
| Package file name: type prefix and version | `plg_system_hqoidc-1.2.1.zip`. |

### Naming risk

The JED naming page lists "using the author or company name in the extension
name" under *Don't*, and says a company name alone may not make a name
distinctive. "OIDC byHQ" is the product name (decided earlier, see
<https://oidc.byhq.ai>), and many listings use the "X by Company" pattern, but
a reviewer could still raise NM4/NM6. If that happens, the decision on a new
name is Magnus'; changing it means a new `PLG_SYSTEM_HQOIDC` string in the
language files and the product page.

## JED Checker

Version 3.4.0 (2026-12-07) of `com_jedchecker`, run on the zip that
`build.sh` produces.

How to run it without the admin UI: install `com_jedchecker` in a throwaway
Joomla 5 site (the official `joomla` Docker image works) and run
[`tools/jedcheck.php`](../tools/jedcheck.php) in the container; the file's
header has the commands. It prints one line per rule and every finding that is
not "passed"/"info", and exits 1 when any rule reports an error.

### Result for 1.2.1

**0 errors**, 1 compatibility notice and 16 warnings that a JED editor
reviews by hand:

| Rule | Warnings | Why it is fine |
| --- | --- | --- |
| PH1 | 8 | "GPL compatible license was found" in `vendor/firebase/php-jwt/src/*.php`: BSD-3-Clause, the library's license (LICENSE shipped next to it). |
| encoding | 7 | `base64_encode`/`base64_decode`: HTTP Basic auth to the token endpoint (`Client.php:81`), the PKCE code challenge, base64url (`Client.php:196`), the `return` URL parameter (`HqOidc.php:492`, decoded strictly and then checked by `isSafeReturnUrl()`), and JWT/JWK decoding in php-jwt. No code is decoded and executed. |
| JAMSS | 1 | Pattern #17 in php-jwt `JWT.php:456`, the same base64url decoding of a JWT segment. |
| Framework (compatibility) | 1 | `Joomla\CMS\Http\HttpFactory::getHttp()` in `JoomlaHttpClient.php` is deprecated in Joomla 6 and removed in 8. Kept on purpose: its transports use the site's global proxy settings (System > Global Configuration > Server > Proxy), the framework's `Joomla\Http\HttpFactory` does not on Joomla 5. Switch when Joomla 5 support ends. |

### What changed against 1.2.0

1.2.0 had 16 errors, 1 compatibility notice and 16 warnings:

- PH1, 16 errors: Composer's generated autoloader files (`vendor/autoload.php`,
  `vendor/composer/*`) and six php-jwt files had no license notice. Fixed by
  shipping only php-jwt's `src/` and `LICENSE`, loading it with a small PSR-4
  loader in `HqOidc::ensureVendorAutoload()`, and adding the notice at build
  time. `script.php` removes the old `vendor/composer/` and
  `vendor/autoload.php` on upgrade.
- Framework, leftover file: `composer.lock` was in the zip. The package is now
  assembled from an explicit file list.
- Framework, compatibility: unchanged on purpose, see the table above.
- JAMSS #21, 3 warnings: the log sanitiser's `/[\x00-\x1F\x7F]+/` looked like
  hex-encoded code. Now `/[[:cntrl:]]+/`, which matches the same characters.

## Data for the JED submission form

| Field | Value |
| --- | --- |
| Extension name | OIDC byHQ |
| Type | Free (non-commercial) |
| License | GNU/GPL v2 or later |
| Includes | Plugin (system plugin, `plg_system_hqoidc`) |
| Version | 1.2.1 (or the latest release) |
| Joomla versions | 5, 6 (tested on 5.4.12 and 6.2.2) |
| PHP requirement | 8.1 or newer, with the `json` and `openssl` extensions |
| Category | Access & Security > Site Access |
| Tags (suggested) | Authentication, Single Sign On, OpenID Connect, OAuth |
| Project / developer website | <https://oidc.byhq.ai> |
| Download link | <https://github.com/byhq-ab/joomla-hq-oidc/releases/latest> |
| Upload | `plg_system_hqoidc-<version>.zip` from the GitHub release, the exact file whose checksums are in `docs/updates.xml` |
| Documentation | <https://github.com/byhq-ab/joomla-hq-oidc#readme> |
| Support | <https://github.com/byhq-ab/joomla-hq-oidc/issues> |
| License link | <https://github.com/byhq-ab/joomla-hq-oidc/blob/main/LICENSE> |
| Demo | none (JED forbids production sites as demos) |
| Update server | <https://byhq-ab.github.io/joomla-hq-oidc/updates.xml> |
| Developer | byHQ AB, hello@byhq.se |

The listing also needs a description and images (logo, screenshots); those are
content, not covered here.

## For each new release

1. Build with `./build.sh` and run `tools/jedcheck.php` on the zip: no errors,
   and any new warning explained in this file.
2. Release as described in the README.
3. Upload the same zip to the JED listing and update the version there.

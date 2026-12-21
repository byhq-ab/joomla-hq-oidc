#!/usr/bin/env bash
# Build the installable Joomla zip for plg_system_hqoidc.
#
# Usage: ./build.sh
# Output: ./dist/plg_system_hqoidc-<version>.zip

set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
PLUGIN_DIR="${ROOT}/plg_system_hqoidc"
DIST_DIR="${ROOT}/dist"
COMPOSER="${ROOT}/composer.phar"

if [[ ! -f "${COMPOSER}" ]]; then
    echo "composer.phar not found at ${COMPOSER}" >&2
    echo "Fetch it with: php -r \"copy('https://getcomposer.org/installer', 'composer-setup.php');\" && php composer-setup.php --install-dir=. && rm composer-setup.php" >&2
    exit 1
fi

# Read version from manifest.
VERSION="$(grep -oE '<version>[^<]+</version>' "${PLUGIN_DIR}/hqoidc.xml" | head -1 | sed -E 's:</?version>::g')"
if [[ -z "${VERSION}" ]]; then
    echo "Could not read version from hqoidc.xml" >&2
    exit 1
fi

echo "==> Building plg_system_hqoidc ${VERSION}"

echo "==> Reinstalling vendor/ (no-dev, optimized autoloader)"
( cd "${PLUGIN_DIR}" && rm -rf vendor composer.lock && php "${COMPOSER}" install --no-dev --optimize-autoloader --quiet )

mkdir -p "${DIST_DIR}"
ZIP="${DIST_DIR}/plg_system_hqoidc-${VERSION}.zip"
rm -f "${ZIP}"

# Stage the package. vendor/ ships only firebase/php-jwt's sources and LICENSE:
# the plugin registers its own PSR-4 loader for Firebase\JWT (see
# HqOidc::ensureVendorAutoload), so Composer's generated autoloader and the
# library's README/CHANGELOG/composer.json stay out of the zip.
STAGE="$(mktemp -d)"
trap 'rm -rf "${STAGE}"' EXIT
PKG="${STAGE}/pkg"
mkdir -p "${PKG}/vendor/firebase/php-jwt"
( cd "${PLUGIN_DIR}" && cp -R hqoidc.xml script.php services src language "${PKG}/" )
cp -R "${PLUGIN_DIR}/vendor/firebase/php-jwt/src" "${PLUGIN_DIR}/vendor/firebase/php-jwt/LICENSE" \
    "${PKG}/vendor/firebase/php-jwt/"
find "${PKG}" -name '.DS_Store' -delete

# JED Checker (rule PH1) wants a license notice in every PHP file. Most of
# php-jwt's files have none; add one naming the library's own license.
JWT_LICENSE="$(php -r '$l = json_decode(file_get_contents($argv[1]), true)["license"] ?? ""; echo implode(" ", (array) $l);' \
    "${PLUGIN_DIR}/vendor/firebase/php-jwt/composer.json")"
if [[ "${JWT_LICENSE}" != "BSD-3-Clause" ]]; then
    echo "firebase/php-jwt license is '${JWT_LICENSE}', expected BSD-3-Clause; review build.sh" >&2
    exit 1
fi
for f in "${PKG}"/vendor/firebase/php-jwt/src/*.php; do
    if ! grep -q '@license' "${f}"; then
        php -r '$f = $argv[1]; $s = file_get_contents($f);
            $h = "<?php\n\n/**\n * Part of firebase/php-jwt, unmodified apart from this notice.\n *\n * @license  BSD-3-Clause, see vendor/firebase/php-jwt/LICENSE\n */\n";
            if (strncmp($s, "<?php\n", 6) !== 0) { fwrite(STDERR, "unexpected start of $f\n"); exit(1); }
            file_put_contents($f, $h . substr($s, 6));' "${f}"
    fi
done

echo "==> Packaging ${ZIP}"
( cd "${PKG}" && zip -rqX "${ZIP}" . )

echo "==> Done"
ls -lh "${ZIP}"

echo "==> Checksums for docs/updates.xml (Joomla verifies the download against them)"
echo "<sha256>$(shasum -a 256 "${ZIP}" | cut -d' ' -f1)</sha256>"
echo "<sha512>$(shasum -a 512 "${ZIP}" | cut -d' ' -f1)</sha512>"

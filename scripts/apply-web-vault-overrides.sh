#!/usr/bin/env bash
#
# scripts/apply-web-vault-overrides.sh  --  apply this repo's UI overrides to a
# freshly extracted bw_web_builds release.
#
#   - public/css/vaultwarden.css  hides UI for unsupported features
#   - public/dettaglio/           Dettaglio Studio theme (CSS, fonts, logo, icons)
#
# Usage: bash scripts/apply-web-vault-overrides.sh [web-vault directory]
# Safe to run more than once on the same directory.
#
set -euo pipefail

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
VAULT="${1:-${ROOT}/public/web-vault}"

if [ ! -f "${VAULT}/index.html" ]; then
  echo "ERROR: ${VAULT}/index.html not found; extract bw_web_builds first" >&2
  exit 1
fi

mkdir -p "${VAULT}/css" "${VAULT}/dettaglio" "${VAULT}/images"
cp "${ROOT}/public/css/vaultwarden.css" "${VAULT}/css/"
cp -R "${ROOT}/public/dettaglio/." "${VAULT}/dettaglio/"
cp "${ROOT}"/public/dettaglio/images/*.png "${VAULT}/images/"
cp "${ROOT}/public/dettaglio/images/favicon.ico" "${VAULT}/favicon.ico"

# Link the theme at the start of <body>, after the app's own stylesheets, and
# rebrand the static metadata. Absolute URL: 404.html is served at any path.
LINK='<link rel="stylesheet" href="/dettaglio/dettaglio.css"/>'
for page in index.html 404.html; do
  file="${VAULT}/${page}"
  [ -f "${file}" ] || continue
  if ! grep -qF "${LINK}" "${file}"; then
    sed -i.bak -E "s|(<body[^>]*>)|\1${LINK}|" "${file}"
  fi
  sed -i.bak -E \
    -e 's|<title page-title>[^<]*</title>|<title page-title>Dettaglio Studio</title>|' \
    -e 's|(name="viewport" content=")width=1010"|\1width=device-width,initial-scale=1"|' \
    -e 's|(name="theme-color" content=")[^"]*|\1#161616|' \
    -e 's|(rel="mask-icon"[^>]* color=")[^"]*|\1#161616|' \
    "${file}"
  rm -f "${file}.bak"
  if ! grep -qF "${LINK}" "${file}"; then
    echo "ERROR: could not link the theme in ${file}" >&2
    exit 1
  fi
done

echo "Web vault overrides applied to ${VAULT}"

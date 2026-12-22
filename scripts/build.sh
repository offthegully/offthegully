#!/usr/bin/env bash
# Build the 11ty pages from ./src into ./site.
#
# Builds into _build/ first so a failed build leaves the live site alone.
# Then blog/, projects/ and photos/ (fully generated) are replaced, so a
# deleted post disappears; everything else is copied file by file, so app
# code living in site/<dir>/ is never removed.
set -euo pipefail

cd "$(dirname "$0")/.."

GENERATED_DIRS=(blog projects photos)

rm -rf _build
npx eleventy --output=_build --quiet

for dir in "${GENERATED_DIRS[@]}"; do
    rm -rf "site/${dir}"
done
cp -R _build/. site/
rm -rf _build

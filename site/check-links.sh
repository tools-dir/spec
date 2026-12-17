#!/usr/bin/env bash
# Build the site into a temporary folder and check every internal link and
# #fragment in the output with lychee (https://lychee.cli.rs/).
#
# External links are not checked (--offline), so the result does not depend
# on other sites being up.
#
# Usage, from anywhere:  bash site/check-links.sh
# Requires: hugo (extended), go, lychee.
set -euo pipefail

site_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
out_dir="$(mktemp -d)"
trap 'rm -rf "$out_dir"' EXIT

# The site is served under a sub-path (the path of baseURL, e.g. /spec/), so
# build into that sub-folder and let lychee resolve root-relative links from
# the folder above it.
base_path="$(cd "$site_dir" && hugo config --format json | sed -n 's/.*"baseurl": *"[a-z]*:\/\/[^/]*\(\/[^"]*\)".*/\1/p')"
base_path="${base_path:-/}"

hugo --source "$site_dir" --gc --minify --destination "$out_dir$base_path"

lychee --offline --include-fragments --index-files index.html \
  --root-dir "$out_dir" --no-progress \
  "$out_dir$base_path**/*.html"

#!/usr/bin/env bash
# Builds the offline demo as static files in apps/web/out, ready for the Hugging Face Space.
# deploy.sh uploads the result; scripts/ci-local.sh runs this as the hf-space job's build.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
pnpm install --frozen-lockfile
rm -rf apps/web/out
# The export shares apps/web/.next with the normal build: keep a local online build and put it back after.
if [ -d apps/web/.next ]; then
  saved=$(mktemp -d "${TMPDIR:-/tmp}/hope-next.XXXXXX")
  mv apps/web/.next "$saved/"
  trap 'rm -rf apps/web/.next; mv "$saved/.next" apps/web/.next; rmdir "$saved"' EXIT
fi
HOPE_STATIC_EXPORT=1 NEXT_PUBLIC_HOPE_STATIC=1 NEXT_PUBLIC_HOPE_API_URL= pnpm --filter @hope/web build
# HF serves /x as x.html only when there is no x/ folder, so drop the folders that hold nothing but Next's
# segment-prefetch files (__next.*.txt). Those prefetches then 404 and links load the page itself.
find apps/web/out -mindepth 1 -type d ! -path 'apps/web/out/_next*' | sort -r | while read -r d; do
  if [ -f "$d.html" ] && [ -z "$(find "$d" -mindepth 1 ! -name '__next.*.txt' -print -quit)" ]; then rm -rf "$d"; fi
done
# Bid workspaces need the Hope server and nothing in the demo links to one, so drop their folder too:
# with it gone, /hope/bids loads bids.html directly instead of "Entry not found".
rm -rf apps/web/out/hope/bids
cp infra/hf-space/README.md apps/web/out/README.md

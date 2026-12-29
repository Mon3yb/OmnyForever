#!/usr/bin/env bash
# Which games a release is for, from its tag (or, for a dry run, the game chosen by hand):
#   v0.9.0-beta26            both: every game in the Core's TOC (WoW Forever and Retail)
#   v0.9.0-beta26-forever    WoW Forever only: players on Retail keep the version they have
#   v0.9.0-beta26-retail     Retail only
# Prints "args=<arguments for the packager>" for GITHUB_OUTPUT. Any other ending is an error, so a mistyped tag
# does not go out to everybody.
#   bash .github/release-games.sh <tag | both | forever | retail>
set -euo pipefail
name="${1:-}"
if [[ $name =~ ^v[0-9]+\.[0-9]+\.[0-9]+(-(alpha|beta)[0-9]+)?(-(forever|retail))?$ ]]; then
  game="${BASH_REMATCH[4]:-both}"
elif [[ $name == both || $name == forever || $name == retail ]]; then
  game="$name"
else
  echo "Not a release tag: '$name' (v1.2.3 or v1.2.3-beta4, then nothing, -forever or -retail)" >&2
  exit 1
fi
echo "Release for: $game" >&2
if [[ $game == both ]]; then echo "args="; else echo "args=-g $game"; fi

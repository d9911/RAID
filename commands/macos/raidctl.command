#!/bin/sh
# Offline report tool. Without arguments it shows the sample report.
# Example: sh commands/macos/raidctl.command inspect report.txt
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
command -v cargo >/dev/null 2>&1 || { echo 'Install Rust first: https://www.rust-lang.org/tools/install' >&2; exit 1; }
RAID_CACHE_DIR=${RAID_CACHE_DIR:-"$root/app/raidctl/data/cache"}
export RAID_CACHE_DIR
[ "$#" -gt 0 ] || set -- inspect "$root/app/raidctl/tests/fixtures/controller-empty.txt"
exec cargo run --quiet --frozen --offline --manifest-path "$root/app/raidctl/Cargo.toml" -- "$@"

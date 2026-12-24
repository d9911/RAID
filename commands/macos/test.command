#!/bin/sh
# Runs the raidctl tests. No network and no hardware access.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
command -v cargo >/dev/null 2>&1 || { echo 'Install Rust first: https://www.rust-lang.org/tools/install' >&2; exit 1; }
exec cargo test --frozen --offline --manifest-path "$root/app/raidctl/Cargo.toml"

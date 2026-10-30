#!/bin/sh
set -eu
cd -- "$(dirname -- "$0")"
command -v cargo >/dev/null 2>&1 || { echo 'Install Rust/Cargo. Windows GUI is separate; this prints an offline fixture.' >&2; exit 1; }
exec cargo run --frozen --offline -- inspect tests/fixtures/controller-empty.txt

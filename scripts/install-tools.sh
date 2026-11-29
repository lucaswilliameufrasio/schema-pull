#!/usr/bin/env bash
# Install the generators this repository runs.
# Rust tools go through cargo, the Go tool through go install.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export PATH="${HOME}/.cargo/bin:$(go env GOPATH)/bin:${PATH}"

cargo install sea-orm-cli
cargo install diesel_cli --no-default-features --features "postgres sqlite mysql mariadb"
go install github.com/go-jet/jet/v2/cmd/jet@latest

cd "$root/recipes/node"
npm install

cd "$root/recipes/elixir"
mix local.hex --force
mix deps.get
mix test

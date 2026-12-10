#!/usr/bin/env bash
# Run from any working directory; requires Okkama 0.7.4, Blade and Sparrow.
set -euo pipefail
cd "$(dirname "$0")/.."
okkama --version
make build
blade run -- book 1 600 660 | grep -F 'Booked. Count: 1'
make worker | grep -F 'Processed: 2'
make cron-demo | grep -F 'Trainer: Alex'
make test
make test-interpreter
python3 -m json.tool api/openapi.json >/dev/null

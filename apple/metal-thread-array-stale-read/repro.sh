#!/bin/bash
# Builds and runs stale_read.mm. Exit status 1: wrong numbers were read; 0: none.
set -e
cd "$(dirname "$0")"
sw_vers
xcrun metal --version | head -1
bin=$(mktemp -d)
clang++ -std=c++17 -O2 -fobjc-arc -framework Metal -framework Foundation stale_read.mm -o "$bin/stale_read"
"$bin/stale_read"

#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
mkdir -p build/pynq-z2-tests
for bench in tb_local_memory tb_standalone; do
    image="$ROOT/build/pynq-z2-tests/$bench.vvp"
    iverilog -g2012 -s "$bench" -o "$image" -f fpga/scripts/sources.f "fpga/tb/$bench.sv"
    (cd fpga/program && vvp "$image")
done

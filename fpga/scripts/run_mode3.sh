#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"
command -v iverilog >/dev/null || { echo "ERROR: iverilog missing"; exit 127; }
command -v vvp >/dev/null || { echo "ERROR: vvp missing"; exit 127; }
OUT="${1:-build/mode3}"
mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd)"
iverilog -g2012 -s tb_mode3_capture -o "$OUT/mode3.vvp" -f fpga/scripts/sources.f fpga/tb/tb_mode3_capture.sv
(cd fpga/program && vvp "$OUT/mode3.vvp" "+csv=$OUT/mode3_sim.csv" "+vcd=$OUT/mode3_sim.vcd") | tee "$OUT/mode3_sim.log"
python3 fpga/scripts/plot_mode3.py "$OUT/mode3_sim.csv" "$OUT/mode3_timing.png"
echo "Mode 3 simulation files: $OUT/mode3_sim.csv, $OUT/mode3_sim.vcd, $OUT/mode3_timing.png"

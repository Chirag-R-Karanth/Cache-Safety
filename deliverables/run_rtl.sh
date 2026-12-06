#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/professor
out="$(pwd)/build/professor"
bash fpga/scripts/test.sh 2>&1 | tee "$out/rtl-tests.log"
# Instrument a disposable copy; do not modify the original bench.
python3 - "$out" <<'PY'
from pathlib import Path
import sys
out=Path(sys.argv[1])
s=Path('fpga/tb/tb_standalone.sv').read_text()
needle='module tb_standalone;'
assert s.count(needle)==1
s=s.replace(needle,needle+'\n initial begin $dumpfile("standalone.vcd"); $dumpvars(0,tb_standalone); end')
(out/'tb_wave.sv').write_text(s)
PY
iverilog -g2012 -s tb_standalone -o "$out/wave.vvp" -f fpga/scripts/sources.f "$out/tb_wave.sv"
(cd fpga/program; vvp "$out/wave.vvp" | tee "$out/wave.log"; mv standalone.vcd "$out/")

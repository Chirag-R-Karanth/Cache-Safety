# Professor demonstration — Cache-Safety
Source baseline: prod 7fe97666828d31dca1beef2641860cb60d990004, PR #17. All archived results are simulations, not physical board captures.
## Open in this order
1. [Technical report](REPORT.md)
2. [Cache locality report](../sim/results/demo/report.html) and [capacity sweep](../sim/results/sweep/hit-rate-vs-capacity.svg)
3. [Spectre model timing](../results/results/spectre/signature.svg) and [recovery data](../results/results/spectre/recovery.csv)
4. [Mitigation matrix](../results/results/mitigations/mitigation_table.svg)
5. [FPGA architecture and validation](../fpga/README.md)
## Reproduce
From repository root in Bash with Icarus Verilog, Python 3, matplotlib, and optionally MATLAB and Vivado:
```sh
bash deliverables/run_rtl.sh
python3 deliverables/plot.py
vivado -mode batch -source fpga/scripts/build.tcl -tclargs build/professor-fpga
vivado -mode batch -source deliverables/postroute.tcl -tclargs build/professor-fpga
```
Run MATLAB from root: `run('deliverables/analysis.m')`. Open build/professor/standalone.vcd in GTKWave; select clk, events, result, cycles, retired, load_services, load_misses. events bits 0/1/2/4/8/9 are service/miss/refill/squash/reset released/completion. Run make waves for PicoRV32 smoke waveform. Run make test-riscv with the documented toolchain for attack regressions. Existing dashboard: streamlit run host/dashboard.py.
No new simulator or Vivado execution is claimed by this commit. Generated output stays in build/. Physical board evidence is pending.

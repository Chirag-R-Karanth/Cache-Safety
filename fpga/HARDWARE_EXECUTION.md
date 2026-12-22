# Hardware execution: PYNQ-Z2 (Windows or Linux)
## A. No board required
1. Install Vivado with Zynq-7000 device support and ILA IP. Open Vivado Tcl Shell or source settings64.sh on Linux.
2. Clone and select hardware: git clone -b hardware https://github.com/Chirag-R-Karanth/Cache-Safety.git ; cd Cache-Safety.
3. In Bash with Icarus installed run bash fpga/scripts/test.sh. Expect PASS for local memory and standalone, SIM rows for modes 0–3 (mode 3 repeats after clock loss). Expected result 00013be1, LED 7, two load miss decisions. Stop on failure.
4. From a Vivado-enabled shell run:
```
vivado -mode batch -source fpga/scripts/build.tcl -tclargs build/pynq-z2
```
Use a new output directory on retry. If synthesis fails inspect project runs/synth_1/runme.log; check device support, ILA and source errors. If BRAM inference fails inspect synthesis-utilization.rpt. If routing or DRC fails inspect route-status.rpt, drc.rpt and impl_1/runme.log. If timing fails inspect timing.rpt; do not bypass checks.
5. Inspect utilization.rpt, timing.rpt, validation.txt, drc.rpt, route-status.rpt. Require complete routing, no DRC errors/critical warnings, nonnegative setup/hold slack and review unconstrained internal paths. Confirm standalone.bit and standalone.ltx exist. No board required for these steps.
6. Open routed.dcp in Vivado GUI (Tcl: open_checkpoint build/pynq-z2/routed.dcp). Open Device view; capture placement/routing screenshot. Use report_power -file build/pynq-z2/power.rpt for estimated power. Open synthesized design in project and use Schematic for actual mapped logic. Record Vivado version, git rev-parse HEAD, and hashes of bit/ltx (PowerShell Get-FileHash or Linux sha256sum). Do not label estimates measured power.
## B. Physical board required
7. Power off board. JP1 JTAG, J9 USB, connect data-capable Micro USB to J8 PROG UART. No microSD or Ethernet. Power on. Install cable drivers if target absent.
8. Program from root: vivado -mode batch -source fpga/scripts/program.tcl -tclargs build/pynq-z2. If no target, check cable, jumpers, power, drivers and Hardware Manager connection. If multiple targets use documented target glob.
9. In Hardware Manager associate matching standalone.ltx; JTAG 6 MHz. Set ILA trigger rising events[9], near end of 1024-sample buffer. Set SW1/SW0 mode 00, hold BTN0 at least 50 ms, arm ILA, release reset. Expect LEDs 0–2 on, LED3 off, result 00013be1. If no capture check MMCM lock/reference clock, reset and trigger. H16 reference is PHY-derived even with Ethernet unplugged; verify experimentally.
10. Repeat modes 01,10,11. Export raw ILA CSV per run; preserve original and hash. Compare cycles, retired, load services, misses and result to same-commit SIM logs. Service and miss counts can overlap. Follow fpga/README.md for exact probe mapping and dashboard schema. Do not claim attack execution on board: fixed diagnostic ROM only.
11. Run `python3 -m unittest discover -s host/tests -v` to check the hardware CSV parser. For the integrated dashboard, use the historical `prod` branch (PR #17) and only genuine capture summaries. Independently repeat or review raw captures. Mark board validation complete only after all checks pass.
## Status
PR #17 reports simulation and supplemental Yosys checks. The [archived reports and raw mode 0/1 captures](../evidence/) record later evidence; review their provenance and repeat the validation gates independently before claiming fresh board verification. No SD card needed. See fpga/README.md for pin map and detailed sources.

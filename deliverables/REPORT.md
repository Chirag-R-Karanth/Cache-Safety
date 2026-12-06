# FPGA-oriented technical report
## Objective
Demonstrate cache locality, transient cache-state persistence and mitigation in a custom five-stage RV32I core. Target PYNQ-Z2 xc7z020clg400-1, PL only, isolated synthetic workload, no ARM/DDR/AXI dependence.
## Architecture
125 MHz board reference -> MMCM 25 MHz -> RV32I core + predictor + L1 cache -> local instruction/data BRAM. ILA monitors pipeline, cache and completion counters. Two switches select mitigation mode; LEDs indicate retirement, load service, miss and trap.
## Archived evidence
PR #17 reports 16 software tests, 31 RV32I cases, wrapper checks in all four modes, and supplemental Yosys mapping of 1 RAMB18E1 and 1 RAMB36E1, 6687 estimated logic cells and 10548 flip-flops (excludes MMCM/ILA). Not independently rerun here.
Archived synthetic Spectre trials: 7/7 recovered, 5 versus 12 cycles, difference 7 cycles, ratio 2.4. Archived mitigation CSV shows speculative-fill restriction suppresses leakage in both models; serialization alone only suppresses the Meltdown model. Zero reported IPC overhead is workload-specific and rounded; archived CSV lacks raw cycle and retirement counts.
## FPGA diagnostic
Expected result 0x00013be1, LED mask 7, two load miss decisions; wrapper asserts these in each mode. Load service and miss counters are not mutually exclusive. This diagnostic does not run the attack experiments on the board.
## Pending gates
Vivado synthesis, route, DRC, setup/hold timing, unconstrained-path review, final utilization, estimated power, bitstream and probes; post-route timing simulation requires a compatible top-level testbench and simulation libraries. Physical JTAG/ILA capture and independent verification remain pending. Never label simulation data hardware_ila.
## Presentation
Show cache locality plots, then RTL cache state and timing, then mitigation matrix, then FPGA design and evidence ledger. Explain why a squash removes architectural effects but can leave microarchitectural state. Invalidation clears validity, not necessarily stored data bits. Do not claim measured board power or physical timing.

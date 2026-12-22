# Standalone PYNQ-Z2 deployment

The bitstream targets the **XC7Z020CLG400-1** and runs the existing five-stage RV32I core in programmable logic. It boots a fixed synthetic workload from instruction BRAM and uses an isolated, byte-writable data BRAM. USB-JTAG provides programming and ILA capture. Leave the microSD and Ethernet ports empty. The design does not instantiate the Zynq processing system or connect to DDR, AXI, or host memory.

## Board connections

1. Turn the board off. Set the **JP1 boot jumper** to the board's **JTAG** position and the **J9 power jumper** to **USB**.
2. Connect a data-capable Micro-USB cable from the local Vivado computer to **J8 PROG UART**. Install the Vivado cable drivers if Hardware Manager cannot see the board.
3. Turn on the board power switch. The red power LED should light.
4. Use **BTN0** to reset and restart a run, holding it for at least 50 ms. Set the two slide switches before releasing BTN0. Switch changes during a run take effect on the next reset.

The pin assignments all use LVCMOS33. TUL's board file identifies H16 as a 125 MHz PL reference supplied by the onboard Ethernet PHY. No network connection or PHY configuration is used. Holding the PHY in reset disables the reference clock. Confirm stable capture with Ethernet disconnected as part of board validation.

| Signal | FPGA pin | Function |
| --- | --- | --- |
| PL reference | H16 | 125 MHz input buffered and divided to 25 MHz by an MMCM |
| BTN0 | D19 | Debounced active-high reset |
| SW0 | M20 | Disable speculative fill |
| SW1 slide switch | M19 | Serialize branch handling |
| LD0 | R14 | Sticky instruction retire observed |
| LD1 | P14 | Sticky load served by a valid cache line |
| LD2 | N16 | Sticky load miss decision observed |
| LD3 | M14 | Sticky core trap observed |

Sources [TUL PYNQ-Z2 reference manual, sections 3–5 and 12](https://www.mouser.com/datasheet/2/744/pynqz2_user_manual_v1_0-1525725.pdf), [TUL pin map in AMD Board Store](https://github.com/Xilinx/XilinxBoardStore/blob/9c2399296606faa72d90f65a0419d6a86eb20bf4/boards/TUL/pynq-z2/A.0/part0_pins.xml), [AMD Board Store clock and part definition](https://github.com/Xilinx/XilinxBoardStore/blob/9c2399296606faa72d90f65a0419d6a86eb20bf4/boards/TUL/pynq-z2/A.0/board.xml).

## Build and program

Run from the repository root using a local Vivado installation with 7-series Zynq device support and the ILA IP. The build uses part selection directly and needs no separately installed board preset.

```sh
vivado -mode batch -source fpga/scripts/build.tcl
vivado -mode batch -source fpga/scripts/program.tcl -tclargs build/pynq-z2
```

Use `-tclargs build/pynq-z2-run2` on the build command for another build directory. The build rejects existing output directories to avoid reusing stale artifacts. The debugger uses 6 MHz JTAG TCK with the 25 MHz fabric clock. When multiple JTAG targets are connected, pass the desired target glob as a second programming argument. Reprogram after power cycling.

| Generated file | Purpose |
| --- | --- |
| `synthesis-utilization.rpt` | Hierarchical synthesis utilization and BRAM inspection |
| `utilization.rpt` | Implemented LUT, flip-flop, BRAM and clocking use, including ILA |
| `route-status.rpt`, `drc.rpt` | Routing completeness and design rule checks |
| `timing.rpt`, `validation.txt` | Timing summary, setup/hold slack and Vivado version |
| `routed.dcp` | Routed design for inspecting timing and probes |
| `standalone.bit`, `standalone.ltx` | Matching volatile configuration and ILA probes |

Review the reports for completed routing, DRC findings, non-negative timing, unconstrained internal paths and utilization. The script checks dedicated BRAM inference for both memories, rejects DRC errors and critical warnings, and requires non-negative setup and hold slack before generating the programming files. Keep generated artifacts and captures in the ignored `build/` directory or an external artifact store. Record the Git commit, Vivado version and bitstream SHA-256 with the reports.

## Architecture and branch audit

- `main` at `715b17f` contains the Phase 8 dashboard, Phase 7 mitigations and archived results. `develop` at `240f435` is its Phase 4 ancestor. Using `main` retains the existing mitigation and experiment behavior.
- The original core, predictor and cache stay in the data path. Core-level debug ports expose real pipeline and cache events. The existing cache uses asynchronous lookup and resettable metadata. Dedicated BRAM inference is required for the added backing memories. The cache remains implemented according to its existing RTL.
- Instruction memory is a synchronous 512 × 32 ROM and rejects unaligned or out-of-range fetches with an illegal instruction. Fetch redirects cancel pending ROM responses. Data memory is a synchronous 1,024 × 32 BRAM with byte strobes, local byte addresses `0x000` through `0xfff`, and no external address decoder. Out-of-range data reads return zero and writes are dropped.
- On lock, the controls settle for about 10 ms, then the wrapper clears all 1,024 data words before releasing the core. BTN0 restarts this sequence and samples the debounced switch modes. The processor uses the same clock as the ILA. Loss of MMCM lock reasserts reset.
- The bundled workload performs fixed synthetic stores, cold and warm loads, and a bounded branch loop. It publishes the result of its computation via the data bus at `0xfc`. Hardware captures the real store payload and freezes counters when the backing RAM acknowledges it. The workload then loops locally. The ROM has no runtime upload path.
- The workload measures a functional cache and pipeline diagnostic. It does not establish that a switch mode prevents a particular speculative side channel. The existing simulation remains the place to run those experiments.

The checked-in ROM image is packed from `program/workload.S`. To check reproducibility, use an RV32I-capable GCC prefix such as `riscv-none-elf-` or `riscv64-unknown-elf-` and compare the generated image.

```sh
mkdir -p build/rom
CROSS=riscv-none-elf-
"${CROSS}gcc" -march=rv32i -mabi=ilp32 -nostdlib -Wl,-Ttext=0,--build-id=none \
  fpga/program/workload.S -o build/rom/workload.elf
"${CROSS}objcopy" -O binary build/rom/workload.elf build/rom/workload.bin
python3 tests/bin2hex.py build/rom/workload.bin build/rom/workload.mem
python3 - <<'PY'
from pathlib import Path
image = Path("build/rom/workload.mem")
words = image.read_text().splitlines()
assert 0 < len(words) <= 512
image.write_text("\n".join(words + ["00000000"] * (512 - len(words))) + "\n")
PY
cmp build/rom/workload.mem fpga/program/workload.mem
```

## ILA capture and independent board validation

Open Vivado Hardware Manager on the same local computer, connect to the local server, and associate the `.ltx` from the same build as the programmed `.bit`. In the GUI choose a JTAG frequency of 6 MHz. The `diagnostics` ILA captures 1,024 samples.

| Probe | Width | Signal |
| --- | ---: | --- |
| 0 | 16 | Events described below |
| 1 | 32 | Writeback PC, meaningful with the writeback-valid bit in probe 0 |
| 2 | 32 | Cache backing-memory byte address |
| 3 | 32 | Captured result word |
| 4 | 32 | Fabric cycles from core release through the result write acknowledgement |
| 5 | 32 | Retire pulses accumulated over that interval |
| 6 | 32 | Loads served by a valid line, including the re-service after a refill |
| 7 | 32 | Load miss decisions, including a miss whose refill is suppressed |
| 8 | 4 | Sticky LED mask |

`events[15:12]` are WB/MEM/EX/ID valid in descending order. `[11:10]` are SW1/SW0. `[9]` is sticky completion, `[8]` is processor reset released, and `[7:4]` are trap, speculative window, memory busy, and squash. `[3:0]` are mitigation suppression, final refill beat, load miss, and load service. Probe 6 and probe 7 count different events. A refill followed by a load service can increment both counters.

1. Set an ILA trigger on the rising edge of `events[9]` (binary compare pattern `XXXXXXRXXXXXXXXX`). Place the trigger near the end of the buffer to capture workload activity leading to completion.
2. Choose the switch mode, then hold BTN0 while arming the ILA. Release BTN0 to start the workload. Check probe 0 confirms that reset released and shows the selected mode.
3. Export the full ILA waveform as CSV via the waveform window. Retain the original file. At the completion sample, read probes 3 through 8 for the measurement row. Set the result radix to hex and measurements to unsigned decimal, or convert explicitly from the export radix.
4. Repeat each mode after reset with Ethernet disconnected. Check that LD0–LD2 light and LD3 stays dark, the raw trace includes retirement and refill activity, and the result is stable. Independently compute the expected result from the assembly: the initial word and eight loop additions give `9 × 0x2319 = 0x00013be1`. Verify mode, result and counters against the `SIM` lines from `fpga/scripts/test.sh`, using the same source commit and ROM. Have another operator repeat the procedure or review the raw traces and hashes against the measurement rows. Record discrepancies and the clock behavior before marking physical validation complete.

[AMD ILA waveform trigger and export guide](https://docs.amd.com/r/en-US/ug908-vivado-programming-debugging/Using-Waveform-ILA-Trigger-and-Export-Features).

## Dashboard CSV

Create a new CSV containing one completion row per raw capture. Use this exact header.

```csv
source,capture_id,capture_sha256,bitstream_sha256,clock_hz,mode,cycles,retired,load_services,load_misses,result_hex,led_mask
```

Use `hardware_ila` for `source`, a unique capture ID, and the SHA-256 of the raw ILA CSV and programmed bitstream. Use `25000000` for `clock_hz`. Map the switch bits to a decimal mode (0–3) and use decimal for all counts and the LED mask. Enter the result as eight hex digits without a prefix. Include only captured completions. The importer checks the schema and numeric ranges. Hashes and the source declaration come from the operator.

```sh
# Integrated dashboard: see draft PR #17 and the historical prod branch.
# Choose Standalone hardware CSV and upload the measurement summary.
# The hardware-only branch keeps host/hardware_csv.py and its tests.
```

The integrated dashboard on the historical `prod` branch labels saved RTL simulation, legacy overlay readings and the synthetic fallback; its standalone hardware view requires a valid summary.

## Validation status

| Gate | Status |
| --- | --- |
| C++ cache simulator and PicoRV32 smoke test | 16 simulator tests passed and PicoRV32 smoke passed |
| Existing directed and random RV32I regressions | 31 cases passed, including 20 random seeds, plus BHT, BTB, LRU and PLRU unit tests |
| Standalone wrapper and local memory benches | Passed under Icarus, with all four switch modes |
| Dashboard CSV schema and source views | Parser and Streamlit smoke checks passed |
| Supplemental synthesis of the board-independent RTL | sv2v and Yosys 0.52 mapped one RAMB18E1 and one RAMB36E1. Yosys reported zero structural check problems. |
| Vivado synthesis, implementation, DRC, timing, utilization and artifact generation | Pending local Vivado run |
| USB-JTAG programming, ILA readout and independent board validation | Pending physical PYNQ-Z2 |

The Yosys 7-series mapping estimated 6,687 logic cells and reported 10,548 flip-flops. This count covers the standalone subsystem, with the board-level MMCM and ILA excluded. Archived Vivado 2018.3 timing, utilization, DRC and route reports are retained in [evidence/vivado](../evidence/vivado/). The archived validation summary reports setup slack 17.704 ns and hold slack 0.044 ns. These are historical reports, not a fresh validation.

Run `fpga/scripts/test.sh` and `python3 -m unittest discover -s host/tests -v` from the repository root. Run the main-branch `make test` in a separate disposable checkout if you need to preserve experiment files in your working tree. The existing RISC-V regression regenerates some results.

# Cache-Safety

**RISC-V cache architecture, transient-execution security, and FPGA implementation.**

A research-oriented educational project combining a C++ cache simulator, a custom five-stage RV32I SystemVerilog core, synthetic Spectre-v1 and Meltdown-style experiments, cache mitigations, and a PYNQ-Z2 FPGA diagnostic.

[Research scope](docs/threat-model.md) · [Architecture](docs/architecture.md) · [Experimental results](docs/results.md) · [FPGA hardware](https://github.com/Chirag-R-Karanth/Cache-Safety/tree/hardware) · [Project archive DOI](https://doi.org/10.5281/zenodo.25452627)

> All security experiments use an isolated synthetic core and controlled workloads. Do not infer commercial CPU vulnerability, physical attack execution, or production-ready mitigation effectiveness from these results.

## Overview

```mermaid
flowchart LR
    A["C++ cache simulator"] --> B["Cache locality & replacement analysis"]
    C["RV32I core"] --> D["Branch predictor + L1 cache"]
    D --> E["Synthetic transient-execution tests"]
    E --> F["Mitigation comparison"]
    D --> G["PYNQ-Z2 diagnostic"]
    B --> H["Archived results & dashboard"]
    F --> H
```

## Archived results

| Experiment | Recorded outcome | Evidence |
| --- | --- | --- |
| Cache design-space sweep | 98.4% hit rate on loop reuse (4-way LRU) | [Sweep CSV](sim/results/sweep/comparison.csv) |
| Spectre-v1 model | 7/7 synthetic trials; 5-cycle cached vs 12-cycle other minimum | [Recovery CSV](results/spectre/recovery.csv) |
| Meltdown-style model | Simulated permission fault and transient cache-state persistence | [Phase 6 report](docs/build-reports/phase-6-meltdown.md) |
| Mitigations | Speculative-fill restriction suppressed both synthetic leaks; IPC reported at rounded precision | [Comparison CSV](results/mitigations/comparison.csv) |
| PYNQ-Z2 | Archived Vivado reports, matched bitstream/probes and two raw ILA captures | [Hardware evidence](https://github.com/Chirag-R-Karanth/Cache-Safety/tree/hardware/evidence) |

The table summarizes archived evidence, not newly executed tests. FPGA runs a fixed functional diagnostic workload, not the attack experiments.

| Cache sweep | Archived RTL model |
| --- | --- |
| ![Cache simulator hit rate](sim/results/sweep/hit-rate-comparison.svg) | ![Synthetic RTL timing signature](results/spectre/signature.svg) |

## Deliverables

`main` is the core reproducible software/RTL implementation. Each specialist branch contains its own deliverable and only the dependencies needed to use it.

| Branch | Contents |
| --- | --- |
| [hardware](https://github.com/Chirag-R-Karanth/Cache-Safety/tree/hardware) | PYNQ-Z2 RTL, constraints, Vivado scripts, reports, bitstream, ILA captures, board photos, KiCad/Logisim |
| [matlab](https://github.com/Chirag-R-Karanth/Cache-Safety/tree/matlab) | MATLAB analysis and educational animations with required archived CSV inputs |
| [simulink](https://github.com/Chirag-R-Karanth/Cache-Safety/tree/simulink) | Model generators, co-simulation setup and minimal required RTL/ROM |
| [R](https://github.com/Chirag-R-Karanth/Cache-Safety/tree/R) | Base R statistical analysis with source CSVs |
| [openroad](https://github.com/Chirag-R-Karanth/Cache-Safety/tree/openroad) | Nangate45 tag-lookup design slice and constraints |
| [vlsi](https://github.com/Chirag-R-Karanth/Cache-Safety/tree/vlsi) | Illustrative six-transistor hit logic, SPICE input and switch-level verifier |
| [python-visualization](https://github.com/Chirag-R-Karanth/Cache-Safety/tree/python-visualization) | Python visual demonstration and archived-data plotting |
| [deliverables-and-results](https://github.com/Chirag-R-Karanth/Cache-Safety/tree/deliverables-and-results) | Technical report and saved experimental evidence |

OpenROAD, SPICE, MATLAB, Simulink and co-simulation outputs are not claimed as newly verified. Review each branch's scope and validation status.

## Run locally

Requirements: C++17 compiler, Python 3.10+, Icarus Verilog, and an RV32I-capable GNU toolchain for the full test suite.

```bash
git clone https://github.com/Chirag-R-Karanth/Cache-Safety.git
cd Cache-Safety
make sim
make test-sim
./cache_sim --trace sim/traces/locality_demo.trace --out /tmp/cache-demo \
    --capacity 256 --line-size 64 --ways 2 --policy lru
```

```bash
make test-rtl
make test-riscv    # set RISCV_TC to the installed toolchain directory
make test
```

For the offline dashboard:

```bash
python3 -m pip install -r requirements.txt
streamlit run host/dashboard.py
```

The dashboard reads the archived files in `results/spectre/` and `results/mitigations/`. Run experiments in a separate checkout or preserve the archived files before regeneration; some existing scripts write into tracked result directories.

## Source layout

```text
sim/         C++ simulator, traces, tests and saved sweeps
rtl/         RV32I core, predictor, cache and replacement modules
tb/          RTL unit and integration benches
tests/       Directed RV32I tests and ISS cross-check
host/        Offline dashboard and host-side overlay interface
scripts/     Analysis and experiment runners
results/     Canonical archived RTL evidence (CSV and SVG)
docs/        Architecture, threat model, results, reports and specifications
data/        Experiment configuration and schema inputs
templates/   Data contract and experiment templates
```

## Development and history

- Core changes go through reviewed PRs to `main`; use specialist branches for their own deliverables rather than merging their full trees back into main.
- The [pre-cleanup main snapshot](https://github.com/Chirag-R-Karanth/Cache-Safety/tree/archive/pre-cleanup-main-2026-12-22) preserves removed planning files, duplicated archives and original extension paths.
- Earlier development branches and the existing FPGA/MATLAB draft PRs remain available for provenance, not silently merged as validated work.
- [Results guide](docs/results.md) · [Build reports](docs/build-reports/) · [Data contract](templates/RESULTS_SCHEMA.md)

MIT license: [LICENSE](LICENSE). The included PicoRV32 reference core retains [its own license](rtl/core/picorv32/COPYING).

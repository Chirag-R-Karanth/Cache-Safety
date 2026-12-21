[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.25450070.svg)](https://doi.org/10.5281/zenodo.25452627)
# Cache-Safety — Hardware Spectre/Meltdown Demonstration on FPGA

Cycle-accurate cache simulator + speculative RV32I core (SystemVerilog) that
demonstrates **Spectre v1** and a **Meltdown-style** transient-execution
attack with toggleable hardware mitigations, visualized on a real-time
dashboard. Target: PYNQ-Z1/Z2 (Zynq-7000).

> Educational project. See [docs/threat-model.md](docs/threat-model.md) for
> exactly what is and is not demonstrated. Do not target real machines or
> real secrets.

## Repository layout

```
sim/         Software cache simulator (design exploration, sweeps, AMAT)
rtl/         SystemVerilog: core (PicoRV32 fork), predictor, cache, mitigations, SoC top
attacks/     Spectre v1 + Meltdown victim/attacker source
tb/          Testbenches: unit, integration, attack
fpga/        PYNQ constraints, Vivado block design, build scripts
host/        PYNQ overlay control + Streamlit/Plotly dashboard
scripts/     Run/lint/build helper scripts
docs/        Architecture, threat model, results, build reports, spec
```

## Quick start

### Software cache simulator

```bash
make sim build cache_sim from sim/src/cache.cpp
make test-sim        # unit tests (Python unittest/pytest-compatible)
./cache_sim --trace sim/traces/locality_demo.trace --out /tmp/run \
    --capacity 256 --line-size 64 --ways 2 --policy lru
python3 scripts/run_sweep.py --binary ./cache_sim   # design-space sweep + chart
```

### RTL smoke test (Icarus Verilog)

```bash
make test-rtl        # compiles forked PicoRV32 + self-checking testbench
make waves           # same + VCD dump for GTKWave
```

### Full test suite

```bash
make test            # cache sim + RTL smoke + RISC-V suite (Phases 0-7)
make test-riscv      # RISC-V suite only (directed + ISS + randomized)
```

### Dashboard (Phase 8)

```bash
streamlit run host/dashboard.py   # live probe data + saved artifacts
```

### Results summary

| Phase | Deliverable | Key number |
|---|---|---|
| 0 | Cache sim + PicoRV32 smoke | builds + 5/5 unit tests |
| 1 | Cache design-space sweep | `hit-rate-comparison.svg`, `hit-rate-vs-capacity.svg`, `amat-vs-ways.svg` |
| 3 | BHT/BTB + late-resolving squash | 28/28 pass + predictor unit tests |
| 4 | L1 dcache + speculative fill side effect | `EXPECTFILL`/`EXPECTNOFILL` PASS |
| 5 | Spectre v1 PoC | **7/7 secrets recovered** (5 cyc hit vs 12 cyc miss) |
| 6 | Meltdown PoC | **PASS** (TRAP + `probe[secret]` cached) |
| 7 | Mitigations | `DISABLE_SPEC_FILL` stops both attacks @ 0% IPC overhead |

See [docs/results.md](docs/results.md) for per-phase charts and
interpretations; [docs/build-reports/](docs/build-reports/) for the
per-phase build reports and PR links.

## Toolchain

| Tool | Use |
|---|---|
| g++ (C++17) | cache simulator |
| Python 3.10+ | tests, sweeps, dashboard (`pip install -r requirements.txt`) |
| Icarus Verilog 11+ / GTKWave | RTL simulation & debug |
| Verilator | CI lint (GitHub Actions) |
| RISC-V GNU toolchain | compiling victim/attacker C (Phase 5+) |
| Xilinx Vivado | PYNQ bitstream (Phase 8) |
| PYNQ Python API | host-side overlay control |

## Architecture

```mermaid
flowchart TD

subgraph group_software_simulation["Software cache simulation"]
  node_trace_generator["Trace generator<br/>[gen_traces.py]"]
  node_trace_files["Trace files"]
  node_cache_sim["Cache simulator<br/>[cache.cpp]"]
  node_run_sweep["Design-space sweep<br/>[run_sweep.py]"]
  node_analyse["Cache analysis charts<br/>[analyse.py]"]
  node_sim_results[("Simulator results<br/>[run_summary.csv]")]
end

subgraph group_rtl_speculative_core["RTL speculative core"]
  node_core5["Core5 top<br/>[core5.sv]"]
  node_picorv32["PicoRV32 fork<br/>[picorv32.v]"]
  node_fetch_stage["Fetch stage<br/>[fetch.sv]"]
  node_decode_stage["Decode stage<br/>[decode.sv]"]
  node_execute_stage["Execute stage<br/>[execute.sv]"]
  node_mem_stage["Memory stage<br/>[mem_stage.sv]"]
  node_csr_regfile["CSR and regfile<br/>[csr.sv]"]
  node_predictor["BHT and BTB predictor<br/>[bht_2bit.sv]"]
  node_l1_dcache["L1 data cache<br/>[l1_dcache.sv]"]
  node_replacement["Replacement policies<br/>[replacement_lru.sv]"]
end

subgraph group_attacks_mitigations["Attacks and mitigations"]
  node_spectre_attack["Spectre v1 attack<br/>[spectre_v1.S]"]
  node_meltdown_attack["Meltdown attack<br/>[meltdown.S]"]
  node_integration_tb["Integration testbench<br/>[tb_core.sv]"]
  node_mitigation_report["Mitigation report"]
  node_plot_spectre["Spectre plotter<br/>[plot_spectre.py]"]
  node_attack_results[("Attack results<br/>[results.csv]")]
end

subgraph group_host_visualisation["Host visualisation"]
  node_dashboard["Streamlit dashboard<br/>[dashboard.py]"]
  node_pynq_overlay["PYNQ overlay<br/>[pynq_overlay.py]"]
end

node_researcher(("Researcher"))
node_pynq_fpga["PYNQ-Z1/Z2 FPGA"]

node_researcher -->|"runs simulator"| node_cache_sim
node_researcher -->|"launches dashboard"| node_dashboard
node_researcher -->|"runs comparisons"| node_mitigation_report
node_trace_generator -->|"writes traces"| node_trace_files
node_cache_sim -->|"reads traces"| node_trace_files
node_run_sweep -->|"invokes binary"| node_cache_sim
node_cache_sim -->|"writes metrics"| node_sim_results
node_analyse -->|"reads CSVs"| node_sim_results
node_run_sweep -->|"reads summaries"| node_sim_results
node_core5 -.->|"extends fork"| node_picorv32
node_core5 -.->|"executes pipeline"| node_fetch_stage
node_fetch_stage -.->|"feeds decode"| node_decode_stage
node_decode_stage -.->|"feeds execute"| node_execute_stage
node_execute_stage -.->|"feeds memory"| node_mem_stage
node_mem_stage -.->|"accesses cache"| node_l1_dcache
node_fetch_stage -.->|"uses predictor"| node_predictor
node_mem_stage -.->|"speculative fill"| node_l1_dcache
node_l1_dcache -.->|"selects victim"| node_replacement
node_core5 -.->|"tracks state"| node_csr_regfile
node_mitigation_report -->|"invokes testbench"| node_integration_tb
node_integration_tb -.->|"runs attacks"| node_spectre_attack
node_integration_tb -.->|"runs attacks"| node_meltdown_attack
node_mitigation_report -->|"writes comparison"| node_attack_results
node_plot_spectre -->|"reads results"| node_attack_results
node_dashboard -->|"reads probe"| node_pynq_overlay
node_dashboard -->|"reads artifacts"| node_attack_results
node_pynq_overlay -->|"replays artifacts"| node_attack_results
node_pynq_overlay -->|"drives registers"| node_pynq_fpga
node_integration_tb -.->|"simulates core"| node_core5

click node_trace_generator "https://github.com/chirag-r-karanth/cache-safety/blob/main/sim/traces/gen_traces.py"
click node_trace_files "https://github.com/chirag-r-karanth/cache-safety/blob/main/sim/traces/locality_demo.trace"
click node_cache_sim "https://github.com/chirag-r-karanth/cache-safety/blob/main/sim/src/cache.cpp"
click node_run_sweep "https://github.com/chirag-r-karanth/cache-safety/blob/main/scripts/run_sweep.py"
click node_analyse "https://github.com/chirag-r-karanth/cache-safety/blob/main/scripts/analyse.py"
click node_sim_results "https://github.com/chirag-r-karanth/cache-safety/blob/main/sim/results/demo/run_summary.csv"
click node_core5 "https://github.com/chirag-r-karanth/cache-safety/blob/main/rtl/core/core5.sv"
click node_picorv32 "https://github.com/chirag-r-karanth/cache-safety/blob/main/rtl/core/picorv32/picorv32.v"
click node_fetch_stage "https://github.com/chirag-r-karanth/cache-safety/blob/main/rtl/core/fetch.sv"
click node_decode_stage "https://github.com/chirag-r-karanth/cache-safety/blob/main/rtl/core/decode.sv"
click node_execute_stage "https://github.com/chirag-r-karanth/cache-safety/blob/main/rtl/core/execute.sv"
click node_mem_stage "https://github.com/chirag-r-karanth/cache-safety/blob/main/rtl/core/mem_stage.sv"
click node_csr_regfile "https://github.com/chirag-r-karanth/cache-safety/blob/main/rtl/core/csr.sv"
click node_predictor "https://github.com/chirag-r-karanth/cache-safety/blob/main/rtl/predictor/bht_2bit.sv"
click node_l1_dcache "https://github.com/chirag-r-karanth/cache-safety/blob/main/rtl/cache/l1_dcache.sv"
click node_replacement "https://github.com/chirag-r-karanth/cache-safety/blob/main/rtl/cache/replacement_lru.sv"
click node_spectre_attack "https://github.com/chirag-r-karanth/cache-safety/blob/main/tests/asm/spectre_v1.S"
click node_meltdown_attack "https://github.com/chirag-r-karanth/cache-safety/blob/main/tests/asm/meltdown.S"
click node_integration_tb "https://github.com/chirag-r-karanth/cache-safety/blob/main/tb/integration/tb_core.sv"
click node_mitigation_report "https://github.com/chirag-r-karanth/cache-safety/blob/main/scripts/mitigation_report.py"
click node_plot_spectre "https://github.com/chirag-r-karanth/cache-safety/blob/main/scripts/plot_spectre.py"
click node_attack_results "https://github.com/chirag-r-karanth/cache-safety/blob/main/results/results/spectre/results.csv"
click node_dashboard "https://github.com/chirag-r-karanth/cache-safety/blob/main/host/dashboard.py"
click node_pynq_overlay "https://github.com/chirag-r-karanth/cache-safety/blob/main/host/pynq_overlay.py"

classDef toneNeutral fill:#f8fafc,stroke:#334155,stroke-width:1.5px,color:#0f172a
classDef toneBlue fill:#dbeafe,stroke:#2563eb,stroke-width:1.5px,color:#172554
classDef toneAmber fill:#fef3c7,stroke:#d97706,stroke-width:1.5px,color:#78350f
classDef toneMint fill:#dcfce7,stroke:#16a34a,stroke-width:1.5px,color:#14532d
classDef toneRose fill:#ffe4e6,stroke:#e11d48,stroke-width:1.5px,color:#881337
classDef toneIndigo fill:#e0e7ff,stroke:#4f46e5,stroke-width:1.5px,color:#312e81
classDef toneTeal fill:#ccfbf1,stroke:#0f766e,stroke-width:1.5px,color:#134e4a
class node_trace_generator,node_trace_files,node_cache_sim,node_run_sweep,node_analyse,node_sim_results toneBlue
class node_core5,node_picorv32,node_fetch_stage,node_decode_stage,node_execute_stage,node_mem_stage,node_csr_regfile,node_predictor,node_l1_dcache,node_replacement toneAmber
class node_spectre_attack,node_meltdown_attack,node_integration_tb,node_mitigation_report,node_plot_spectre,node_attack_results toneMint
class node_dashboard,node_pynq_overlay toneRose
class node_researcher,node_pynq_fpga toneIndigo
```

## Documentation

- [Threat model](docs/threat-model.md)
- [Architecture](docs/architecture.md) — pipeline, cache org, diagrams
- [Results](docs/results.md) — analytics & interpretation
- [Build reports](docs/build-reports/) — per-phase status, tests, PR links

## Workflow

`main` (always green) ← `develop` ← feature branches. One PR per phase,
squash-merged after tests pass; phase tags `v0.1-cache-sim` … `v1.0-final`.

## License

MIT — see [LICENSE](LICENSE). PicoRV32 fork retains its own license
([rtl/core/picorv32/COPYING](rtl/core/picorv32/COPYING)).

## PYNQ-Z2 standalone FPGA

Build and program the [standalone PL design](fpga/README.md) with Vivado and USB-JTAG. The guide covers the board connections, ILA captures, dashboard import and validation status.

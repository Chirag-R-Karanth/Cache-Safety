# Cache-Safety | MATLAB analysis & animations


Requires MATLAB R2020a or newer with desktop graphics for GIF capture. No additional toolboxes intended.

From the repository root:

```matlab
addpath('matlab')
analyze_cache(fullfile(pwd,'build','matlab-analysis'))
animate_hardware(fullfile(pwd,'build','matlab-animations'))
```

Use new output directories on every run; existing data is never overwritten. Analysis reads the archived CSVs under results and produces JPEG and editable FIG files, plus derived.csv. Animation produces four GIFs and four final-frame JPEGs.

## Evidence classification
- Analysis: archived RTL simulation data, not newly executed simulation.
- Nanoseconds: projection at 25 MHz, not physical board timing.
- Animations: conceptual state transitions, not actual clock-cycle waveforms. The illustrated cache is not a complete physical cache layout.
- IPC: archived rounded values; no claim of zero true overhead.
- Physical FPGA validation and VCD-driven animation are outside this change.

## Validation checklist
Run both functions in MATLAB; verify five analysis JPEGs and FIGs, four GIFs and JPEGs, and derived.csv. Check seven recovery trials and seven-cycle separation against recovery.csv. Inspect all GIF frames and verify mitigation and invalidation labels. No MATLAB runtime was available during authoring; execution remains pending.


[Project overview](https://github.com/Chirag-R-Karanth/Cache-Safety/tree/main) · [Branch index](https://github.com/Chirag-R-Karanth/Cache-Safety/blob/main/README.md#deliverables)

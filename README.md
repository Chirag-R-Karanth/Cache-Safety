# Cache-Safety | OpenROAD physical-design study

Registered two-way 24-bit tag comparator slice — **not** a full cache macro or processor. Requires OpenROAD-flow-scripts and Nangate45. From ORFS `flow/`:

```sh
make DESIGN_CONFIG=/absolute/path/to/Cache-Safety/config.mk
```

The 10 ns clock and 40% core utilization are design targets only; no completed layout, timing closure or DRC claim.

[Project overview](https://github.com/Chirag-R-Karanth/Cache-Safety/tree/main) · [Branch index](https://github.com/Chirag-R-Karanth/Cache-Safety/blob/main/README.md#deliverables)

# Cache-Safety | VLSI circuit study

Six-transistor NAND plus inverter implementing valid-and-match logic. Generic illustrative MOS models, not a calibrated PDK.

```sh
python3 verify_switch.py
ngspice -b cache_hit.cir
```

`truth_table.csv` is the switch-level truth table; it is not measured analog performance. SPICE execution was not verified.

[Project overview](https://github.com/Chirag-R-Karanth/Cache-Safety/tree/main) · [Branch index](https://github.com/Chirag-R-Karanth/Cache-Safety/blob/main/README.md#deliverables)

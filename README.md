# Cache-Safety | PYNQ-Z2 FPGA hardware

Standalone PYNQ-Z2 USB-JTAG design, RTL dependencies, testbenches, Vivado build/program scripts, circuit studies, and archived hardware evidence.

- [Hardware execution](fpga/HARDWARE_EXECUTION.md) · [Board details](fpga/README.md)
- [Vivado evidence](evidence/vivado/) · [Raw ILA captures](evidence/ila/)
- [Hardware-session photos](evidence/photos/) · [KiCad and Logisim](deliverables/circuits/)

```sh
bash fpga/scripts/test.sh
vivado -mode batch -source fpga/scripts/build.tcl -tclargs build/pynq-z2
```

The fixed diagnostic ROM is not an actual board-side Spectre/Meltdown test. Saved reports record the original Vivado 2018.3 build and positive slack; fresh timing, DRC and board tests were not performed during this reorganization. Original mode 0 and 1 ILA CSVs are retained; no mode 2 or 3 board capture is claimed. Mode 3 simulation helper is separate.

[Project overview](https://github.com/Chirag-R-Karanth/Cache-Safety/tree/main) · [Branch index](https://github.com/Chirag-R-Karanth/Cache-Safety/blob/main/README.md#deliverables)

## Hardware session

| PYNQ-Z2 board | ILA session |
| --- | --- |
| ![Powered PYNQ-Z2 board](evidence/photos/board-powered.webp) | ![Vivado ILA capture screen](evidence/photos/ila-session-1.webp) |

The photographs document the session; mode and measurement claims require the raw captures and accompanying provenance.

# Professor evidence
KiCad: open pynq_interface.sch in Eeschema (legacy v4), save as modern .kicad_sch if prompted. J1 is a symbolic port list, not a physical header. Pins verified against prod XDC. No PCB fabrication or ERC certification. KiCad execution not verified.
Vivado: run from repository root:
```
vivado -mode batch -source fpga/scripts/build.tcl -tclargs build/professor-fpga
vivado -mode batch -source deliverables/circuits/layout.tcl -tclargs build/professor-fpga
```
Open build/professor-fpga/project/standalone.xpr. Open Synthesized Design, select hierarchy, Schematic, screenshot. Open Implemented Design, Device, screenshot placed cells and routing. Export timing.rpt, utilization.rpt, route-status.rpt, drc.rpt, validation.txt. If build fails preserve logs and do not claim success. No Vivado execution performed in this environment.

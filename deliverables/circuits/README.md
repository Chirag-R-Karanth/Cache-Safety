# Educational circuit and physical design
Open cache_hit.circ in Logisim Evolution. This is a manually constructed two-input gate model, not a synthesized export of the production cache. Expected truth table: 00=0, 01=0, 10=0, 11=1. Clearing valid makes a matching tag miss; stored data need not be erased. File has not been tested in Logisim.
Optional Yosys: mkdir -p build; yosys -p 'read_verilog deliverables/circuits/cache_hit.v; synth -top cache_hit; stat; write_json build/cache_hit.json'
Actual mapped cache schematic: use Vivado synthesized design, select cache hierarchy and Schematic. Physical layout: open routed.dcp, Device view, select cache, BRAM and ILA cells. Do not substitute an educational diagram for routed silicon evidence.
KiCad is not required to fabricate the existing PYNQ-Z2. board_connections.csv documents existing connections, not a PCB netlist or fabrication-ready design. No new PCB is needed.
Run vivado -mode batch -source deliverables/circuits/layout.tcl -tclargs build/professor-fpga after successful implementation.

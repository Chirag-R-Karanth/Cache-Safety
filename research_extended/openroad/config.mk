# OpenROAD-flow-scripts: invoke with DESIGN_CONFIG=<absolute path to this file>
export DESIGN_NAME = cache_hit_slice
export PLATFORM = nangate45
export VERILOG_FILES = $(dir $(DESIGN_CONFIG))cache_hit_slice.v
export SDC_FILE = $(dir $(DESIGN_CONFIG))constraint.sdc
export CORE_UTILIZATION = 40
export PLACE_DENSITY = 0.55

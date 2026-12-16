SHELL := /bin/bash
export LD_LIBRARY_PATH := $(CURDIR)/build/tools/usr/lib/x86_64-linux-gnu:$(CURDIR)/build/tools/usr/lib/x86_64-linux-gnu/pulseaudio:$(LD_LIBRARY_PATH)
export PATH := $(CURDIR)/.venv/bin:$(PATH)
RTL = rtl/cpu_core.v rtl/soc_top.v
FW = build/rotate.hex build/alu.hex
.PHONY: test rotate alu waves synth smoke
test: $(FW) build/ram build/rotate build/check build/isa
	cmp firmware/rotate.hex build/rotate.hex
	cmp firmware/alu.hex build/alu.hex
	PYTHONPATH=assembler python3 tests/verify.py
	vvp build/ram
	vvp build/check
	vvp build/isa
	vvp build/rotate +trace
build:
	mkdir -p build
build/%.hex: firmware/%.asm assembler/assembler.py | build
	python3 assembler/assembler.py $< $@
build/%: tests/%_tb.v $(RTL) | build
	iverilog -g2012 -s $*_tb -o $@ $^
rotate: build/rotate.hex build/rotate
	iverilog -g2012 -DMANUAL -s rotate_tb -o build/manual tests/rotate_tb.v $(RTL)
	vvp build/manual +demo
	vvp build/rotate +trace +demo
waves: rotate
	gtkwave build/rotate.vcd simulation/signals.gtkw
alu: $(FW)
	PYTHONPATH=simulation python3 simulation/bridge.py
smoke: $(FW)
	SMOKE=1 PYTHONPATH=simulation python3 simulation/bridge.py
synth: $(FW)
	yosys -l build/synth.log -q -p 'read_verilog $(RTL); chparam -set ROM_FILE "build/alu.hex" soc_top; synth_ice40 -top soc_top -json build/soc.json; check -assert'
	LD_LIBRARY_PATH=build/tools/usr/lib/x86_64-linux-gnu:$$LD_LIBRARY_PATH PATH=build/tools/usr/bin:$$PATH nextpnr-ice40 --hx8k --package ct256 --json build/soc.json --asc build/soc.asc --freq 10 --seed 1 --report build/timing.json >build/pnr.log 2>&1
	grep -E "ICESTORM_(LC|RAM):|Max frequency" build/pnr.log

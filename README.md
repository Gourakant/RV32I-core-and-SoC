# RV32I Core and INT8 NPU SoC

This repository contains the RTL-to-GDSII thesis work for a small RV32I
processor integrated with an INT8 neural-processing unit (NPU). The design
combines a five-stage RV32I core, a 4 x 4 output-stationary systolic array,
on-chip memories, MMIO, and a complete physical-design flow using the NanGate
15 nm Open Cell Library.

The repository is organized so that the work can be followed from RTL
simulation, through synthesis and timing analysis, to placement, routing,
power delivery, and GDS generation.

## Thesis workflow

```text
RTL design
   |
   +-- Functional simulation (Icarus Verilog)
   |
   +-- RTL linting (Verilator)
   |
   +-- Logic synthesis (Yosys)
   |
   +-- Initial static timing analysis (OpenSTA)
   |
   +-- Physical design (OpenROAD)
   |     floorplan -> placement -> CTS -> routing -> fill -> PDN
   |
   +-- Post-route STA and GDS verification
   |
   +-- Results, reports, logs, and thesis documents
```

## Design architecture

### RV32I core

[`rv32_core.v`](rv32_core.v) implements a five-stage pipeline and supports:

- RV32I integer instructions
- Multiplication
- Load/store operations
- Branches and jumps
- Hazard handling and forwarding
- A custom `DOT4` instruction for four signed INT8 dot products
- Custom NPU configuration and run instructions

### INT8 NPU

[`npu.v`](npu.v) implements the NPU controller and a 4 x 4
output-stationary systolic array. It supports configurable K dimensions,
INT32 or packed INT8 output, shifting, and ReLU. The array cells are defined
by [`pe.v`](pe.v), where each processing element performs a signed INT8
multiply-accumulate.

### SoC integration

[`soc_top.v`](soc_top.v) connects the core, NPU, instruction memory, two
data-memory regions, and MMIO:

- IMEM: `0x00000000`, 16 KB
- DMEM0: `0x10000000`, 32 KB
- DMEM1: `0x20000000`, 32 KB
- MMIO: `0x40000000`
  - `TOHOST` for program completion
  - cycle counter
  - instruction-retirement counter

[`rv32_npu_core.v`](rv32_npu_core.v) is the synthesis top level. It contains
the core and NPU but excludes memories and MMIO, which are external to the
physical-design block.

## Repository map

| Path | Purpose |
| --- | --- |
| [`rv32_core.v`](rv32_core.v) | Five-stage RV32I core and custom instructions |
| [`npu.v`](npu.v) | NPU controller and 4 x 4 systolic array |
| [`pe.v`](pe.v) | Signed INT8 processing element |
| [`soc_top.v`](soc_top.v) | Core, NPU, memories, and MMIO integration |
| [`rv32_npu_core.v`](rv32_npu_core.v) | Synthesis top level |
| [`tb_core.v`](tb_core.v) | System testbench for core, SoC, custom instructions, and NPU |
| [`tb_npu.v`](tb_npu.v) | Unit testbench for NPU modes and edge cases |
| [`constraints/`](constraints/) | SDC timing constraints |
| [`synthesis/`](synthesis/) | Yosys scripts, netlists, reports, and logs |
| [`sta/`](sta/) | OpenSTA script and timing-analysis logs |
| [`pnr/scripts/`](pnr/scripts/) | OpenROAD floorplanning-to-routing scripts |
| [`pnr/tech/`](pnr/tech/) | OpenROAD technology and macro LEF files |
| [`pnr/results/`](pnr/results/) | ODB, DEF, GDS, guide, and backup artifacts |
| [`pnr/reports/`](pnr/reports/) | Routing and DRC reports |
| [`pnr/logs/`](pnr/logs/) | Physical-design execution logs |
| [`15nm/`](15nm/) | NanGate 15 nm PDK, LEF, liberty, Verilog, GDS, and SPICE |
| [`collect_results.sh`](collect_results.sh) | Extracts key synthesis-to-GDS results from logs |
| [`RTL_to_GDSII_Results.txt`](RTL_to_GDSII_Results.txt) | Collected RTL-to-GDSII result summary |

The repository also contains the thesis PDFs/DOCX files, PDK verification
documents, and generated result documents.

## Reproducing the work

Run commands from the repository root. The main tools are Icarus Verilog,
Verilator, Yosys, OpenSTA, and OpenROAD.

### 1. Functional simulation

Compile and run the system testbench:

```sh
iverilog -g2012 -s tb_core -o tb_core.out \
  rv32_core.v npu.v pe.v soc_top.v tb_core.v
vvp tb_core.out
```

Compile and run the NPU unit testbench:

```sh
iverilog -g2012 -s tb_npu -o tb_npu.out \
  pe.v npu.v tb_npu.v
vvp tb_npu.out
```

The testbenches check core instructions, custom `DOT4`, NPU configuration,
NPU execution, INT32 and packed INT8 output, and edge-case values.

### 2. RTL lint

```sh
verilator --lint-only --Wall -Wno-fatal \
  rv32_core.v npu.v pe.v soc_top.v tb_core.v
```

The existing lint logs are [`verilator_lint.log`](verilator_lint.log) and
[`verilator_lint_updated.log`](verilator_lint_updated.log).

### 3. Logic synthesis

Run the tie-fixed Yosys flow:

```sh
yosys -s synthesis/tie_fix/synthesis_tie_fix.ys
```

The script reads `pe.v`, `npu.v`, `rv32_core.v`, and `rv32_npu_core.v`,
maps the design to the NanGate 15 nm liberty file, inserts tie cells, checks
the netlist, and writes:

- `synthesis/tie_fix/rv32_npu_core_tie_fixed.v`
- `synthesis/tie_fix/rv32_npu_core_tie_fixed.json`

The synthesis log and statistics are stored under
[`synthesis/logs/`](synthesis/logs/) and
[`synthesis/reports/`](synthesis/reports/).

### 4. Static timing analysis

Set the liberty environment variable and run OpenSTA:

```sh
export LIBERTY="15nm/NanGate_15nm_OCL_v0.1_2014_06_Apache.A/NanGate_15nm_OCL_v0.1_2014_06_Apache.A/front_end/timing_power_noise/NLDM/NanGate_15nm_OCL_typical_conditional_nldm.lib"
sta -exit sta/run_sta.tcl
```

The script links the mapped netlist, reads
[`constraints/rv32_npu_core.sdc`](constraints/rv32_npu_core.sdc), and reports
register-to-register and input-to-register timing.

### 5. Physical design

The main OpenROAD flow uses the tie-fixed synthesized netlist and the
NanGate 15 nm LEF/liberty files. Run the scripts in this order:

```sh
openroad -exit pnr/scripts/floorplan_tie_fixed.tcl
openroad -exit pnr/scripts/placement_tie_fixed.tcl
openroad -exit pnr/scripts/cts_tie_fixed.tcl
openroad -exit pnr/scripts/legalize_after_cts.tcl
```

Continue with the routing scripts that match the chosen experimental
iteration, for example:

```sh
openroad -exit pnr/scripts/global_route_v2.tcl
openroad -exit pnr/scripts/detailed_route_v2.tcl
```

The repository retains several experimental and repaired PNR scripts,
including tie-fixed, global-route-v2/v3, detailed-route-viafix, PDN, fill,
and post-route STA variants. The final database artifacts are under
[`pnr/results/final_backup/`](pnr/results/final_backup/) and the final
route/STA scripts are named `detailed_route_viafix.tcl`,
`post_route_sta.tcl`, and `fill.tcl`.

### 6. Collect and review results

On a Unix-like shell:

```sh
sh collect_results.sh
```

This script extracts synthesis, floorplan, placement, CTS, routing, STA, PDN,
and GDS-generation highlights from the saved logs. Detailed evidence is
available in the `pnr/logs`, `pnr/reports`, `synthesis/logs`, and `sta/logs`
directories.

## Thesis documents and evidence

- [`RV32I_MIPS32_Thesis_Book.pdf`](RV32I_MIPS32_Thesis_Book.pdf) - complete
  thesis book
- [`RV32I_Core_and_SoC_final_work.pdf`](RV32I_Core_and_SoC_final_work.pdf) -
  final thesis work
- [`Results for RV32I core and SoC.pdf`](Results%20for%20RV32I%20core%20and%20SoC.pdf) -
  result summary
- [`PDK and technology-library verification.pdf`](PDK%20and%20technology-library%20verification.pdf) -
  PDK and technology-library verification
- [`RTL_to_GDSII_Results.txt`](RTL_to_GDSII_Results.txt) - collected
  RTL-to-GDSII results

The corresponding DOCX files are also included for editable versions.

## Important notes

- The repository contains generated ODB, DEF, GDS, logs, reports, and PDK
  files. Use the saved artifacts for inspection; rerun only the required stage
  when modifying the flow.
- `rv32_npu_core.v` is the physical-design top. `soc_top.v` is the
  simulation/integration top with memories and MMIO.
- The PNR directory contains both the main flow and experimental iterations.
  The `_tie_fixed` and `_viafix` names indicate repairs made during the thesis
  work.
- The NanGate PDK is included with its own license and notice files.

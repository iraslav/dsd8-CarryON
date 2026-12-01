`tb_alu_example.v` is the worked example of the pattern. The real ALU testbench is `tb_alu_random.v`.

## Testbenches in this folder

| File | Module under test | What it checks |
|---|---|---|
| tb_dsd8.v | dsd8_cpu | Supplied conformance harness. Writes the trace. Not modified. |
| tb_alu_random.v | alu | Constrained random test, seed 20261029, 12,000 pairs per operation, directed corner cases, coverage report (R24, R25). |
| tb_register_file.v | register_file | Reset, disabled write holds, same cycle read and write returns the old value (R14). |
| tb_flags_reg.v | flags_reg | Reset and write enable behavior. |
| tb_control_unit.v | control_unit | Combinational control outputs for LDI, CMP, BEQ, IN and HLT. Frozen. |

## Running them

    python scripts/run_unit_tests.py

Latest run: 14 of 14 benches pass. Each prints TESTBENCH: PASS.

The numbered conformance programs in tests/conformance are checked by scripts/run_conformance.py, not by these benches.

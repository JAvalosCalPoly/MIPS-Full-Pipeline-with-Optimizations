# MIPS Full Pipeline with Optimizations — Forwarding and Load-Use Stall

ECE 4300, Fall 2026, Cal Poly Pomona.

## Design Scope and Assumptions

- **In scope:** Hazard handling added to the 5-stage MIPS pipeline from [MIPS-Full-Pipeline_](https://github.com/JAvalosCalPoly/MIPS-Full-Pipeline_), so dependent instructions run back to back without NOPs. The changes are a forwarding unit, a load-use hazard unit and a register file that writes in the first half of the cycle.
- **Out of scope:** Branch hazards (no flushing or prediction), caches, multi-cycle operations.
- **Assumptions:** Same as the base pipeline: R-format, LW, SW and BEQ; word-addressed PC and data memory; NOP = `0x80000000`; 10 ns clock; synchronous active-high reset held for the first cycle.
- **Limitations:**
  - The test program has no load-use pair, so the stall path (`hazard`) is never triggered.
  - A taken BEQ still lets the instructions fetched behind it continue.

## Requirements

| Requirement | Description | Verification Method |
|---|---|---|
| REQ-01 | The forwarding unit shall send EX/MEM or MEM/WB results to the ALU inputs when they match `rs` or `rt` of the instruction in EX. | `fwd_a` / `fwd_b` waveform |
| REQ-02 | The hazard unit shall stall the PC and IF/ID and insert a bubble into ID/EX when an LW is followed by an instruction that uses its destination. | Inspection of `hazard_unit.v` |
| REQ-03 | The register file shall write on the falling edge so an instruction in ID reads a value written back in the same cycle. | Inspection of `regfile.v` |
| REQ-04 | The program without NOPs shall produce the same registers and memory as the program with NOPs. | TC-01 |
| REQ-05 | The program without NOPs shall finish in fewer cycles. | TC-02 |

## Architecture

| Change | File | What it does |
|---|---|---|
| Forwarding unit | `execute/src/forwarding_unit.v` | `10` = forward from EX/MEM, `01` = forward from MEM/WB, `00` = use register file. EX/MEM has priority. |
| ALU input muxes | `execute/src/mux3.v` | Two 3-input muxes pick the ALU `a` input and the `rt` value (also used as SW store data). |
| `rs` through ID/EX | `decode/src/idExLatch.v` | Carries `instr[25:21]` to EX for the forwarding check. |
| Hazard unit | `decode/src/hazard_unit.v` | `stall = ID/EX.MemRead && ID/EX.rt ≠ 0 && (ID/EX.rt == IF/ID.rs \|\| ID/EX.rt == IF/ID.rt)` |
| Stall | `Fetch/pc.v`, `Fetch/ifIdLatch.v`, `decode/decode.v` | On `stall`, the PC and IF/ID hold, and the control bits into ID/EX are zeroed. |
| Register file | `decode/src/regfile.v` | Writes on `negedge clk` instead of `posedge`. |

This follows the forwarding design in Patterson & Hennessy, *Computer Organization and Design MIPS Edition*, Ch. 4.

## Verification

`mips_optimizations_tb.v` runs the same program twice: `instr2_nop.mem` (with NOPs) and `instr2.mem` (no NOPs). It counts cycles up to the last register write or store, then prints R1–R15 and DMEM[98].

```text
lw  $1, 1($0)
lw  $3, 3($0)
lw  $5, 5($0)
lw  $6, 4($0)
sub $2, $1, $3      # $2 = 1 - 3 = -2
and $12, $2, $5     # needs $2 from EX/MEM
or  $13, $6, $2     # needs $2 from MEM/WB
add $14, $2, $2
sw  $14, 100($2)    # DMEM[98] = -4
lw  $15, 100($2)    # $15 = -4
```

The NOP version adds 1 NOP after the loads, 3 after `sub` and 3 after `add` (7 total).

### Waveforms

Forwarding (`instr2.mem`): `fwd_a = 10` and `fwd_b = 01 / 10` show the forwarded operands.

![Forwarding waveform](images/forwarding_waveform.png)

NOPs (`instr2_nop.mem`): `fwd_a` and `fwd_b` stay `00`.

![NOP waveform](images/nop_waveform.png)

### Results

| Test Case | Expected Result | Observed Result | Status |
|---|---|---|---|
| TC-01 — Correctness | R1=1, R2=−2, R3=3, R5=5, R6=4, R12=4, R13=−2, R14=−4, R15=−4, DMEM[98]=−4 | Same in both runs | Pass |
| TC-02 — Cycle count | Forwarding < NOPs | NOPs: 21 cycles; forwarding: 14 cycles | Pass |

### Cycle Comparison

| Program | NOPs | Total cycles |
|---|---|---|
| `instr2_nop.mem` (no forwarding) | 7 | 21 |
| `instr2.mem` (forwarding) | 0 | **14** |
| **Saved** | | **7 cycles (33% fewer, 1.5× speedup)** |

**Forwarding cut the program from 21 cycles to 14, saving 7 cycles.** Each NOP the pipeline needed to wait for a result costs one cycle, so removing all 7 NOPs saves exactly 7 cycles, with the same final registers and memory.

## Reproduction Instructions

Icarus Verilog (14.0 devel from OSS CAD Suite, also runs on 12.0) and GTKWave. Run from the repository root.

### Compare both runs

`optimize_compare.sh` runs the NOP version and the forwarding version one after the other and prints both results, so the cycle counts and registers can be compared in one terminal:

```bash
#!/usr/bin/env bash
# run NOP + forwarding programs back to back

for f in instr2_nop.mem instr2.mem; do
    sed -i "s/readmemb(\"[^\"]*\"/readmemb(\"$f\"/" Fetch/InstrMem.v
    echo "=== $f"
    iverilog -grelative-include -I Fetch -o optimize mips_optimizations_tb.v mips_pipeline.v
    vvp optimize -none 2>&1
done
```

Make it executable once, then run it:

```bash
chmod +x optimize_compare.sh
./optimize_compare.sh
```

For each program, the script:

1. rewrites the `$readmemb` line in `Fetch/InstrMem.v` to point at that program (`instr2_nop.mem`, then `instr2.mem`);
2. compiles with `iverilog`;
3. runs `vvp` with `-none` so no VCD is written.

Output (trimmed):

```text
=== instr2_nop.mem
Total cycles: 21
R2 =          -2
...
R15 =          -4
DMEM[98] =          -4
=== instr2.mem
Total cycles: 14
R2 =          -2
...
R15 =          -4
DMEM[98] =          -4
```

The "Opcode not recognized" lines are the NOPs and are expected. The script changes `Fetch/InstrMem.v`, which is left pointing at `instr2.mem` when it finishes.

### Run one program with waveforms

Set the `$readmemb` line in `Fetch/InstrMem.v` to `instr2.mem` or `instr2_nop.mem`, then:

```bash
iverilog -grelative-include -I Fetch -o optimize mips_optimizations_tb.v mips_pipeline.v
vvp optimize
gtkwave mips_optimizations_tb.vcd
```

## Repository Organization

```text
.
├── README.md
├── mips_pipeline.v            # top level
├── mips_optimizations_tb.v    # cycle-count testbench
├── mips_pipeline_tb.v         # base pipeline testbench
├── optimize_compare.sh        # runs both programs, prints cycles
├── instr2.mem                 # test program, no NOPs
├── instr2_nop.mem             # test program, with NOPs
├── instr.mem, data.mem
├── images/
├── Fetch/                     # IF (stall-capable pc, ifIdLatch)
├── decode/src/                # ID (+ hazard_unit.v)
├── execute/src/               # EX (+ forwarding_unit.v, mux3.v)
└── Memory_Writeback/          # MEM/WB
```
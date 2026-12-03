#1/usr/bin/env bash

for f in instr2_nop.mem instr2.mem; do
    sed -i "s/readmemb(\"[^\"]*\"/readmemb(\"$f\"/" InstrMem.v
    echo "=== $f"
    iverilog -grelative-include -o optimize mips_optimizations_tb.v mips_pipeline.v
    vvp optimize -none 2>&1
done

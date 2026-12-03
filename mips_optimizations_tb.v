`timescale 1ns / 1ps
// mips_optimizations_tb.v
module mips_optimizations_tb;
    reg clk;
    reg rst;
    integer i;
    integer cycle = 0;      // clock count
    integer last  = 0;      // last cycle

    mips_pipeline uut (
        .clk(clk),
        .rst(rst)
    );

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    initial begin
        $dumpfile("mips_optimizations_tb.vcd");
        $dumpvars(0, mips_optimizations_tb);
        for (i = 1; i < 16; i = i + 1) $dumpvars(0, uut.ID.rf0.registers[i]);
    end

    // count cycles mid-cycle
    always @(negedge clk) begin
        if (!rst) begin
            cycle = cycle + 1;
            if (uut.mem_wb_regwrite || uut.ex_mem_m[0])  // WB write or SW
                last = cycle;
        end
    end

    // program:
    // lw  $1,1($0)
    // lw $3,3($0)
    // lw $5,5($0)
    // lw $6,4($0)
    // sub $2,$1,$3
    // and $12,$2,$5
    // or  $13,$6,$2
    // add $14,$2,$2
    // sw  $14,100($2)
    // lw  $15,100($2)
    // expected $1 = 1, $2 = -2, $3 = 3, $5 = 5,
    //          $6 = 4, $12 = 4, $13 = -2, $14 = -4
    //          MEM[98] = -4 => $15
    //
    // program with nops:
    // lw  $1,1($0)
    // lw  $3,3($0)
    // lw  $5,5($0)
    // lw  $6,4($0)
    // nop
    // sub $2,$1,$3
    // nop
    // nop
    // nop
    // and $12,$2,$5
    // or  $13,$6,$2
    // add $14,$2,$2
    // nop
    // nop
    // nop
    // sw  $14,100($2)
    // lw  $15,100($2)

    initial begin
        rst = 1;
        #10 rst = 0;
        #285;
        $display("Total cycles: %0d", last);
        for (i = 1; i < 16; i = i + 1)
            $display("R%0d = %d", i, $signed(uut.ID.rf0.registers[i]));
        $display("DMEM[98] = %d", $signed(uut.MEM.data_memory4.DMEM[98]));
        $finish;
    end
endmodule

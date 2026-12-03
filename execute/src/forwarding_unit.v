module forwarding_unit(
    input  wire [4:0] id_ex_rs, id_ex_rt,
    input  wire       ex_mem_regwrite,
    input  wire [4:0] ex_mem_rd,
    input  wire       mem_wb_regwrite,
    input  wire [4:0] mem_wb_rd,
    output reg  [1:0] fwd_a, fwd_b
);
    always @(*) begin
        // A
        if (ex_mem_regwrite && ex_mem_rd != 0 && ex_mem_rd == id_ex_rs)
            fwd_a = 2'b10;                       // EX
        else if (mem_wb_regwrite && mem_wb_rd != 0 && mem_wb_rd == id_ex_rs)
            fwd_a = 2'b01;                       // MEM
        else
            fwd_a = 2'b00;
        // B
        if (ex_mem_regwrite && ex_mem_rd != 0 && ex_mem_rd == id_ex_rt)
            fwd_b = 2'b10;
        else if (mem_wb_regwrite && mem_wb_rd != 0 && mem_wb_rd == id_ex_rt)
            fwd_b = 2'b01;
        else
            fwd_b = 2'b00;
    end
endmodule